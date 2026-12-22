-- The katar: camels tied nose to tail in one line. Anyone may tie their own camel on behind another player's
-- camel (it joins the end of that line); the line follows whoever leads or rides the first camel. A tied camel
-- can still be ridden: its rider sits as a passenger and keeps their hands free. Camels in a line share one
-- feed (what one is given flows to the hungriest), tire a little less, and the first camel never outruns the
-- slowest one behind it. A camel that lies down, loses its owner or falls too far behind drops out, and the
-- camels behind it close up on the one in front.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Camel = require(ReplicatedStorage.Shared.Creatures.Camel)
local CamelService = require(script.Parent.CamelService)

local C = Config.CAMEL
local KatarService = {}

local remotes
local nextId = 0
local lastAsk = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function tell(who, tone, title, text)
	if remotes and typeof(who) == "Instance" and who:IsA("Player") then
		remotes.Notify:FireClient(who, tone, title, text, "camel")
	end
end

local function nameOf(who): string
	if typeof(who) == "Instance" and who:IsA("Player") then
		return who.DisplayName
	end
	return if type(who) == "table" and who.DisplayName then who.DisplayName else "A traveller"
end

-- every camel gets a number the clients use to find the camel in front
function KatarService.idOf(st): number
	local id = st.model:GetAttribute("CamelId")
	if not id then
		nextId += 1
		id = nextId
		st.model:SetAttribute("CamelId", id)
	end
	return id
end

-- the camel tied directly behind this one (a line only ever grows at its tail, so there is one at most)
function KatarService.behind(st)
	for _, other in CamelService.camels do
		if other.tiedTo == st then
			return other
		end
	end
	return nil
end

function KatarService.head(st)
	local h, guard = st, 0
	while h.tiedTo and guard < 16 do
		h = h.tiedTo
		guard += 1
	end
	return h
end

-- the whole line from its first camel back
function KatarService.members(st)
	local out = {}
	local cur, guard = KatarService.head(st), 0
	while cur and guard < 16 do
		table.insert(out, cur)
		cur = KatarService.behind(cur)
		guard += 1
	end
	return out
end

-- this camel and every camel tied on behind it
function KatarService.tail(st)
	local out = {}
	local cur, guard = st, 0
	while cur and guard < 16 do
		table.insert(out, cur)
		cur = KatarService.behind(cur)
		guard += 1
	end
	return out
end

local function setTie(st, front)
	st.tiedTo = front
	st.snapT = 0
	st.model:SetAttribute("TiedTo", if front then KatarService.idOf(front) else 0)
	if front then
		KatarService.idOf(st)
	end
end

KatarService.link = setTie

local function linable(st)
	return st and st.kind == "Ride" and st.owner ~= nil and not st.ambient and not st.drive and st.model.Parent ~= nil
end

local function hrp(player)
	local ch = typeof(player) == "Instance" and player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		return ch:FindFirstChild("HumanoidRootPart")
	end
	return nil
end

-- can this player's camel go on behind `target` right now? Returns the camel it would follow, or nil and why
function KatarService.check(player, target)
	if not Config.isJourney() then
		return nil, "Camels are tied on the road"
	end
	local mine = CamelService.ownedBy(player)
	local own = mine and CamelService.camels[mine]
	local other = target and CamelService.camels[target]
	if not linable(own) or not linable(other) or own == other then
		return nil, "No camel to tie on to"
	end
	if own.tiedTo then
		return nil, "Your camel is already in a line"
	end
	if own.model:GetAttribute("Down") or other.model:GetAttribute("Down") then
		return nil, "A camel that lies down can't walk in a line"
	end
	local line = KatarService.members(other)
	for _, m in line do
		if m == own then
			return nil, "That camel is already behind yours"
		end
	end
	if #line + #KatarService.tail(own) > C.LINE_MAX then
		return nil, string.format("A line holds %d camels", C.LINE_MAX)
	end
	local root = hrp(player)
	local riding = own.rider == player
	if not riding and (not root or flat(root.Position - own.model.Root.Position).Magnitude > 18) then
		return nil, "Stand by your camel"
	end
	local last = line[#line]
	local slot = Camel.lineSlot(last.model.Root.CFrame)
	if flat(slot - own.model.Root.Position).Magnitude > C.LINE_REACH then
		return nil, "Bring your camel up behind theirs"
	end
	return last
end

function KatarService.tie(player, target): boolean
	local front, why = KatarService.check(player, target)
	if not front then
		tell(player, "warn", why)
		return false
	end
	local own = CamelService.camels[CamelService.ownedBy(player)]
	CamelService.release(own)
	own.whistle = nil
	setTie(own, front)
	if own.gait == "Rest" and CamelService.stand then
		CamelService.stand(own)
	end
	KatarService.refresh()
	local size = #KatarService.members(own)
	tell(player, "good", "Your camel is in the line", string.format("%d camels walk together", size))
	if front.owner ~= player then
		tell(front.owner, "good", nameOf(player) .. " tied on behind you", "lead the way - the line follows")
	end
	return true
end

-- take a camel out of its line; the camel behind it, if any, stays tied to it
function KatarService.untie(st, why: string?)
	if not st or not st.tiedTo then
		return false
	end
	setTie(st, nil)
	st.model:SetAttribute("LineCap", nil)
	KatarService.refresh()
	if why then
		tell(st.owner, "warn", why)
	end
	return true
end

-- a camel leaves its line for good (lies down, owner gone): the ones behind it close up on the one in front
function KatarService.dropOut(st, why: string?)
	if not st then
		return
	end
	local front = st.tiedTo
	local back = KatarService.behind(st)
	if st.tiedTo then
		setTie(st, nil)
	end
	if back then
		if front and #KatarService.members(front) + #KatarService.tail(back) <= C.LINE_MAX then
			setTie(back, front)
		else
			setTie(back, nil)
		end
		if why then
			tell(back.owner, "warn", why, if front then "your camel closed up on the next one" else "your camel is off the line")
		end
	end
	st.model:SetAttribute("LineCap", nil)
	KatarService.refresh()
end

-- the owner of a camel lets the camel tied behind theirs go
function KatarService.cut(player): boolean
	local mine = CamelService.ownedBy(player)
	local own = mine and CamelService.camels[mine]
	local back = own and KatarService.behind(own)
	if not back then
		return false
	end
	KatarService.untie(back)
	tell(back.owner, "warn", nameOf(player) .. " untied your camel", "it waits where it is")
	tell(player, "good", "Rope untied")
	return true
end

function KatarService.untieOwn(player): boolean
	local mine = CamelService.ownedBy(player)
	local own = mine and CamelService.camels[mine]
	if not own or not own.tiedTo then
		return false
	end
	local root = hrp(player)
	if own.rider ~= player and (not root or flat(root.Position - own.model.Root.Position).Magnitude > 18) then
		return false
	end
	KatarService.untie(own)
	tell(player, "good", "Your camel is off the line")
	return true
end

-- what a camel in a line may go at: its feed, its wounds, its load and how tired it is
local function speedOf(st): number
	local m = st.model
	local cap = math.min(m:GetAttribute("NeedSpeed") or C.GALLOP, if m:GetAttribute("Tired") then C.WALK else C.GALLOP)
	return cap * (m:GetAttribute("LoadSpeed") or 1)
end

-- the line attributes the clients read: LineSize on every camel, LineCap on a first camel with others behind
function KatarService.refresh()
	for _, st in CamelService.camels do
		if linable(st) then
			local size = if st.tiedTo or KatarService.behind(st) then #KatarService.members(st) else 0
			if st.model:GetAttribute("LineSize") ~= size then
				st.model:SetAttribute("LineSize", size)
			end
			st.inLine = size > 1
			if not st.tiedTo and size > 1 then
				local slow = math.huge
				for i, m in KatarService.members(st) do
					if i > 1 then
						slow = math.min(slow, speedOf(m))
					end
				end
				st.model:SetAttribute("LineCap", math.floor(slow * C.LINE_HEAD * 10) / 10)
			elseif st.model:GetAttribute("LineCap") ~= nil then
				st.model:SetAttribute("LineCap", nil)
			end
		end
	end
end

-- shared feed: points flow from the fullest camel in a line to the hungriest
function KatarService.share(dt: number)
	local seen = {}
	for _, st in CamelService.camels do
		if st.inLine and not st.tiedTo and not seen[st] then
			local line = KatarService.members(st)
			local hi, lo
			for _, m in line do
				seen[m] = true
				if not m.model:GetAttribute("Down") then
					local v = m.model:GetAttribute("Feed") or 100
					if not hi or v > (hi.model:GetAttribute("Feed") or 100) then
						hi = m
					end
					if not lo or v < (lo.model:GetAttribute("Feed") or 100) then
						lo = m
					end
				end
			end
			if hi and lo and hi ~= lo then
				local a, b = hi.model:GetAttribute("Feed") or 100, lo.model:GetAttribute("Feed") or 100
				if a - b > 6 then
					local give = math.min(C.LINE_SHARE * dt, (a - b) / 2)
					CamelService.setNeeds(hi.model, a - give)
					CamelService.setNeeds(lo.model, b + give)
				end
			end
		end
	end
end

-- a tied camel stuck far behind its place slips the rope
function KatarService.watch(dt: number)
	for _, st in CamelService.camels do
		local front = st.tiedTo
		if front then
			if not front.model.Parent or not CamelService.camels[front.model] then
				KatarService.dropOut(st)
			else
				local slot = Camel.lineSlot(front.model.Root.CFrame)
				if flat(slot - st.model.Root.Position).Magnitude > C.LINE_BREAK then
					st.snapT = (st.snapT or 0) + dt
					if st.snapT > C.LINE_SNAP then
						KatarService.untie(st, "The rope slipped - your camel fell behind")
					end
				else
					st.snapT = 0
				end
			end
		end
	end
end

function KatarService.start()
	CamelService.lineOut = KatarService.dropOut
	CamelService.untie = KatarService.untie
	CamelService.lineOf = KatarService.members
	if not Config.isJourney() then
		return
	end
	remotes = Net.server()
	for _, st in CamelService.camels do
		KatarService.idOf(st)
	end
	remotes.Katar.OnServerEvent:Connect(function(player, action, target)
		local now = os.clock()
		if (lastAsk[player] or 0) > now - 0.4 then
			return
		end
		lastAsk[player] = now
		if action == "tie" and typeof(target) == "Instance" and target:IsA("Model") then
			KatarService.tie(player, target)
		elseif action == "untie" then
			KatarService.untieOwn(player)
		elseif action == "cut" then
			KatarService.cut(player)
		elseif action == "ride" and typeof(target) == "Instance" and target:IsA("Model") then
			CamelService.board(player, target)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAsk[player] = nil
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.5 then
			return
		end
		local step = acc
		acc = 0
		local ok, err = pcall(function()
			KatarService.watch(step)
			KatarService.refresh()
			KatarService.share(step)
		end)
		if not ok then
			warn("[Kervan] katar: " .. tostring(err))
		end
	end)
end

return KatarService
