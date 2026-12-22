--!strict
-- Class plates for every player, made on this client. They live in PlayerGui and only point at the head: Roblox swaps
-- the Head part when an R15 avatar finishes loading, which destroys anything parented to the first one.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local ClassTag = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ui"):WaitForChild("ClassTag"))

local ClassTagController = {}

ClassTagController.EVERY = 0.2

type Plate = { gui: BillboardGui, class: any, dead: boolean }
local plates: { [Player]: Plate } = {}

local function drop(player: Player)
	local p = plates[player]
	if p then
		p.gui:Destroy()
		plates[player] = nil
	end
end

function ClassTagController.refresh(player: Player, parent: Instance, hidden: boolean)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not character or not head or not head:IsA("BasePart") or not character:IsDescendantOf(Workspace) then
		drop(player)
		return
	end
	local p = plates[player]
	if not p or p.gui.Parent ~= parent then
		drop(player)
		local gui = ClassTag.build(player, Config.isJourney())
		gui.Parent = parent
		p = { gui = gui, class = false, dead = false }
		plates[player] = p
	end
	if p.gui.Adornee ~= head then
		p.gui.Adornee = head
	end
	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum and hum.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local class, dead = player:GetAttribute("Class"), player:GetAttribute("Dead") == true or hidden
	if p.class ~= class or p.dead ~= dead then
		p.class, p.dead = class, dead
		ClassTag.paint(p.gui, class, dead)
	end
end

function ClassTagController.start()
	local parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Players.PlayerRemoving:Connect(drop)
	local since = ClassTagController.EVERY
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since < ClassTagController.EVERY then
			return
		end
		since = 0
		local cam = Workspace.CurrentCamera
		local scene = cam ~= nil and cam.CameraType == Enum.CameraType.Scriptable
		for _, player in Players:GetPlayers() do
			ClassTagController.refresh(player, parent, scene)
		end
	end)
end

return ClassTagController
