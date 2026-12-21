-- One place, two kinds of server. A reserved server (made by the lobby's caravan teleport) is a journey;
-- every public server is the lobby (Kervan Hani). Each keeps only its own map and sets Workspace.Mode.
-- The journey world itself is laid out by JourneyService from ServerStorage.JourneyKit.
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local WorldService = {}

-- v52 distance: the first CLEAR studs stay crisp, past them the air fades things softly, and from 340 studs a light
-- lens blur joins in. FarIntensity stays under 0.22: the engine jumps to a much stronger blur there.
WorldService.CLEAR = 150

local function lockBlockout(root)
	for _, inst in root:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.Anchored = true
		end
	end
end

function WorldService.isReserved(): boolean
	return game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
end

-- J1 / LihFolk golden hour for the open desert: low warm sun, soft warm shadows, hazy horizon
-- warm, saturated afternoon (LihFolk "bright cartoon" preset pushed toward golden): low haze so the desert is not washed out
local function effect(class, name)
	local e = Lighting:FindFirstChildOfClass(class)
	if not e then
		e = Instance.new(class)
		e.Name = name
		e.Parent = Lighting
	end
	return e
end

function WorldService.journeyLight()
	Lighting.ClockTime = 15.6
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 3
	Lighting.Ambient = Color3.fromRGB(110, 88, 78)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 122, 104)
	Lighting.ShadowSoftness = 0.25
	Lighting.EnvironmentDiffuseScale = 0.4
	local atmo = effect("Atmosphere", "Atmosphere")
	atmo.Density = 0.3
	atmo.Offset = 0.12
	atmo.StartDistance = WorldService.CLEAR
	atmo.Haze = 0.5
	atmo.Glare = 0.05
	atmo.Color = Color3.fromRGB(255, 222, 186)
	atmo.Decay = Color3.fromRGB(232, 150, 98)
	local cc = effect("ColorCorrectionEffect", "ColorCorrection")
	cc.Contrast = 0.18
	cc.Saturation = 0.32
	cc.Brightness = 0.02
	cc.TintColor = Color3.fromRGB(255, 242, 226)
	local bloom = effect("BloomEffect", "Bloom")
	bloom.Intensity = 0.35
	bloom.Size = 22
	bloom.Threshold = 1.3
	local rays = effect("SunRaysEffect", "SunRays")
	rays.Intensity = 0.025
	rays.Spread = 0.4
	bloom.Threshold = 1.8
	bloom.Intensity = 0.15
	bloom.Size = 18
	Lighting.ExposureCompensation = -0.15
	local dof = effect("DepthOfFieldEffect", "DepthOfField")
	dof.FarIntensity = 0.21
	dof.FocusDistance = 170
	dof.InFocusRadius = 170
	dof.NearIntensity = 0
	local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")
	if not clouds then
		clouds = Instance.new("Clouds")
		clouds.Parent = Workspace.Terrain
	end
	clouds.Cover = 0.42
	clouds.Density = 0.55
end

-- camels ignore low clutter (road lips, pots, rocks, bushes) so they never snag on it; walls still stop them
function WorldService.collisionGroups()
	local PhysicsService = game:GetService("PhysicsService")
	for _, g in { "Camels", "Players", "CamelPass" } do
		if not PhysicsService:IsCollisionGroupRegistered(g) then
			PhysicsService:RegisterCollisionGroup(g)
		end
	end
	PhysicsService:CollisionGroupSetCollidable("Camels", "CamelPass", false)
end

function WorldService.start()
	WorldService.collisionGroups()
	local mode = Workspace:GetAttribute("Mode") or (if WorldService.isReserved() then "Journey" else "Lobby")
	Workspace:SetAttribute("Mode", mode)
	local lobby = Workspace:WaitForChild("Lobby")
	if mode == "Journey" then
		lobby:Destroy()
		WorldService.journeyLight()
	else
		lockBlockout(lobby)
	end
	Workspace:SetAttribute("Step", "6-journey-world")
end

return WorldService
