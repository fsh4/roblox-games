-- Lobby shop: dresses the merchant NPC (hidden under his counter; every client raises him locally) and
-- sells supplies for silver. The client only asks; price, purse, stock limit and distance are checked here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Shop = require(Shared.Shop)
local DataService = require(script.Parent.DataService)
local ShopMeshes = require(script.Parent.ShopMeshes)
local Metrics = require(script.Parent.Metrics)

local ShopService = {}

-- Creator Store outfit: a desert merchant (all free to use on an NPC through a HumanoidDescription)
ShopService.OUTFIT = {
	Head = 138466702852029, -- "Rogueish Good Looks" dynamic head (Roblox): FaceControls for the face animation
	MoodAnimation = 112168273527580,
	HatAccessory = "9548228915", -- Decorated Turban
	FaceAccessory = "158066137", -- Andrew's Beard (Roblox)
	Shirt = 117233850870346, -- Bedouin +
	Pants = 106692209080393, -- Bedouin -
}
ShopService.SKIN = Color3.fromRGB(196, 140, 98)
ShopService.HIDE_DEPTH = 7

local last = {}

local function describe(look)
	local d = Instance.new("HumanoidDescription")
	for k, v in (look and look.outfit) or ShopService.OUTFIT do
		(d :: any)[k] = v
	end
	for _, part in { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" } do
		(d :: any)[part] = (look and look.skin) or ShopService.SKIN
	end
	d.HeightScale = 1.05
	d.WidthScale = 1.08
	d.DepthScale = 1.05
	d.HeadScale = 1.1
	return d
end

local function plainRig()
	local d = Instance.new("HumanoidDescription")
	for _, part in { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" } do
		(d :: any)[part] = ShopService.SKIN
	end
	return d
end

-- the merchant model, feet on the spot, sunk HIDE_DEPTH studs (clients raise him when someone comes near)
function ShopService.buildMerchant(spot: BasePart, look: any?)
	local ok, model = pcall(Players.CreateHumanoidModelFromDescriptionAsync, Players, describe(look), Enum.HumanoidRigType.R15)
	if not ok then
		warn("[Kervan] merchant outfit failed, plain rig: " .. tostring(model))
		ok, model = pcall(Players.CreateHumanoidModelFromDescriptionAsync, Players, plainRig(), Enum.HumanoidRigType.R15)
	end
	if not ok then
		warn("[Kervan] merchant rig failed: " .. tostring(model))
		return nil
	end
	model.Name = "Merchant"
	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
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
	local root = model.HumanoidRootPart
	local up = hum.HipHeight + root.Size.Y / 2
	local shown = spot.CFrame * CFrame.new(0, up, 0)
	model:SetAttribute("ShownY", up)
	model:SetAttribute("HideDepth", ShopService.HIDE_DEPTH)
	model:PivotTo(shown * CFrame.new(0, -ShopService.HIDE_DEPTH, 0))
	model:SetAttribute("Merchant", true)
	return model
end

local function nearShop(player, station)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return hrp and station and (hrp.Position - station.Position).Magnitude <= Shop.BUY_RANGE
end

-- one purchase request; returns ok, reason/item
function ShopService.buy(player, id, station)
	local now = os.clock()
	if last[player] and now - last[player] < Shop.COOLDOWN then
		return false, "busy"
	end
	last[player] = now
	if station and not nearShop(player, station) then
		return false, "far"
	end
	local data = DataService.get(player)
	if not data then
		return false, "data"
	end
	local ok, res = Shop.canBuy(data.Silver, (type(id) == "string" and data.Supplies[id]) or 0, id)
	if not ok then
		return false, res
	end
	DataService.change(player, function(d)
		d.Silver -= res.price
		d.Supplies[res.id] = (d.Supplies[res.id] or 0) + 1
	end)
	Metrics.silver(player, -res.price, DataService.get(player) and DataService.get(player).Silver or 0, Enum.AnalyticsEconomyTransactionType.Shop.Name, "Supply:" .. tostring(res.id))
	return true, res
end

function ShopService.start()
	if Config.isJourney() then
		return
	end
	local lobby = Workspace:FindFirstChild("Lobby")
	local spot, station
	if lobby then
		for _, d in lobby:GetDescendants() do
			if d:IsA("BasePart") then
				if d.Name == "ShopkeeperSpot" then
					spot = d
				elseif d.Name == "Station" and d:GetAttribute("Station") == "Shop" then
					station = d
				end
			end
		end
	end
	if lobby then
		task.spawn(ShopMeshes.build, lobby)
	end
	if spot then
		local m = ShopService.buildMerchant(spot)
		if m then
			m.Parent = spot.Parent
		end
	end
	local remotes = Net.server()
	remotes.Shop.OnServerEvent:Connect(function(player, action, id)
		if action ~= "buy" then
			return
		end
		local ok, res = ShopService.buy(player, id, station)
		remotes.Shop:FireClient(player, "result", if type(id) == "string" then id else "", ok, if ok then "ok" else res)
	end)
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
end

return ShopService
