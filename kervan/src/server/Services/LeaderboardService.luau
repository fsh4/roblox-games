-- v44 the lobby podium: the three best travellers by merit ride the small camels on it. Merit goes to an ordered
-- store from every lobby; the top of that store, with whoever is in this lobby right now, picks the riders.
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local LeaderboardService = {}

LeaderboardService.STORE = "KervanMerit"
LeaderboardService.REFRESH = 90
LeaderboardService.SCALE = 0.8 -- half a traveller on a stand built 1.6 times larger (map/props/Stations.luau)
LeaderboardService.TAG = "PodiumRider"
local COLORS = { Color3.fromRGB(255, 208, 74), Color3.fromRGB(222, 228, 236), Color3.fromRGB(226, 146, 88) }

local store: OrderedDataStore? = nil
local written: { [number]: number } = {}
local names: { [number]: string } = {}
local seats: { [number]: BasePart } = {}
local riders: { [number]: { userId: number, merit: number, model: Model } } = {}

-- the best `n` from the store and the players here, highest merit first
function LeaderboardService.merge(stored: { { userId: number, merit: number } }, here: { { userId: number, merit: number } }, n: number)
	local best: { [number]: number } = {}
	for _, list in { stored, here } do
		for _, e in list do
			if e.merit > 0 and e.merit > (best[e.userId] or -1) then
				best[e.userId] = e.merit
			end
		end
	end
	local out = {}
	for userId, merit in best do
		table.insert(out, { userId = userId, merit = merit })
	end
	table.sort(out, function(a, b)
		return if a.merit == b.merit then a.userId < b.userId else a.merit > b.merit
	end)
	while #out > n do
		table.remove(out)
	end
	return out
end

local function here()
	local out = {}
	for _, p in Players:GetPlayers() do
		local m = p:GetAttribute("Merit")
		if type(m) == "number" and p.UserId > 0 then
			table.insert(out, { userId = p.UserId, merit = math.floor(m) })
			names[p.UserId] = p.DisplayName
		end
	end
	return out
end

local function note(list)
	if not store then
		return
	end
	for _, e in list do
		if written[e.userId] ~= e.merit then
			local ok = pcall(function()
				(store :: OrderedDataStore):SetAsync(tostring(e.userId), e.merit)
			end)
			if ok then
				written[e.userId] = e.merit
			end
		end
	end
end

local function fetch()
	local out = {}
	if not store then
		return out
	end
	local ok, pages = pcall(function()
		return (store :: OrderedDataStore):GetSortedAsync(false, 10)
	end)
	if ok and pages then
		for _, e in pages:GetCurrentPage() do
			local id = tonumber(e.key)
			if id and type(e.value) == "number" then
				table.insert(out, { userId = id, merit = e.value })
			end
		end
	end
	return out
end

local function nameOf(userId: number): string
	if not names[userId] then
		local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		names[userId] = if ok and n then n else "Traveller"
	end
	return names[userId]
end

function LeaderboardService.thousands(n: number): string
	local s = tostring(math.floor(n))
	local out = ""
	while #s > 3 do
		out = "," .. string.sub(s, -3) .. out
		s = string.sub(s, 1, -4)
	end
	return s .. out
end

local function tag(model: Model, place: number, name: string, merit: number)
	local head = model:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	local g = Instance.new("BillboardGui")
	g.Name = "PodiumTag"
	g.Size = UDim2.fromScale(3.4, 1)
	g.StudsOffsetWorldSpace = Vector3.new(0, 1.3, 0)
	g.MaxDistance = 36
	g.LightInfluence = 0
	g.Adornee = head
	local top = Instance.new("TextLabel")
	top.BackgroundTransparency = 1
	top.Size = UDim2.new(1, 0, 0.58, 0)
	top.Font = Enum.Font.FredokaOne
	top.TextScaled = true
	top.TextColor3 = COLORS[place]
	top.Text = string.format("#%d  %s", place, name)
	local s1 = Instance.new("UIStroke")
	s1.Thickness = 1.5
	s1.Color = Color3.fromRGB(40, 24, 12)
	s1.Parent = top
	top.Parent = g
	local sub = top:Clone()
	sub.Position = UDim2.fromScale(0, 0.6)
	sub.Size = UDim2.new(1, 0, 0.4, 0)
	sub.TextColor3 = Color3.fromRGB(250, 238, 210)
	sub.Text = LeaderboardService.thousands(merit) .. " merit"
	sub.Parent = g
	g.Parent = head
end

-- the traveller's own avatar, small, seated on the camel of this place (the riding pose is set on clients)
function LeaderboardService.seat(place: number, userId: number, merit: number): Model?
	local spot = seats[place]
	if not spot then
		return nil
	end
	local ok, model = pcall(Players.CreateHumanoidModelFromUserIdAsync, Players, userId)
	if not ok or not model then
		return nil
	end
	model.Name = "PodiumRider" .. place
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	end
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d.Name == "HumanoidRootPart"
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
		end
	end
	model:ScaleTo(LeaderboardService.SCALE)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hips = model:FindFirstChild("LowerTorso") :: BasePart?
	if not root then
		model:Destroy()
		return nil
	end
	local lift = if hips then root.Position.Y - (hips.Position.Y - hips.Size.Y / 2) else 0.6
	model:PivotTo(spot.CFrame * CFrame.new(0, lift, 0))
	model:SetAttribute("Place", place)
	tag(model, place, nameOf(userId), merit)
	CollectionService:AddTag(model, LeaderboardService.TAG)
	model.Parent = spot.Parent
	return model
end

function LeaderboardService.refresh()
	local mine = here()
	note(mine)
	local top = LeaderboardService.merge(fetch(), mine, 3)
	for place = 1, 3 do
		local want = top[place]
		local cur = riders[place]
		if cur and want and cur.userId == want.userId and cur.merit == want.merit then
			continue
		end
		if cur then
			cur.model:Destroy()
			riders[place] = nil
		end
		if want then
			local m = LeaderboardService.seat(place, want.userId, want.merit)
			if m then
				riders[place] = { userId = want.userId, merit = want.merit, model = m }
			end
		end
	end
end

function LeaderboardService.riders()
	return riders
end

function LeaderboardService.start()
	if Config.isJourney() then
		return
	end
	local lobby = Workspace:WaitForChild("Lobby", 30)
	if not lobby then
		return
	end
	for _, d in lobby:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "PodiumSeat" then
			seats[d:GetAttribute("Place") :: number] = d
		end
	end
	local ok, s = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, LeaderboardService.STORE)
	if ok then
		store = s
	end
	task.spawn(function()
		task.wait(8)
		while true do
			pcall(LeaderboardService.refresh)
			task.wait(LeaderboardService.REFRESH)
		end
	end)
end

return LeaderboardService
