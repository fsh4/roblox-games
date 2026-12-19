--!strict
-- One place, two kinds of server. The Han (lobby) is a public server; every caravan that sets out gets its own
-- reserved server (ReserveServer: nobody can find it, follow a friend into it or join it from the game page).
-- This service keeps those caravan servers clean and accounted for:
--  * the lobby reserves the server, keeps its access code and sends the whole party in one teleport; a player
--    whose teleport fails is retried into the same server (never a second one), a few times, then told;
--  * the caravan server is locked to its party: the ids come with the teleport, anyone else who lands there
--    is sent back to the Han;
--  * every caravan on the road is listed in a MemoryStore map (party, caravan, started, players) with a
--    heartbeat; the lobby shows how many are out and, when a party member who dropped out comes back to the
--    Han, sends them back to their own caravan while it is still on the road.
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local CaravanServers = {}

CaravanServers.MAP = "KervanCaravans"
CaravanServers.TTL = 3 * 3600 -- a caravan entry outlives any ride; the heartbeat keeps it fresh
CaravanServers.USER_TTL = 20 * 60 -- a dropped player may come back to the caravan this long
CaravanServers.BEAT = 45 -- seconds between heartbeats
CaravanServers.STALE = 150 -- a caravan without a heartbeat this long is gone
CaravanServers.RETRIES = 3
CaravanServers.REJOIN_WAIT = 6

export type Entry = { code: string, caravan: number, party: { number }, at: number, beat: number, players: number, open: boolean }

local map: MemoryStoreSortedMap? = nil
local function store(): MemoryStoreSortedMap?
	if not map then
		local ok, m = pcall(MemoryStoreService.GetSortedMap, MemoryStoreService, CaravanServers.MAP)
		if ok then
			map = m
		end
	end
	return map
end

-- where every player is now (any server, lobby or caravan), for the admin's JOIN: "W<userId>" -> { job, psid, lobby }
CaravanServers.WHERE = "KervanWhere"
CaravanServers.WHERE_TTL = 180
CaravanServers.WHERE_BEAT = 60

local whereMap: MemoryStoreSortedMap? = nil
local function whereStore(): MemoryStoreSortedMap?
	if not whereMap then
		local ok, m = pcall(MemoryStoreService.GetSortedMap, MemoryStoreService, CaravanServers.WHERE)
		if ok then
			whereMap = m
		end
	end
	return whereMap
end

local function userKey(id: number): string
	return "U" .. id
end

-- may this user stay in a caravan server whose party is `party` (nil: no party known, e.g. Studio)?
function CaravanServers.admit(party: { [number]: boolean }?, userId: number): boolean
	if party == nil then
		return true
	end
	return party[userId] == true
end

-- the party set from a teleport's data, or nil when the data carries none
function CaravanServers.partyOf(data: any): { [number]: boolean }?
	if type(data) ~= "table" or type(data.party) ~= "table" then
		return nil
	end
	local set = {}
	local n = 0
	for _, id in data.party do
		if type(id) == "number" then
			set[id] = true
			n += 1
		end
	end
	return if n > 0 then set else nil
end

-- is a registry entry still a live caravan a dropped player may go back to?
function CaravanServers.live(e: any, now: number): boolean
	return type(e) == "table" and type(e.code) == "string" and e.open == true and now - (tonumber(e.beat) or 0) < CaravanServers.STALE
end

-- lobby ------------------------------------------------------------------------------------------------------

local pending: { [Player]: { opts: TeleportOptions, tries: number } } = {}

-- reserve a caravan server and send the party there; returns the access code or raises
function CaravanServers.send(caravan: number, party: { Player }): string
	local code, psid = TeleportService:ReserveServer(game.PlaceId)
	local ids = {}
	for _, p in party do
		table.insert(ids, p.UserId)
	end
	local opts: any = Instance.new("TeleportOptions")
	opts.ReservedServerAccessCode = code
	opts:SetTeleportData({ caravan = caravan, party = ids, server = psid })
	for _, p in party do
		pending[p] = { opts = opts, tries = 0 }
	end
	local m = store()
	if m then
		local now = os.time()
		pcall(m.SetAsync, m, psid, { code = code, caravan = caravan, party = ids, at = now, beat = now, players = 0, open = true }, CaravanServers.TTL)
		for _, id in ids do
			pcall(m.SetAsync, m, userKey(id), psid, CaravanServers.USER_TTL)
		end
	end
	TeleportService:TeleportAsync(game.PlaceId, party, opts)
	return code
end

-- a teleport that failed for one player: back into the same caravan server, a few times
local function onFailed(player: Player, result: Enum.TeleportResult, msg: string, _placeId: number, _opts: TeleportOptions?)
	local rec = pending[player]
	if not rec or not player.Parent then
		pending[player] = nil
		return
	end
	rec.tries += 1
	if rec.tries > CaravanServers.RETRIES or result == Enum.TeleportResult.Unauthorized then
		pending[player] = nil
		warn("[Kervan] caravan teleport gave up: " .. tostring(msg))
		player:SetAttribute("CaravanNotice", "Could not reach your caravan")
		return
	end
	task.delay(rec.tries * 2, function()
		if player.Parent and pending[player] == rec then
			pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, { player :: Player }, rec.opts)
		end
	end)
end

-- a party member back in the Han while their caravan is still out: send them back to it
local function offerRejoin(player: Player)
	local m = store()
	if not m then
		return
	end
	local ok, psid = pcall(m.GetAsync, m, userKey(player.UserId))
	if not ok or type(psid) ~= "string" then
		return
	end
	local ok2, e = pcall(m.GetAsync, m, psid)
	if not ok2 or not CaravanServers.live(e, os.time()) then
		pcall(m.RemoveAsync, m, userKey(player.UserId))
		return
	end
	player:SetAttribute("CaravanNotice", "Your caravan is still on the road - rejoining")
	task.wait(CaravanServers.REJOIN_WAIT)
	if not player.Parent or player:GetAttribute("CaravanZone") ~= 0 and player:GetAttribute("CaravanZone") ~= nil then
		return
	end
	local opts: any = Instance.new("TeleportOptions")
	opts.ReservedServerAccessCode = e.code
	opts:SetTeleportData({ caravan = e.caravan, party = e.party, server = psid, rejoin = true })
	pending[player] = { opts = opts, tries = 0 }
	pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, { player :: Player }, opts)
end

-- how many caravans are on the road now (for the Han's board)
function CaravanServers.count(): number
	local m = store()
	if not m then
		return 0
	end
	local ok, items = pcall(m.GetRangeAsync, m, Enum.SortDirection.Ascending, 200)
	if not ok or type(items) ~= "table" then
		return 0
	end
	local now, n = os.time(), 0
	for _, it in items do
		if string.sub(it.key, 1, 1) ~= "U" and CaravanServers.live(it.value, now) then
			n += 1
		end
	end
	return n
end

local function startLobby()
	TeleportService.TeleportInitFailed:Connect(onFailed)
	Players.PlayerRemoving:Connect(function(p)
		pending[p] = nil
	end)
	Players.PlayerAdded:Connect(function(p)
		task.spawn(offerRejoin, p)
	end)
	task.spawn(function()
		while true do
			Workspace:SetAttribute("CaravansOut", CaravanServers.count())
			task.wait(30)
		end
	end)
end

-- where players are (both kinds of server) ----------------------------------------------------------------------

local function here(): { job: string, psid: string, lobby: boolean }
	local psid = if Config.isJourney() then (CaravanServers.state.psid or "") else ""
	return { job = game.JobId, psid = psid, lobby = not Config.isJourney() }
end

local function markWhere(player: Player)
	local m = whereStore()
	if m and player.Parent then
		pcall(m.SetAsync, m, "W" .. player.UserId, here(), CaravanServers.WHERE_TTL)
	end
end

local function startWhere()
	Players.PlayerAdded:Connect(function(p)
		task.delay(3, markWhere, p)
	end)
	for _, p in Players:GetPlayers() do
		task.delay(3, markWhere, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		local m = whereStore()
		if m then
			local id = p.UserId
			task.spawn(function()
				pcall(m.UpdateAsync, m, "W" .. id, function(old: any): any
					if type(old) == "table" and old.job == game.JobId then
						return nil
					end
					return old
				end, CaravanServers.WHERE_TTL)
			end)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(CaravanServers.WHERE_BEAT)
			for _, p in Players:GetPlayers() do
				markWhere(p)
			end
		end
	end)
end

-- the teleport that takes an admin to the server a player is on now; nil and a reason when there is none
function CaravanServers.route(w: any, codeOf: (string) -> string?): (TeleportOptions?, string?)
	if type(w) ~= "table" or type(w.job) ~= "string" or w.job == "" then
		return nil, "not playing Kervan right now"
	end
	if w.job == game.JobId then
		return nil, "already in this server"
	end
	local opts: any = Instance.new("TeleportOptions")
	if w.lobby == true then
		opts.ServerInstanceId = w.job
		opts:SetTeleportData({ admin = true })
		return opts, nil
	end
	local code = type(w.psid) == "string" and w.psid ~= "" and codeOf(w.psid)
	if not code then
		return nil, "their caravan server cannot be reached"
	end
	opts.ReservedServerAccessCode = code
	opts:SetTeleportData({ admin = true, server = w.psid })
	return opts, nil
end

-- admin only (AdminService checks): send `admin` to the server the user `name` is on. Returns ok, message.
function CaravanServers.follow(admin: Player, name: string): (boolean, string)
	local okId, userId = pcall(Players.GetUserIdFromNameAsync, Players, name)
	if not okId or type(userId) ~= "number" then
		return false, "No player called " .. name
	end
	if Players:GetPlayerByUserId(userId) then
		return false, name .. " is already in this server"
	end
	local m = whereStore()
	if not m then
		return false, "Server list is not available"
	end
	local okW, w = pcall(m.GetAsync, m, "W" .. userId)
	if not okW then
		return false, "Server list is busy, try again"
	end
	local opts, why = CaravanServers.route(w, function(psid)
		local c = store()
		local okE, e = if c then pcall(c.GetAsync, c, psid) else false, nil
		return if okE and type(e) == "table" and type(e.code) == "string" and e.code ~= "" then e.code else nil
	end)
	if not opts then
		return false, name .. ": " .. tostring(why)
	end
	local okT, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, { admin }, opts)
	if not okT then
		return false, "Teleport failed: " .. tostring(err)
	end
	return true, "Joining " .. name .. (if w.lobby then " in the Han" else " on the road")
end

-- caravan server -----------------------------------------------------------------------------------------------

local S = { party = nil :: { [number]: boolean }?, caravan = 0, psid = "", at = os.time(), open = true, done = {} :: { [number]: boolean } }
CaravanServers.state = S

local function entry(): Entry
	local ids = {}
	for id in S.party or {} do
		table.insert(ids, id)
	end
	local now = os.time()
	return { code = "", caravan = S.caravan, party = ids, at = S.at, beat = now, players = #Players:GetPlayers(), open = S.open }
end

-- keep the entry's access code: the lobby wrote it, the caravan server only refreshes the rest
local function beat()
	local m = store()
	if not m or S.psid == "" then
		return
	end
	pcall(m.UpdateAsync, m, S.psid, function(old)
		local e = entry()
		e.code = if type(old) == "table" and type(old.code) == "string" then old.code else ""
		return e
	end, CaravanServers.TTL)
end

local function forget(userId: number)
	local m = store()
	if m then
		pcall(m.RemoveAsync, m, userKey(userId))
	end
end

-- someone who is not in this caravan's party: back to the Han
local function turnAway(player: Player)
	player:SetAttribute("CaravanNotice", "This caravan is private")
	local ok = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { player })
	end)
	if not ok then
		player:Kick("This caravan is private. Join one from the Han.")
	end
end

-- a player is done with this caravan (went home, fell for good, or the ride ended): no rejoin
function CaravanServers.finished(player: Player)
	S.done[player.UserId] = true
	forget(player.UserId)
end

local function arrive(player: Player)
	local data: any = player:GetJoinData().TeleportData
	if not S.party then
		local set = CaravanServers.partyOf(data)
		if set then
			S.party = set
			S.caravan = tonumber(data.caravan) or 0
			S.psid = if type(data.server) == "string" then data.server else game.PrivateServerId
			Workspace:SetAttribute("Locked", true)
			local n = 0
			for _ in set do
				n += 1
			end
			Workspace:SetAttribute("PartySize", n)
			task.spawn(beat)
		end
	end
	if type(data) == "table" and data.admin == true then
		local AdminService: any = require(script.Parent.AdminService)
		if AdminService.isAdmin(player) then
			return
		end
	end
	if not CaravanServers.admit(S.party, player.UserId) or S.done[player.UserId] then
		turnAway(player)
	end
end

local function startCaravan()
	local JourneyService: any = require(script.Parent.JourneyService)
	local before: any = JourneyService.beforeHome
	JourneyService.beforeHome = function(p)
		if before then
			(before :: any)(p)
		end
		CaravanServers.finished(p)
	end
	Players.PlayerAdded:Connect(arrive)
	for _, p in Players:GetPlayers() do
		task.spawn(arrive, p)
	end
	task.spawn(function()
		while true do
			task.wait(CaravanServers.BEAT)
			local ended = JourneyService.state ~= nil and JourneyService.state.arrived == true
			if ended and S.open then
				S.open = false
			end
			beat()
		end
	end)
	game:BindToClose(function()
		S.open = false
		local m = store()
		if m and S.psid ~= "" then
			pcall(m.RemoveAsync, m, S.psid)
		end
	end)
end

function CaravanServers.start()
	startWhere()
	if Config.isJourney() then
		startCaravan()
	else
		startLobby()
	end
end

return CaravanServers
