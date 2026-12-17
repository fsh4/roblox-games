--!strict
-- v27 oasis water (see Shared/Water): makes the stops' ponds wadeable, marks who stands in water (InWater) or is
-- still wet (Wet) for the warmth sum, and lets a camel standing in a pond drink: its energy refills and, once a
-- visit, it gets a treat (a quick boost, its tiredness gone).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Water = require(Shared.Water)

local WaterService = {}
WaterService.parts = {} :: { [BasePart]: boolean }

local CamelService = require(script.Parent.CamelService)
local remotes
local wetUntil: { [Player]: number } = {}

local function add(d: Instance)
	if d:IsA("BasePart") and Water.big(d) then
		d.CanCollide = false
		d.CanQuery = false
		d.CanTouch = false
		d.Transparency = math.max(d.Transparency, 0.12)
		WaterService.parts[d] = true
		if d:GetAttribute("Terrain") then
			local cf, size = Water.fill(d)
			pcall(function()
				Workspace.Terrain:FillBlock(cf, size, Enum.Material.Water)
			end)
		end
	end
end

local function drain(d: BasePart)
	if d:GetAttribute("Terrain") and WaterService.parts[d] then
		local cf, size = Water.fill(d)
		pcall(function()
			Workspace.Terrain:FillBlock(cf, size, Enum.Material.Air)
		end)
	end
end

function WaterService.watch(root: Instance)
	for _, d in root:GetDescendants() do
		add(d)
	end
	root.DescendantAdded:Connect(add)
	root.DescendantRemoving:Connect(function(d)
		if d:IsA("BasePart") then
			drain(d)
			WaterService.parts[d] = nil
		end
	end)
end

local function set(inst: Instance, key: string, v: any)
	if inst:GetAttribute(key) ~= v then
		inst:SetAttribute(key, v)
	end
end

-- a player in water, or still wet; returns whether they stand in it
function WaterService.stepPlayer(player: Player, now: number): boolean
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local inside = false
	if root and hum and hum.Health > 0 and not hum.Sit then
		inside = Water.find(WaterService.parts, root.Position) ~= nil
	end
	if inside then
		wetUntil[player] = now + Water.WET
	end
	set(player, "InWater", inside)
	set(player, "Wet", inside or (wetUntil[player] or 0) > now)
	return inside
end

-- a camel in water drinks when it stands still; the first drink at each pond is a treat
function WaterService.stepCamel(st, dt: number)
	local model = st.model
	local root = model:FindFirstChild("Root") :: BasePart?
	if not root or not st.owner or st.ambient then
		return
	end
	local pond = Water.find(WaterService.parts, root.Position)
	set(model, "InWater", pond ~= nil)
	if not pond then
		return
	end
	local speed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
	if speed > 4 then
		return
	end
	local energy = model:GetAttribute("Feed") or 100
	local gain = Water.DRINK * dt
	if st.treatAt ~= Water.pondOf(pond) then
		st.treatAt = Water.pondOf(pond)
		gain += Water.TREAT
		if st.fat then
			st.fat.fatigue = 0
			st.fat.tired = false
		end
		model:SetAttribute("Treat", (model:GetAttribute("Treat") or 0) + 1)
		if remotes and typeof(st.owner) == "Instance" then
			remotes.Notify:FireClient(st.owner, "good", "A cool drink", "your camel drinks from the pond - rested and refreshed", "check")
		end
	end
	if energy < 100 then
		CamelService.setNeeds(model, energy + gain)
		set(model, "Drinking", true)
	else
		set(model, "Drinking", false)
	end
end

function WaterService.step(dt: number)
	local now = os.clock()
	for _, p in Players:GetPlayers() do
		WaterService.stepPlayer(p, now)
	end
	for _, st in CamelService.camels do
		WaterService.stepCamel(st :: any, dt)
	end
end

function WaterService.start()
	if not Config.isJourney() then
		return
	end
	remotes = Net.server()
	local t = Workspace.Terrain
	t.WaterColor = Water.LOOK.color
	t.WaterTransparency = Water.LOOK.transparency
	t.WaterReflectance = Water.LOOK.reflectance
	t.WaterWaveSize = Water.LOOK.waveSize
	t.WaterWaveSpeed = Water.LOOK.waveSpeed
	task.spawn(function()
		local j = Workspace:WaitForChild("Journey", 60)
		if j then
			WaterService.watch(j)
		end
		Workspace.ChildAdded:Connect(function(c)
			if c.Name == "Journey" then
				WaterService.watch(c)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(p)
		wetUntil[p] = nil
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then
			return
		end
		local ok, err = pcall(WaterService.step, acc)
		acc = 0
		if not ok then
			warn("[Kervan] water: " .. tostring(err))
		end
	end)
end

return WaterService
