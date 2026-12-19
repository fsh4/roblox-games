-- Lobby flow: four caravan carpets by the gate. The first traveller on an empty carpet leads it and sets the party
-- size and who may join (everyone or friends); others step on to join and are held on their spot until they press
-- LEAVE. The timer starts at 30 s, drops to 5 s when the party is full, to 3 s when everyone is ready or the leader
-- presses START, then the party is teleported together into a new reserved server of this place (a journey).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local PlayerService = require(script.Parent.PlayerService)
local CaravanServers = require(script.Parent.CaravanServers)
local Metrics = require(script.Parent.Metrics)

local K = Config.CARAVAN
local LobbyService = {}

local zones = {} -- index -> zone (see newZone)
LobbyService.zones = zones

local SLOTS = { Vector3.new(-2, 0, -1.8), Vector3.new(2, 0, -1.8), Vector3.new(-2, 0, 2), Vector3.new(2, 0, 2) }

local function newZone(anchor)
	return { anchor = anchor, members = {}, ready = {}, timer = nil, leaving = false, leader = nil, size = K.SIZE, friendsOnly = false, saved = {} }
end

local function hrpOf(player)
	local ch = player:IsA("Player") and player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	return ch and hum and hum.Health > 0 and ch:FindFirstChild("HumanoidRootPart")
end

local function notice(player, text)
	player:SetAttribute("CaravanNotice", nil)
	player:SetAttribute("CaravanNotice", text)
end

function LobbyService.zoneAt(pos: Vector3)
	for i, z in zones do
		local p = z.anchor.CFrame:PointToObjectSpace(pos)
		if math.abs(p.X) <= K.ZONE_HALF and math.abs(p.Z) <= K.ZONE_HALF and p.Y > -6 and p.Y < 8 then
			return i
		end
	end
	return nil
end

local function readyCount(z)
	local r = 0
	for _ in z.ready do
		r += 1
	end
	return r
end

local function memberIndex(z, player)
	return table.find(z.members, player)
end

local function publish(z, i)
	local a = z.anchor
	a:SetAttribute("Count", #z.members)
	a:SetAttribute("Size", z.size)
	a:SetAttribute("Friends", z.friendsOnly)
	a:SetAttribute("Leader", z.leader and (if z.leader:IsA("Player") then z.leader.DisplayName else z.leader.Name) or "")
	a:SetAttribute("LeaderId", z.leader and z.leader:IsA("Player") and z.leader.UserId or 0)
	a:SetAttribute("Timer", z.timer and math.ceil(z.timer) or -1)
	a:SetAttribute("Ready", readyCount(z))
	a:SetAttribute("Leaving", z.leaving == true)
	for _, p in z.members do
		if p:GetAttribute("CaravanZone") ~= i then
			p:SetAttribute("CaravanZone", i)
		end
		local lead = p == z.leader
		if p:GetAttribute("CaravanLeader") ~= lead then
			p:SetAttribute("CaravanLeader", lead)
		end
		local k = memberIndex(z, p)
		if p:GetAttribute("CaravanSeat") ~= k then
			p:SetAttribute("CaravanSeat", k)
		end
		local ready = z.ready[p] == true
		if p:GetAttribute("CaravanReady") ~= ready then
			p:SetAttribute("CaravanReady", ready)
		end
	end
end


-- friends of the leader, asked once per pair; nil while Roblox has not answered yet
local friendCache: { [string]: boolean } = {}
local asking: { [string]: boolean } = {}
function LobbyService.isFriend(player, leader)
	if not (player:IsA("Player") and leader:IsA("Player")) then
		return true
	end
	local key = player.UserId .. ":" .. leader.UserId
	local known = friendCache[key]
	if known ~= nil then
		return known
	end
	if not asking[key] then
		asking[key] = true
		task.spawn(function()
			local ok, res = pcall(player.IsFriendsWith, player, leader.UserId)
			friendCache[key] = ok and res == true
			asking[key] = nil
		end)
	end
	return nil
end

-- the spot on the carpet for a member (feet height comes from the character)
local function slotCFrame(z, k, root)
	local a = z.anchor.CFrame
	local p = a * SLOTS[(k - 1) % #SLOTS + 1]
	local hum = root.Parent:FindFirstChildOfClass("Humanoid")
	local up = (hum and hum.HipHeight or 2) + root.Size.Y / 2
	local base = a.Position.Y - 3 + 0.9 + up
	local pos = Vector3.new(p.X, base, p.Z)
	return CFrame.lookAt(pos, pos + a.LookVector * Vector3.new(1, 0, 1))
end

local function lock(z, player)
	local root = hrpOf(player)
	if not root then
		return
	end
	local hum = root.Parent:FindFirstChildOfClass("Humanoid")
	if hum and not z.saved[player] then
		z.saved[player] = { jp = hum.JumpPower, jh = hum.JumpHeight, ws = hum.WalkSpeed }
		hum.JumpPower = 0
		hum.JumpHeight = 0
		hum.WalkSpeed = 0
	end
	PlayerService.markTeleport(player, 1.5)
	player.Character:PivotTo(slotCFrame(z, memberIndex(z, player) or 1, root))
end

local function unlock(z, player)
	local s = z.saved[player]
	z.saved[player] = nil
	local root = hrpOf(player)
	local hum = root and root.Parent:FindFirstChildOfClass("Humanoid")
	if s and hum then
		hum.JumpPower = s.jp
		hum.JumpHeight = s.jh
		hum.WalkSpeed = s.ws
	end
end

-- off the carpet, toward the courtyard
local function pushOff(z, player)
	local root = hrpOf(player)
	if not root then
		return
	end
	local back = z.anchor.CFrame * CFrame.new(0, 0, -K.ZONE_HALF - 5)
	PlayerService.markTeleport(player, 1.5)
	player.Character:PivotTo(CFrame.lookAt(back.Position, back.Position + z.anchor.CFrame.LookVector))
end

-- why this traveller may not join carpet i right now (nil = welcome, "wait" = still asking Roblox)
function LobbyService.refusal(i, player)
	local z = zones[i]
	if not z then
		return "none"
	end
	if memberIndex(z, player) then
		return "member"
	end
	if z.leaving then
		return "leaving"
	end
	if #z.members >= z.size then
		return "full"
	end
	if z.friendsOnly and z.leader then
		local f = LobbyService.isFriend(player, z.leader)
		if f == nil then
			return "wait"
		elseif not f then
			return "friends"
		end
	end
	return nil
end

function LobbyService.join(i, player)
	if LobbyService.refusal(i, player) then
		return false
	end
	local z = zones[i]
	table.insert(z.members, player)
	if not z.leader then
		z.leader = player
		z.size = K.SIZE
		z.friendsOnly = false
	end
	player:SetAttribute("CaravanZone", i)
	publish(z, i)
	lock(z, player)
	return true
end

local function reset(z)
	z.leader = nil
	z.size = K.SIZE
	z.friendsOnly = false
	z.timer = nil
	table.clear(z.ready)
end

local function drop(z, i, at)
	local player = z.members[at]
	table.remove(z.members, at)
	z.ready[player] = nil
	unlock(z, player)
	if player.Parent then
		player:SetAttribute("CaravanZone", 0)
		player:SetAttribute("CaravanLeader", false)
		player:SetAttribute("CaravanSeat", 0)
		player:SetAttribute("CaravanReady", false)
	end
	if z.leader == player then
		z.leader = z.members[1]
		if z.leader then
			z.size = math.max(z.size, #z.members)
			notice(z.leader, "You lead the caravan now")
		end
	end
	if #z.members == 0 then
		reset(z)
	end
	publish(z, i)
	for _, p in z.members do
		lock(z, p)
	end
	return player
end

function LobbyService.leave(player)
	for i, z in zones do
		local at = memberIndex(z, player)
		if at and not z.leaving then
			drop(z, i, at)
			return true
		end
	end
	return false
end

-- leader only: how many travellers, who may join, go now
function LobbyService.setSize(player, n)
	local i = player:GetAttribute("CaravanZone") or 0
	local z = zones[i]
	if not z or z.leader ~= player or z.leaving or type(n) ~= "number" then
		return false
	end
	z.size = math.clamp(math.floor(n), math.max(1, #z.members), K.SIZE)
	publish(z, i)
	return true
end

function LobbyService.setFriendsOnly(player, on)
	local i = player:GetAttribute("CaravanZone") or 0
	local z = zones[i]
	if not z or z.leader ~= player or z.leaving then
		return false
	end
	z.friendsOnly = on == true
	publish(z, i)
	return true
end

function LobbyService.startNow(player)
	local i = player:GetAttribute("CaravanZone") or 0
	local z = zones[i]
	if not z or z.leader ~= player or z.leaving then
		return false
	end
	z.timer = math.min(z.timer or K.WAIT, K.START_WAIT)
	z.ready[player] = true
	publish(z, i)
	return true
end

-- the timer for a zone right now (pure, unit tested)
function LobbyService.nextTimer(timer, count, ready, dt, size)
	if count == 0 then
		return nil
	end
	local t = (timer or K.WAIT) - dt
	if count >= (size or K.SIZE) then
		t = math.min(t, K.FULL_WAIT)
	end
	if ready >= count then
		t = math.min(t, K.READY_WAIT)
	end
	return t
end

local REFUSE = {
	full = "This caravan is full",
	leaving = "This caravan is setting out",
}

local function launch(i, z)
	z.leaving = true
	publish(z, i)
	local party = table.clone(z.members)
	local travellers = {}
	for _, p in party do
		if p:IsA("Player") then
			table.insert(travellers, p)
			Metrics.onboard(p, "Launched")
		end
		PlayerService.markTeleport(p, 10)
	end
	task.spawn(function()
		local ok, err = pcall(function()
			CaravanServers.send(i, travellers)
		end)
		if not ok then
			warn("[Kervan] caravan teleport failed: " .. tostring(err))
			z.leaving = false
			z.timer = K.RETRY
			for _, p in party do
				if p.Parent then
					notice(p, "The road is blocked - trying again")
				end
			end
			publish(z, i)
		end
	end)
end

local refusedUntil: { [Instance]: number } = {}

function LobbyService.step(dt)
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local root = hrpOf(player)
		local here = root and LobbyService.zoneAt(root.Position)
		local cur = player:GetAttribute("CaravanZone") or 0
		local z = zones[cur]
		if z and memberIndex(z, player) then
			if not root then
				LobbyService.leave(player)
			elseif here ~= cur and not z.leaving then
				lock(z, player)
			end
		elseif here then
			local why = LobbyService.refusal(here, player)
			if not why then
				LobbyService.join(here, player)
			elseif why ~= "wait" and why ~= "member" and (refusedUntil[player] or 0) <= now then
				refusedUntil[player] = now + K.BOUNCE
				local zz = zones[here]
				notice(player, if why == "friends" then string.format("Only friends of %s can join", zz.leader.DisplayName) else REFUSE[why] or "You cannot join")
				pushOff(zz, player)
			end
		end
	end
	for i, z in zones do
		for k = #z.members, 1, -1 do
			if not z.members[k].Parent then
				drop(z, i, k)
			end
		end
		if not z.leaving then
			z.timer = LobbyService.nextTimer(z.timer, #z.members, readyCount(z), dt, z.size)
			if z.timer and z.timer <= 0 then
				z.timer = 0
				launch(i, z)
			end
		end
		publish(z, i)
	end
end

local function startLobby(remotes)
	local lobby = Workspace:WaitForChild("Lobby")
	for _, d in lobby:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "CaravanZone" then
			local i = d:GetAttribute("CaravanIndex")
			zones[i] = newZone(d)
			publish(zones[i], i)
		end
	end
	local readyAt: { [Player]: number } = {}
	Players.PlayerRemoving:Connect(function(p)
		readyAt[p] = nil
		refusedUntil[p] = nil
	end)
	remotes.Caravan.OnServerEvent:Connect(function(player, action, arg)
		local now = os.clock()
		if (readyAt[player] or 0) > now then
			return
		end
		readyAt[player] = now + 0.3
		if action == "ready" then
			local i = player:GetAttribute("CaravanZone") or 0
			local z = zones[i]
			if z and memberIndex(z, player) and not z.leaving then
				z.ready[player] = if z.ready[player] then nil else true
				publish(z, i)
			end
		elseif action == "leave" then
			local i = player:GetAttribute("CaravanZone") or 0
			local z = zones[i]
			if z and LobbyService.leave(player) then
				refusedUntil[player] = os.clock() + K.BOUNCE
				pushOff(z, player)
			end
		elseif action == "size" then
			LobbyService.setSize(player, arg)
		elseif action == "friends" then
			LobbyService.setFriendsOnly(player, arg)
		elseif action == "start" then
			LobbyService.startNow(player)
		end
	end)
	Players.PlayerAdded:Connect(function(p)
		p:SetAttribute("CaravanZone", 0)
	end)
	for _, p in Players:GetPlayers() do
		p:SetAttribute("CaravanZone", 0)
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.2 then
			LobbyService.step(acc)
			acc = 0
		end
	end)
end

-- journey servers: remember which caravan zone sent the players (the way back to the Han is JourneyService.goHome)
local function startJourney()
	Players.PlayerAdded:Connect(function(player)
		local data = player:GetJoinData().TeleportData
		if type(data) == "table" and type(data.caravan) == "number" then
			Workspace:SetAttribute("Caravan", data.caravan)
		end
	end)
end

function LobbyService.start()
	local remotes = Net.server()
	if Config.isJourney() then
		startJourney()
	else
		startLobby(remotes)
	end
end

return LobbyService
