-- One place, two kinds of server. A reserved server (made by the lobby's caravan teleport) is a journey;
-- every public server is the lobby (Kervan Hani). Each keeps only its own map and sets Workspace.Mode.
-- The journey world itself is laid out by JourneyService from ServerStorage.JourneyKit.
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

function WorldService.start()
	local mode = Workspace:GetAttribute("Mode") or (if WorldService.isReserved() then "Journey" else "Lobby")
	Workspace:SetAttribute("Mode", mode)
	local lobby = Workspace:WaitForChild("Lobby")
	if mode == "Journey" then
		lobby:Destroy()
	else
		lockBlockout(lobby)
	end
	Workspace:SetAttribute("Step", "6-journey-core")
end

return WorldService
