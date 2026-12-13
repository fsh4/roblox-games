-- One place, two kinds of server. A reserved server (made by the lobby's caravan teleport) is a journey;
-- every public server is the lobby (Kervan Hani). Each keeps only its own map and sets Workspace.Mode.
-- The journey world itself is laid out by JourneyService from ServerStorage.JourneyKit.
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local WorldService = {}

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
function WorldService.journeyLight()
	Lighting.ClockTime = 17.4
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(96, 74, 70)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 108, 94)
	Lighting.ShadowSoftness = 0.35
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo then
		atmo.Density = 0.34
		atmo.Offset = 0.2
		atmo.Haze = 1.6
		atmo.Glare = 0.4
		atmo.Color = Color3.fromRGB(255, 214, 170)
		atmo.Decay = Color3.fromRGB(214, 140, 96)
	end
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if cc then
		cc.Contrast = 0.1
		cc.Saturation = 0.1
	end
end

function WorldService.start()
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
