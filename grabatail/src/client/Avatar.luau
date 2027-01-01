--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Grip = require(Shared.Grip)
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Fx = require(script.Parent.Fx)
local Rigs = require(Shared.Data.AnimalRigs) :: { [string]: any }
local Guard = require(script.Parent.Guard)
local Low = require(script.Parent.Low)
local Models = require(script.Parent.Models)
local Pose = require(script.Parent.Pose)
local Shade = require(script.Parent.Shade)
local Mover = require(script.Parent.Mover)
local Audio = require(script.Parent.Sound)

local Avatar = {}
local me = Players.LocalPlayer

type Tail = { Weld: Weld, Base: CFrame, Centre: CFrame, Sparks: ParticleEmitter? }
type Wear = { Folder: Folder, Tail: Tail?, Beat: number, Fast: number, Worn: string, Glove: string }
type Body = { Joints: { [string]: any }, Own: any, Root: BasePart, Pose: Pose.Pose?, At: CFrame? }

local wears: { [Model]: Wear } = {}
local bodies: { [Model]: Body } = {}
local shades: { [Model]: Shade.Spot } = {}

local ids: { [string]: string } = { Idle = "rbxassetid://507766388", Run = "rbxassetid://507767714", Jump = "rbxassetid://507765000", Fall = "rbxassetid://507767968" }

local function weld(part: BasePart, to: BasePart, offset: CFrame): Weld
	part.Anchored = false
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Massless = true
	local joint = Instance.new("Weld")
	joint.Part0, joint.Part1 = to, part
	joint.C0 = offset
	joint.Parent = part
	return joint
end

local function sparkle(part: BasePart, color: Color3, rare: number): ParticleEmitter
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = Assets.Images.Star or ""
	dust.Color = ColorSequence.new(color)
	dust.Rate = 1.2 + rare * 0.5
	dust.Lifetime = NumberRange.new(0.6, 1.1)
	dust.Speed = NumberRange.new(0.4, 1.4)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.RotSpeed = NumberRange.new(-90, 90)
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.34), NumberSequenceKeypoint.new(1, 0) })
	dust.LightEmission = 0.7
	dust.LightInfluence = 0
	dust.Enabled = false
	dust.Parent = part
	return dust
end

local LONG, WIDE, GROW = 2.6, 1.6, 1.3
local LOW, HIGH = 0.15, 0.8
local SWAY = { Slow = 2.2, Fast = 8, Small = 0.13, Big = 0.24, Ease = 5 }

local function finest(worn: string): (string?, number)
	local pick, look, most = nil :: string?, 1, 0
	for _, key in if worn == "" then {} else string.split(worn, ",") do
		local name, variant = Grip.key(key)
		if Rigs[name] and Animals.ByName[name] and Animals.Variants[variant] then
			local power = Grip.power(name, variant)
			if power > most then
				pick, look, most = name, variant, power
			end
		end
	end
	return pick, look
end

local function dress(player: Player, character: Model)
	local torso = character:FindFirstChild("LowerTorso") :: BasePart?
	if not torso then
		return
	end
	local worn = (player:GetAttribute("Worn") or "") :: string
	local glove = (player:GetAttribute("Glove") or "Bare") :: string
	local old = wears[character]
	if old then
		if old.Worn == worn and old.Glove == glove then
			return
		end
		old.Folder:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Wear"
	local wear: Wear = { Folder = folder, Beat = 0, Fast = 0, Worn = worn, Glove = glove }
	wears[character] = wear
	if glove ~= "Bare" and Models.Infos["Glove" .. glove] then
		for _, side in { "RightHand", "LeftHand" } do
			local arm = character:FindFirstChild(side) :: BasePart?
			if arm then
				local part = Models.clone("Glove" .. glove)
				local k = math.clamp(math.max(arm.Size.X, arm.Size.Z) / 0.95, 0.7, 1.15)
				part.Size *= k
				part.CFrame = arm.CFrame
				weld(part, arm, CFrame.new(0, 0.85 * k, 0) * Models.offset("Glove" .. glove, k))
				part.Parent = folder
			end
		end
	end
	local name, variant = finest(worn)
	local kind = Animals.Variants[variant]
	local source = if name then Models.children("A_" .. name) else {}
	local mesh = source["Tail" .. kind.Suffix] or source.Tail
	if name and mesh then
		local spec = Rigs[name].parts.Tail
		local size, centre = spec.size, spec.centre
		local rise = math.atan2(centre.Y, centre.Z)
		local scale = math.min(GROW, LONG / math.max(size.Y, size.Z), WIDE / size.X)
		local part = (mesh :: BasePart):Clone()
		part.Transparency = 0
		part.Size = size * scale
		part.CFrame = torso.CFrame
		local base = CFrame.new(0, 0.1, torso.Size.Z * 0.5 - 0.1) * CFrame.Angles(rise - math.clamp(rise, LOW, HIGH), 0, 0)
		local middle = CFrame.new(centre * scale)
		wear.Tail = { Weld = weld(part, torso, base * middle), Base = base, Centre = middle, Sparks = if variant > 1 then sparkle(part, Util.hex(kind.Color), variant) else nil }
		part.Parent = folder
	end
	folder.Parent = character
	if old and old.Glove ~= glove and glove ~= "Bare" and not player:GetAttribute("Running") then
		for _, side in { "RightHand", "LeftHand" } do
			local arm = character:FindFirstChild(side) :: BasePart?
			if arm then
				Fx.burst("Star", arm.CFrame.Position, 9, "ffe27a")
				Fx.burst("Glow", arm.CFrame.Position, 6, "ffffff")
			end
		end
		if player == me then
			Audio.play("New", 1.1, 0.8)
		end
	end
	if old and old.Worn ~= worn and name and wear.Tail and not player:GetAttribute("Running") then
		local at = (torso.CFrame * CFrame.new(0, 0, 1.6)).Position
		Fx.burst("Glow", at, 12, "ffffff")
		Fx.burst("Coin", at, 10, if kind.Id ~= "Normal" then kind.Color else "ffd84a")
		if player == me then
			Audio.call(name, at, 60, 0.6, 1.08)
		end
	end
end

function Avatar.body(character: Model): Body?
	local found = bodies[character]
	if found then
		return found
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not character.Parent then
		return nil
	end
	local joints = Pose.joints(character)
	local own = Pose.own(joints)
	local body: Body = { Joints = joints, Own = own, Root = root }
	if own then
		bodies[character] = body
	end
	return body
end

function Avatar.set(character: Model, root: CFrame, pose: Pose.Pose, hold: boolean?)
	local body = Avatar.body(character)
	if body then
		if body.Own then
			root *= CFrame.new(Pose.shift(pose, body.Own, hold == true))
		end
		body.Pose = pose
		body.At = root
		if not body.Root.Anchored then
			body.Root.Anchored = true
		end
		body.Root.CFrame = root
	end
end

function Avatar.clear(character: Model)
	local body = bodies[character]
	if body and body.Pose then
		body.Pose = nil
		body.At = nil
		for _, joint in body.Joints do
			joint.Transform = CFrame.new()
		end
	end
end

function Avatar.rest(character: Model, at: CFrame)
	Avatar.clear(character)
	local body = Avatar.body(character)
	if body then
		body.Root.CFrame = at
	end
end

function Avatar.free(character: Model)
	Avatar.clear(character)
	local body = Avatar.body(character)
	if body then
		body.Root.Anchored = false
	end
end

local UPPER = { "Waist", "Neck", "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist" }
local joy, glee = 0, 0
function Avatar.joy(time: number)
	joy, glee = time, 0
end

local function smile(dt: number)
	local character = me.Character
	if joy <= 0 or not character then
		return
	end
	joy -= dt
	glee += dt
	local body = Avatar.body(character)
	if body and not body.Pose then
		local pose, k = Pose.cheer(glee), math.min(glee / 0.16, joy / 0.22, 1)
		for _, name in UPPER do
			local joint = body.Joints[name]
			if joint then
				joint.Transform = joint.Transform:Lerp(pose[name], math.max(k, 0))
			end
		end
	end
end

local tracks: { [string]: AnimationTrack } = {}
local playing = ""

local function walk(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") or humanoid:WaitForChild("Animator", 5)
	if not animator then
		return
	end
	table.clear(tracks)
	playing = ""
	for name, id in ids do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(function()
			return (animator :: Animator):LoadAnimation(animation)
		end)
		if ok then
			track.Priority = Enum.AnimationPriority.Core
			track.Looped = name ~= "Jump"
			tracks[name] = track
		end
	end
end

local function play(name: string, speed: number)
	if playing ~= name then
		for key, track in tracks do
			if key ~= name and track.IsPlaying then
				track:Stop(0.12)
			end
		end
		playing = name
		if tracks[name] then
			tracks[name]:Play(0.12)
		end
	end
	if tracks[name] and name == "Run" then
		tracks[name]:AdjustSpeed(speed)
	end
end

local BULK, FACE = 6, 4
local function slim(player: Player, model: Model?)
	local veil = if player:GetAttribute("Running") then 1 else 0
	for _, item in if model then model:GetChildren() else {} do
		local handle = if item:IsA("Accessory") then item:FindFirstChild("Handle") else nil
		if handle and handle:IsA("BasePart") and math.max(handle.Size.X, handle.Size.Y, handle.Size.Z) > BULK then
			handle.LocalTransparencyModifier = veil
		end
	end
end

function Avatar.start()
	local function lose(model: Model)
		bodies[model] = nil
		wears[model] = nil
		local dark = shades[model]
		if dark then
			dark.Part:Destroy()
			shades[model] = nil
		end
	end
	local function add(player: Player)
		local function character(model: Model)
			task.wait()
			bodies[model] = nil
			model:WaitForChild("LowerTorso", 10)
			if not model.Parent then
				return
			end
			dress(player, model)
			slim(player, model)
			shades[model] = Shade.new(3.6, 3.6, Workspace)
			if player == me then
				walk(model)
			end
			model.AncestryChanged:Connect(function(_, parent)
				if parent == nil then
					lose(model)
				end
			end)
		end
		player.CharacterAdded:Connect(character)
		if player.Character then
			task.spawn(character, player.Character)
		end
		player:GetAttributeChangedSignal("Running"):Connect(function()
			slim(player, player.Character)
		end)
		for _, key in { "Worn", "Glove" } do
			player:GetAttributeChangedSignal(key):Connect(function()
				if player.Character then
					dress(player, player.Character)
				end
			end)
		end
	end
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		task.spawn(add, player)
	end
	local function posing(dt: number)
		smile(dt)
		for _, body in bodies do
			if body.Pose then
				Pose.apply(body.Joints, body.Pose)
			end
		end
	end
	local function dressing(dt: number)
		local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
		for character, wear in wears do
			local root, tail = character.PrimaryPart, wear.Tail
			local far = if root then (root.Position - eye).Magnitude else math.huge
			local lit = far > FACE and far < 70 and not Low.On
			if tail and tail.Sparks and tail.Sparks.Enabled ~= lit then
				tail.Sparks.Enabled = lit
			end
			if root and tail and far < 140 then
				local fast = math.clamp(root.AssemblyLinearVelocity.Magnitude / 20, 0, 1)
				wear.Fast += (fast - wear.Fast) * math.min(dt * SWAY.Ease, 1)
				wear.Beat = (wear.Beat + dt * (SWAY.Slow + wear.Fast * SWAY.Fast)) % (math.pi * 4)
				local wide = SWAY.Small + wear.Fast * (SWAY.Big - SWAY.Small)
				tail.Weld.C0 = tail.Base * CFrame.Angles(math.sin(wear.Beat * 1.5) * 0.05, math.sin(wear.Beat) * wide, 0) * tail.Centre
			end
		end
		for character, dark in shades do
			local root = character.PrimaryPart
			local at = if root then root.CFrame.Position else nil
			if at and (at - eye).Magnitude < 160 then
				local ground = Shade.ground(at, { character })
				Shade.put(dark, Vector3.new(at.X, ground, at.Z), 0, math.max(at.Y - ground - 3, 0))
			else
				Shade.hide(dark)
			end
		end
	end
	local function tidy()
		for _, list in { bodies :: any, wears :: any, shades :: any } do
			for model in list do
				if not model.Parent then
					lose(model)
				end
			end
		end
	end
	RunService.PreSimulation:Connect(function(dt)
		if not Guard.run("Pose", posing, dt) then
			tidy()
		end
	end)
	RunService.PreRender:Connect(function(dt)
		if not Guard.run("Avatar", dressing, dt) then
			tidy()
		end
		Guard.run("Mover", Mover.flush)
		local model = me.Character
		local body = if model then bodies[model] else nil
		local humanoid = if model then model:FindFirstChildOfClass("Humanoid") else nil
		if not humanoid or (body and body.Pose) then
			if playing ~= "" then
				for _, track in tracks do
					track:Stop(0)
				end
				playing = ""
			end
			return
		end
		local state = humanoid:GetState()
		if state == Enum.HumanoidStateType.Jumping then
			play("Jump", 1)
		elseif state == Enum.HumanoidStateType.Freefall then
			play("Fall", 1)
		elseif humanoid.MoveDirection.Magnitude > 0.1 then
			play("Run", humanoid.WalkSpeed / 15)
		else
			play("Idle", 1)
		end
	end)
end

return Avatar
