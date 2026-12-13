local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local PlayerService = require(script.Parent.PlayerService)

local PreviewPads = {}

local COOLDOWN = 2
local lastUse = {}

local function findTarget(name)
	if name == "RoadPreview" then
		for _, inst in Workspace.RoadPreview:GetDescendants() do
			if inst:IsA("BasePart") and inst:GetAttribute("ArrivePoint") then
				return inst.CFrame * CFrame.new(0, 4, 0)
			end
		end
	elseif name == "Lobby" then
		local spawn = Workspace.Lobby:FindFirstChild("LobbySpawn")
		if spawn then
			return spawn.CFrame * CFrame.new(0, 4, 0)
		end
	end
	return nil
end

local function onTouched(pad, hit)
	local character = hit.Parent
	local player = character and Players:GetPlayerFromCharacter(character)
	if not player then
		return
	end
	local now = os.clock()
	if lastUse[player] and now - lastUse[player] < COOLDOWN then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local target = findTarget(pad:GetAttribute("TeleportTo"))
	if root and target then
		lastUse[player] = now
		PlayerService.markTeleport(player, 2)
		character:PivotTo(target)
	end
end

function PreviewPads.start()
	local count = 0
	for _, container in { Workspace:WaitForChild("Lobby"), Workspace:WaitForChild("RoadPreview") } do
		for _, inst in container:GetDescendants() do
			if inst:IsA("BasePart") and inst:GetAttribute("TeleportTo") then
				inst.CanTouch = true
				inst.Touched:Connect(function(hit)
					onTouched(inst, hit)
				end)
				count += 1
			end
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		lastUse[player] = nil
	end)
	Workspace:SetAttribute("PreviewPadCount", count)
end

return PreviewPads
