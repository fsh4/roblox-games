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
	local at = SPAWN + (if Workspace:GetAttribute("JarId") then Vector3.new(0, 0, 14) else Vector3.zero) + Vector3.new(math.random(-80, 80) / 10, 0, math.random(-20, 40) / 10)
	return CFrame.lookAt(at, at + Vector3.new(0, 0, -1))
end

local LIMBS = { "HumanoidRootPart", "LowerTorso", "UpperTorso", "Head", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" }
local AGAIN = { 5, 15, 45, 120 }

function Characters.fit(look: HumanoidDescription): HumanoidDescription
	look.HeightScale = math.clamp(look.HeightScale, 0.9, 1.05)
	look.WidthScale = math.clamp(look.WidthScale, 0.7, 1)
	look.DepthScale = math.clamp(look.DepthScale, 0.8, 1)
	look.HeadScale = math.clamp(look.HeadScale, 0.95, 1)
	look.BodyTypeScale = math.clamp(look.BodyTypeScale, 0, 1)
	look.ProportionScale = math.clamp(look.ProportionScale, 0, 1)
	return look
end

local function usable(character: Model): boolean
	local h = character:FindFirstChildOfClass("Humanoid")
	if not h or h.RigType ~= Enum.HumanoidRigType.R15 then return false end
	for _, name in LIMBS do
		local part = character:FindFirstChild(name)
		if not part or not part:IsA("BasePart") then return false end
	end
	return true
end

local function place(character: Model, at: CFrame)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local h = character:FindFirstChildOfClass("Humanoid")
	if not root or not h then return end
	local clearance = h.HipHeight + root.Size.Y * 0.5
	if not (clearance > 0 and clearance < 12) then clearance = 3.2 end
	character.PrimaryPart = root
	character:PivotTo(at + Vector3.new(0, clearance + 0.12 - 3.2, 0))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local waits: { [Player]: number } = {}
local function later(player: Player)
	local turn = (waits[player] or 0) + 1
	waits[player] = turn
	if AGAIN[turn] then
		task.delay(AGAIN[turn], function()
			local busy = player:GetAttribute("Running") or player:GetAttribute("Training") or player:GetAttribute("PetThrow") or player:GetAttribute("JarThrow") or player:GetAttribute("Tugging") or player:GetAttribute("Racing")
			if player.Parent ~= Players or looks[player.UserId] then
				return
			elseif busy then
				waits[player] = turn - 1
				later(player)
			else
				Characters.spawn(player)
			end
		end)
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
	if not found then
		later(player)
		return Characters.fit(Instance.new("HumanoidDescription"))
	end
	local look = Characters.fit(found)
	looks[player.UserId] = look
	return look
end

local function buildCharacter(player: Player)
	local look = description(player)
	if player.Parent == nil then
		return
	end
	local function build(from: HumanoidDescription): (boolean, any)
		return pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(from, Enum.HumanoidRigType.R15)
		end)
	end
	local ok, model = build(look:Clone())
	if not ok or not model or not usable(model) then
		if ok and model then model:Destroy() end
		looks[player.UserId] = nil
		later(player)
		local retry = look:Clone()
		retry.HeightScale, retry.WidthScale, retry.DepthScale, retry.HeadScale = 1, 1, 1, 1
		retry.BodyTypeScale, retry.ProportionScale = 0, 0
		ok, model = build(retry)
	end
	if not ok or not model or not usable(model) then
		if ok and model then model:Destroy() end
		ok, model = build(Characters.fit(Instance.new("HumanoidDescription")))
	end
	if player.Parent ~= Players then
		if ok and model then model:Destroy() end
		return
	end
	if not ok or not model or not usable(model) then
		if ok and model then model:Destroy() end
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
	place(character, if player.Character then Characters.home(player) else Characters.spot())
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

local spawning: { [Player]: boolean } = {}
function Characters.spawn(player: Player)
	if spawning[player] or player.Parent ~= Players then return end
	spawning[player] = true
	local ok, problem = pcall(buildCharacter, player)
	spawning[player] = nil
	if not ok then warn("[Characters] Spawn failed", problem) end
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
		place(character, Characters.home(player))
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
					place(character, Characters.spot())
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
		fresh[player], waits[player] = nil, nil
	end)
end

return Characters
