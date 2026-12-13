-- One place, two kinds of server. A reserved server (made by the lobby's caravan teleport) is a journey;
-- every public server is the lobby (Kervan Hani). Each keeps only its own map and sets Workspace.Mode.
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

local function journeySpawn(road)
	local pad
	for _, d in road:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("ArrivePoint") then
			pad = d
		end
	end
	local s = Instance.new("SpawnLocation")
	s.Name = "JourneySpawn"
	s.Anchored = true
	s.Size = Vector3.new(8, 0.2, 8)
	s.CFrame = pad and pad.CFrame * CFrame.new(0, pad.Size.Y / 2 + 0.1, 0) or CFrame.new(3000, 1.3, -32)
	s.Transparency = 1
	s.CanCollide = false
	s.CanQuery = false
	s.Duration = 0
	s.Neutral = true
	s.Parent = Workspace
	return s
end

function WorldService.start()
	local mode = Workspace:GetAttribute("Mode") or (if WorldService.isReserved() then "Journey" else "Lobby")
	Workspace:SetAttribute("Mode", mode)
	local lobby = Workspace:WaitForChild("Lobby")
	local road = Workspace:WaitForChild("RoadPreview")
	if mode == "Journey" then
		lobby:Destroy()
		lockBlockout(road)
		journeySpawn(road)
	else
		road:Destroy()
		lockBlockout(lobby)
	end
	Workspace:SetAttribute("Step", "5-lobby-flow")
end

return WorldService
