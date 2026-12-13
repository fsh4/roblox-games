local Workspace = game:GetService("Workspace")

local WorldService = {}

local function lockBlockout(root)
	for _, inst in root:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.Anchored = true
		end
	end
end

function WorldService.start()
	local lobby = Workspace:WaitForChild("Lobby")
	local road = Workspace:WaitForChild("RoadPreview")
	lockBlockout(lobby)
	lockBlockout(road)
	Workspace:SetAttribute("Step", "2-lobby-stud")
end

return WorldService
