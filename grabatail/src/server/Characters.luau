--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Pens = require(Shared.Pens)

local Characters = {}

local looks: { [number]: HumanoidDescription } = {}
local SPAWN = Vector3.new(0, 3.2, 63)

function Characters.spot(): CFrame
	local at = SPAWN + Vector3.new(math.random(-80, 80) / 10, 0, math.random(-20, 40) / 10)
	return CFrame.lookAt(at, at + Vector3.new(0, 0, -1))
end

local function fit(look: HumanoidDescription): HumanoidDescription
	look.HeightScale, look.WidthScale, look.DepthScale, look.HeadScale = 1, 1, 1, 1
	look.BodyTypeScale, look.ProportionScale = 0, 0
	look.Torso, look.LeftArm, look.RightArm, look.LeftLeg, look.RightLeg = 0, 0, 0, 0, 0
	return look
end

local function description(player: Player): HumanoidDescription
	local cached = looks[player.UserId]
	if cached then
		return cached
	end
	local found: HumanoidDescription?
	for _ = 1, 3 do
		local ok, result = pcall(function()
			return Players:GetHumanoidDescriptionFromUserIdAsync(math.max(player.UserId, 1))
		end)
		if ok and result then
			found = result
			break
		end
		task.wait(0.5)
	end
	local look = fit(found or Instance.new("HumanoidDescription"))
	looks[player.UserId] = look
	return look
end

function Characters.spawn(player: Player)
	local look = description(player)
	if player.Parent == nil then
		return
	end
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(look, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		ok, model = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(fit(Instance.new("HumanoidDescription")), Enum.HumanoidRigType.R15)
		end)
	end
	if not ok or not model then
		player:LoadCharacterAsync()
		return
	end
	local character = model :: Model
	character.Name = player.Name
	local old = character:FindFirstChild("Animate")
	if old then
		old:Destroy()
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.WalkSpeed = Config.Walk
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = 8
	humanoid.DisplayName = player.DisplayName
	humanoid.BreakJointsOnDeath = false
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") then
			item.CollisionGroup = "People"
			item.CanTouch = false
		end
	end
	character:PivotTo(Characters.spot())
	local before = player.Character
	player.Character = character
	character.Parent = Workspace
	if before and before ~= character then
		before:Destroy()
	end
end

function Characters.home(player: Player): CFrame
	local index = player:GetAttribute("Pen")
	return if type(index) == "number" then Pens.stand(index) else Characters.spot()
end

function Characters.hold(player: Player, on: boolean)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then
		return
	end
	if on then
		root.Anchored = true
	else
		character:PivotTo(Characters.home(player))
		root.Anchored = false
	end
end

function Characters.start()
	local physics = game:GetService("PhysicsService")
	physics:RegisterCollisionGroup("People")
	physics:CollisionGroupSetCollidable("People", "People", false)
	local function add(player: Player)
		task.spawn(function()
			Characters.spawn(player)
			while player.Parent do
				task.wait(1)
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if not character or character.Parent == nil or not root then
					Characters.spawn(player)
				elseif not root.Anchored and root.Position.Y < -40 then
					character:PivotTo(Characters.spot())
				end
			end
		end)
	end
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		add(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		looks[player.UserId] = nil
	end)
end

return Characters
