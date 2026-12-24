--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Pens = require(Shared.Pens)

local Characters = {}

local looks: { [number]: HumanoidDescription } = {}
local SPAWN = Vector3.new(0, 3.2, 73)

function Characters.spot(): CFrame
	local at = SPAWN + Vector3.new(math.random(-80, 80) / 10, 0, math.random(-20, 40) / 10)
	return CFrame.lookAt(at, at + Vector3.new(0, 0, -1))
end

local LIMBS = { "HumanoidRootPart", "LowerTorso", "UpperTorso", "Head", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" }
local TALL = NumberRange.new(4, 6.8)
local WIDE, DEEP, WORN = 5, 2.6, 6

function Characters.fit(look: HumanoidDescription): HumanoidDescription
	look.HeightScale = math.clamp(look.HeightScale, 0.9, 1.05)
	look.WidthScale = math.clamp(look.WidthScale, 0.7, 1)
	look.DepthScale = math.clamp(look.DepthScale, 0.8, 1)
	look.HeadScale = math.clamp(look.HeadScale, 0.95, 1)
	look.BodyTypeScale = math.clamp(look.BodyTypeScale, 0, 1)
	look.ProportionScale = math.clamp(look.ProportionScale, 0, 1)
	return look
end

function Characters.plain(look: HumanoidDescription): HumanoidDescription
	look.Head, look.Torso, look.LeftArm, look.RightArm, look.LeftLeg, look.RightLeg = 0, 0, 0, 0, 0, 0
	return look
end

function Characters.wild(character: Model): (boolean, Vector3)
	local low, high = Vector3.new(1e3, 1e3, 1e3), Vector3.new(-1e3, -1e3, -1e3)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return true, Vector3.zero
	end
	for _, name in LIMBS do
		local limb = character:FindFirstChild(name) :: BasePart?
		if not limb then
			return true, Vector3.zero
		end
		if limb ~= root then
			local at, half = root.CFrame:PointToObjectSpace(limb.CFrame.Position), limb.Size / 2
			low, high = low:Min(at - half) :: Vector3, high:Max(at + half) :: Vector3
		end
	end
	local size = (high :: Vector3) - (low :: Vector3)
	return size.Y < TALL.Min or size.Y > TALL.Max or size.X > WIDE or size.Z > DEEP, size
end

function Characters.trim(character: Model)
	for _, item in character:GetChildren() do
		local handle = if item:IsA("Accessory") then item:FindFirstChild("Handle") :: BasePart? else nil
		if handle and math.max(handle.Size.X, handle.Size.Y, handle.Size.Z) > WORN then
			item:Destroy()
		end
	end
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
	local look = Characters.fit(found or Instance.new("HumanoidDescription"))
	looks[player.UserId] = look
	return look
end

function Characters.spawn(player: Player)
	local look = description(player)
	if player.Parent == nil then
		return
	end
	local function build(from: HumanoidDescription): (boolean, any)
		return pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(from, Enum.HumanoidRigType.R15)
		end)
	end
	local ok, model = build(look)
	if ok and model and Characters.wild(model) then
		model:Destroy()
		ok, model = build(Characters.plain(look))
	end
	if not ok or not model then
		ok, model = build(Characters.fit(Instance.new("HumanoidDescription")))
	end
	if not ok or not model then
		player:LoadCharacterAsync()
		return
	end
	local character = model :: Model
	character.Name = player.Name
	Characters.trim(character)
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
	character:PivotTo(if player.Character then Characters.home(player) else Characters.spot())
	humanoid.HealthChanged:Connect(function(health)
		if health <= 0 then
			Characters.reset(player, character)
		end
	end)
	if player:GetAttribute("Running") then
		(character:WaitForChild("HumanoidRootPart") :: BasePart).Anchored = true
	end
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

local fresh: { [Player]: number } = {}
function Characters.reset(player: Player, from: Model?)
	local character = player.Character
	if not character or (from and from ~= character) then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Health = humanoid.MaxHealth
	end
	local now = os.clock()
	if player:GetAttribute("Running") or now - (fresh[player] or -9) < 2 then
		return
	end
	fresh[player] = now
	task.spawn(Characters.spawn, player)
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
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if not character or character.Parent == nil or not root then
					Characters.spawn(player)
				elseif humanoid and humanoid.Health <= 0 then
					Characters.reset(player, character)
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
		fresh[player] = nil
	end)
end

return Characters
