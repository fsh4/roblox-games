-- Lobby flow (C2.2): four caravan carpets by the gate. Step on one to join (up to 4), the timer starts at 20 s,
-- drops to 5 s when full and to 3 s when everyone is ready, then the party is teleported together into a new
-- reserved server of this place (a journey). On a journey server the return pads send you back to a lobby.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local PlayerService = require(script.Parent.PlayerService)

local K = Config.CARAVAN
local LobbyService = {}

local zones = {} -- index -> { anchor, members = { Player }, ready = { [Player] = true }, timer, leaving }
LobbyService.zones = zones

local function hrpOf(player)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	return ch and hum and hum.Health > 0 and ch:FindFirstChild("HumanoidRootPart")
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

local function publish(z, i)
	local a = z.anchor
	local n = #z.members
	a:SetAttribute("Count", n)
	a:SetAttribute("Timer", z.timer and math.ceil(z.timer) or -1)
	local r = 0
	for _ in z.ready do
		r += 1
	end
	a:SetAttribute("Ready", r)
	a:SetAttribute("Leaving", z.leaving == true)
	for _, p in z.members do
		if p:GetAttribute("CaravanZone") ~= i then
			p:SetAttribute("CaravanZone", i)
		end
	end
end

local function memberIndex(z, player)
	return table.find(z.members, player)
end

function LobbyService.join(i, player)
	local z = zones[i]
	if not z or z.leaving or #z.members >= K.SIZE or memberIndex(z, player) then
		return false
	end
	table.insert(z.members, player)
	player:SetAttribute("CaravanZone", i)
	publish(z, i)
	return true
end

function LobbyService.leave(player)
	for i, z in zones do
		local at = memberIndex(z, player)
		if at and not z.leaving then
			table.remove(z.members, at)
			z.ready[player] = nil
			player:SetAttribute("CaravanZone", 0)
			publish(z, i)
			return true
		end
	end
	return false
end

-- the timer for a zone right now (pure, unit tested)
function LobbyService.nextTimer(timer, count, ready, dt)
	if count == 0 then
		return nil
	end
	local t = (timer or K.WAIT) - dt
	if count >= K.SIZE then
		t = math.min(t, K.FULL_WAIT)
	end
	if ready >= count then
		t = math.min(t, K.READY_WAIT)
	end
	return t
end

local function launch(i, z)
	z.leaving = true
	publish(z, i)
	local party = table.clone(z.members)
	local ids = {}
	for _, p in party do
		if p:IsA("Player") then
			table.insert(ids, p.UserId)
		end
		PlayerService.markTeleport(p, 10)
	end
	task.spawn(function()
		local ok, err = pcall(function()
			local code = TeleportService:ReserveServer(game.PlaceId)
			local opts = Instance.new("TeleportOptions")
			opts.ReservedServerAccessCode = code
			opts:SetTeleportData({ caravan = i, party = ids })
			TeleportService:TeleportAsync(game.PlaceId, party, opts)
		end)
		if not ok then
			warn("[Kervan] caravan teleport failed: " .. tostring(err))
			z.leaving = false
			z.timer = K.RETRY
			for _, p in party do
				if p.Parent then
					p:SetAttribute("CaravanNotice", "The road is blocked - trying again")
				end
			end
			publish(z, i)
		end
	end)
end

function LobbyService.step(dt)
	for _, player in Players:GetPlayers() do
		local root = hrpOf(player)
		local here = root and LobbyService.zoneAt(root.Position)
		local cur = player:GetAttribute("CaravanZone") or 0
		if cur ~= 0 and here ~= cur then
			LobbyService.leave(player)
			cur = 0
		end
		if here and cur == 0 then
			LobbyService.join(here, player)
		end
	end
	for i, z in zones do
		for k = #z.members, 1, -1 do
			if not z.members[k].Parent then
				z.ready[z.members[k]] = nil
				table.remove(z.members, k)
			end
		end
		if not z.leaving then
			local r = 0
			for _ in z.ready do
				r += 1
			end
			z.timer = LobbyService.nextTimer(z.timer, #z.members, r, dt)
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
			zones[i] = { anchor = d, members = {}, ready = {}, timer = nil, leaving = false }
			publish(zones[i], i)
		end
	end
	for _, d in lobby:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Station" and d:GetAttribute("Station") == "Shop" then
			local p = Instance.new("ProximityPrompt")
			p.Name = "ShopPrompt"
			p.ActionText = "Shop"
			p.KeyboardKeyCode = Enum.KeyCode.E
			p.HoldDuration = 0
			p.MaxActivationDistance = 10
			p.RequiresLineOfSight = false
			p.Style = Enum.ProximityPromptStyle.Custom
			p:SetAttribute("Short", "SHOP")
			p.Parent = d
		end
	end
	remotes.Caravan.OnServerEvent:Connect(function(player, action)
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
			local root = hrpOf(player)
			if z and LobbyService.leave(player) and root then
				local back = z.anchor.CFrame * CFrame.new(0, 0, -K.ZONE_HALF - 5) -- off the carpet, toward the courtyard
				PlayerService.markTeleport(player, 1.5)
				player.Character:PivotTo(CFrame.lookAt(back.Position, back.Position + z.anchor.CFrame.LookVector))
			end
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

-- journey servers: pads marked TeleportTo = "Lobby" send you back to a public lobby server
local function startJourney()
	local last = {}
	local road = Workspace:FindFirstChild("RoadPreview")
	if not road then
		return
	end
	for _, d in road:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("TeleportTo") == "Lobby" then
			d.Touched:Connect(function(hit)
				local player = Players:GetPlayerFromCharacter(hit.Parent)
				if not player or (last[player] and os.clock() - last[player] < 5) then
					return
				end
				last[player] = os.clock()
				local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, { player })
				if not ok then
					warn("[Kervan] back to lobby failed: " .. tostring(err))
				end
			end)
		end
	end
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
