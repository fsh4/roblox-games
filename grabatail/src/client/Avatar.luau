--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Fx = require(script.Parent.Fx)
local Rigs = require(Shared.Data.AnimalRigs) :: { [string]: any }
local Guard = require(script.Parent.Guard)
local Models = require(script.Parent.Models)
local Pose = require(script.Parent.Pose)
local Shade = require(script.Parent.Shade)
local Mover = require(script.Parent.Mover)
local Audio = require(script.Parent.Sound)

local Avatar = {}
local me = Players.LocalPlayer

type Tail = { Weld: Weld, Base: CFrame, Seed: number, Centre: CFrame, Sparks: ParticleEmitter? }
type Wear = { Folder: Folder, Tails: { Tail }, Worn: string, Glove: string }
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

local ROWS = 5
local function seat(index: number, count: number): (number, number)
	local back = if count > ROWS and index > ROWS then 1 else 0
	local many = if count <= ROWS then count elseif back == 1 then count - ROWS else ROWS
	local place = if back == 1 then index - ROWS else index
	return if many == 1 then 0 else (place - (many + 1) / 2) / (many - 1) * 2, back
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
	local wear: Wear = { Folder = folder, Tails = {}, Worn = worn, Glove = glove }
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
	local list = if worn == "" then {} else string.split(worn, ",")
	for index, key in list do
		local bits = string.split(key, ":")
		local name, variant = bits[1], tonumber(bits[2]) or 1
		local rig = Rigs[name]
		local kind = Animals.Variants[variant]
		if rig and kind then
			local source = Models.children("A_" .. name)
			local mesh = source["Tail" .. kind.Suffix] or source.Tail
			if mesh then
				local spec = rig.parts.Tail
				local size = spec.size
				local scale = math.min(1, 2.7 / math.max(size.X, size.Y, size.Z))
				local part = mesh:Clone()
				part.Transparency = 0
				part.Size = size * scale
				part.CFrame = torso.CFrame
				local spread, back = seat(index, #list)
				local wide = if #list == 2 then 0.55 else 1
				local base = CFrame.new(spread * wide * 0.42 * torso.Size.X, 0.05 + (1 - math.abs(spread)) * 0.22 + back * 0.55, torso.Size.Z * 0.46) * CFrame.Angles(0, spread * wide * 0.75, 0) * CFrame.Angles(0.35 + back * 0.55 + (1 - math.abs(spread)) * 0.15, 0, 0)
				local joint = weld(part, torso, base * CFrame.new(spec.centre * scale))
				part.Parent = folder
				table.insert(wear.Tails, { Weld = joint, Base = base, Seed = index, Centre = CFrame.new(spec.centre * scale), Sparks = if variant > 1 then sparkle(part, Util.hex(kind.Color), variant) else nil })
			end
		end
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
	if old and old.Worn ~= worn and #wear.Tails > 0 and not player:GetAttribute("Running") then
		local last = string.split(list[#list], ":")
		local kind = Animals.Variants[tonumber(last[2]) or 1]
		local at = (torso.CFrame * CFrame.new(0, 0, 1.6)).Position
		Fx.burst("Glow", at, 12, "ffffff")
		Fx.burst("Coin", at, 10, if kind and kind.Id ~= "Normal" then kind.Color else "ffd84a")
		if player == me then
			Audio.call(last[1], at, 60, 0.6, 1.08)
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

local BULK = 6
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
	local function dressing()
		local t = os.clock()
		local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
		for character, wear in wears do
			local root = character.PrimaryPart
			local far = if root then (root.Position - eye).Magnitude else math.huge
			for _, tail in wear.Tails do
				if tail.Sparks and tail.Sparks.Enabled ~= (far < 70) then
					tail.Sparks.Enabled = far < 70
				end
			end
			if root and #wear.Tails > 0 and far < 140 then
				local fast = math.clamp(root.AssemblyLinearVelocity.Magnitude / 20, 0, 1)
				for _, tail in wear.Tails do
					tail.Weld.C0 = tail.Base * CFrame.Angles(math.sin(t * 5 + tail.Seed) * 0.08, math.sin(t * (4 + fast * 7) + tail.Seed * 1.3) * (0.22 + fast * 0.2), 0) * tail.Centre
				end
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
	RunService.PreRender:Connect(function()
		if not Guard.run("Avatar", dressing) then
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
