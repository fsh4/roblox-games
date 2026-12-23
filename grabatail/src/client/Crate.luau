--!strict
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Layout = require(Shared.Pens)
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Avatar = require(script.Parent.Avatar)
local Beast = require(script.Parent.Beast)
local Camera = require(script.Parent.Camera)
local Fx = require(script.Parent.Fx)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Pen = require(script.Parent.Pen)
local Pose = require(script.Parent.Pose)
local Signs = require(script.Parent.Signs)
local Audio = require(script.Parent.Sound)
local Cards = require(script.Parent.UI.Cards)
local Input = require(script.Parent.Input)
local Reveal = require(script.Parent.UI.Reveal)

local Crate = { On = false }
local me = Players.LocalPlayer
local away = CFrame.new(0, -4000, 0)
local INSIDE = 14.5
local UPRIGHT, CHEER = 3, 2.4
local DROP, SHAKES, OPEN = 0.5, { 0.72, 1.14, 1.5 }, 1.95

local folder = Instance.new("Folder")
folder.Name = "Reveal"
folder.Parent = Workspace
local box: MeshPart = nil :: any
local lid: MeshPart = nil :: any
local rays: ImageLabel = nil :: any
local glow: ImageLabel = nil :: any
local halo: BillboardGui = nil :: any

type Show = { T: number, Pet: Catch.Pet, How: string, Sold: number, Home: CFrame, Beast: Beast.Beast?, Step: number, Lid: CFrame, LidV: Vector3, Done: () -> (), Told: boolean, Color: Color3, Big: number, Side: number }
local show: Show?

local function make()
	if box then
		return
	end
	box = Models.clone("Crate")
	lid = Models.clone("Crate_Lid")
	box.CFrame, lid.CFrame = away, away
	box.Parent, lid.Parent = folder, folder
	halo = Signs.bill(Vector3.zero, 34, 34, 400, folder, 0)
	halo.Enabled = false
	local function picture(name: string, z: number): ImageLabel
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Image = Assets.Images[name] or ""
		image.ZIndex = z
		image.Parent = halo
		return image
	end
	glow = picture("Glow", 1)
	rays = picture("Rays", 2)
end

local function shot(dt: number)
	local s = show :: Show
	local beast = s.Beast
	if beast then
		local high = beast.High
		local short = (Workspace.CurrentCamera :: Camera).ViewportSize.Y < 560
		local far = math.clamp(math.max(high * 2, beast.Long * 1.7) + 1.5, 10, 30) * (if short then 1.2 else 1)
		local near = math.min(far, math.clamp(far * 0.72, INSIDE, 17.5))
		local fov = math.min(math.deg(math.atan(math.tan(math.rad(28)) * far / near)) * 2, 84)
		local eye, aim = s.Home * CFrame.new(near * 0.15, high * 0.5 + near * 0.24, -near), s.Home * CFrame.new(0, high * (if short then 0.42 else 0.52), 0)
		Camera.step({ Eye = eye.Position, Aim = aim.Position, Fov = fov, Rate = 6 }, dt, Vector3.zero)
		return
	end
	local near = math.clamp((s.T - DROP) / (OPEN - DROP), 0, 1)
	local eye, aim = s.Home * CFrame.new(3.6, 9.4 - near * 1.4, -17.5 + near * 2.5), s.Home * CFrame.new(0, 3.4, 0)
	Camera.step({ Eye = eye.Position, Aim = aim.Position, Fov = 62 - near * 8, Rate = 7 }, dt, Vector3.zero)
end

local function owner(dt: number)
	local s = show :: Show
	local character = me.Character
	if not character then
		return
	end
	local beast, k = s.Beast, s.T - OPEN
	if beast then
		s.Side = Util.approach(s.Side, 3.4 + beast.Long * 0.42, 7, dt)
	end
	local at = s.Home * CFrame.new(-s.Side, 0, if beast then -0.6 else -2.6) * CFrame.Angles(0, if beast then -0.3 else -0.8, 0)
	if beast and k > CHEER + s.Big * 0.5 then
		Avatar.rest(character, at * CFrame.new(0, UPRIGHT, 0))
		return
	end
	local pose = if beast then Pose.cheer(k) else Pose.eager(s.T * (1 + s.T * 0.35))
	local hop = if beast then math.abs(math.sin(k * 8)) * 0.9 else 0
	Avatar.set(character, at * CFrame.new(0, hop - Pose.sole(pose), 0), pose)
end

local function place(k: number, bounce: number, twist: number)
	local s = show :: Show
	local at = s.Home * CFrame.new(0, k + bounce, 0) * CFrame.Angles(0, 0, twist)
	Mover.put(box, at * Models.offset("Crate", 1))
	Mover.put(lid, at * Models.offset("Crate_Lid", 1))
	s.Lid = at * Models.offset("Crate_Lid", 1)
end

local function burst()
	local s = show :: Show
	local at = s.Home.Position
	Mover.put(box, away)
	Fx.debris(at + Vector3.new(0, 2, 0), { "d99a55", "a9683a", "e8b878" }, 16, Vector3.new(0, 8, 0))
	Fx.burst("Dust", at + Vector3.new(0, 1, 0), 18, "ffe7bd")
	Fx.burst("Star", at + Vector3.new(0, 4, 0), 20 + s.Big * 8, Cards.rank(s.Pet.Name).Top)
	Fx.shake(0.35 + s.Big * 0.08)
	if s.Big >= 3 then
		Fx.burst("Confetti", at + Vector3.new(0, 9, 0), 24 + s.Big * 6)
	end
	local beast = Beast.new(s.Pet.Name, s.Pet.Variant, folder, Pen.size(s.Pet))
	beast:face("Run")
	s.Beast = beast
	halo.Enabled = true
	glow.ImageColor3, rays.ImageColor3 = s.Color, s.Color:Lerp(Color3.new(1, 1, 1), 0.35)
	s.LidV = Vector3.new(math.random(-8, 8), 46, 14)
	Audio.play("Burst")
	Audio.play(if s.Big >= 5 then "Jackpot" elseif s.Big >= 3 then "Lucky" else "New", if s.Big < 3 then 1 + s.Big * 0.08 else 1)
	task.delay(0.16, Audio.voice, beast.Name, 1.1)
end

local function skip()
	local s = show
	if s then
		if s.T < OPEN then
			s.T = OPEN
			s.Step = 4
		elseif s.T > OPEN + 0.35 then
			s.T = math.max(s.T, OPEN + 1.5)
		end
	end
end

function Crate.play(catch: any, done: () -> ())
	make()
	local index = Pen.mine() or 1
	local pet: Catch.Pet = catch.Pet
	local rank = Cards.rank(pet.Name)
	local big = (if pet.Odds >= 100000 then 6 elseif pet.Odds >= 5000 then 5 elseif pet.Odds >= 500 then 4 elseif pet.Odds >= 80 then 3 elseif pet.Odds >= 15 then 2 else 1)
	local home = Layout.crate(index)
	show = { T = 0, Pet = pet, How = catch.How, Sold = catch.Sold, Home = home, Step = 0, Lid = away, LidV = Vector3.zero, Done = done, Told = false, Color = Util.hex(rank.Low), Big = big, Side = 8.2 }
	Crate.On = true
	Pen.Quiet = true
	Pen.stage(home.Position)
	Camera.cut()
	Camera.hold()
	Reveal.Skip = skip
	Reveal.wait(if Input.Kind == "Touch" then "Tap to open" elseif Input.Kind == "Pad" then "Press A to open" else "Press SPACE to open")
	ContextActionService:BindActionAtPriority("CrateSkip", function(_, state)
		if state == Enum.UserInputState.Begin then
			skip()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.ButtonA, Enum.KeyCode.E)
end

function Crate.step(dt: number)
	local s = show
	if not s then
		return
	end
	s.T += dt
	local t = s.T
	local at = s.Home.Position
	if t < OPEN then
		if t < DROP then
			local k = t / DROP
			place(46 * (1 - k * k), 0, 0)
		else
			if s.Step == 0 then
				s.Step = 1
				Audio.play("Land", 0.8, 1.2)
				Audio.play("Bonk", 0.7, 0.5)
				Fx.shake(0.5)
				Fx.burst("Dust", at + Vector3.new(0, 0.6, 0), 20, "ffe7bd")
			end
			local bounce, twist = math.max(0, math.sin((t - DROP) * 15)) * 1.1 * math.max(0, 1 - (t - DROP) * 5), 0
			for index, when in SHAKES do
				if t >= when then
					local k = math.clamp((t - when) / 0.3, 0, 1)
					bounce += math.sin(k * math.pi) * (0.5 + index * 0.35)
					twist += math.sin(k * math.pi * 3) * (1 - k) * (0.07 + index * 0.05)
					if s.Step == index then
						s.Step = index + 1
						Audio.play("Knock", 0.9 + index * 0.14)
						Fx.shake(0.12 + index * 0.06)
						Fx.burst("Glow", at + Vector3.new(0, 6.5, 0), 3 + index * 3, Cards.rank(s.Pet.Name).Top)
					end
				end
			end
			place(0, bounce, twist)
		end
	else
		if not s.Beast then
			burst()
		end
		local k = t - OPEN
		s.LidV -= Vector3.new(0, 95 * dt, 0)
		s.Lid = (CFrame.new(s.LidV * dt) * s.Lid) * CFrame.Angles(dt * 6, 0, dt * 4)
		Mover.put(lid, if s.Lid.Position.Y > -8 and k < 1.6 then s.Lid else away)
		local beast = s.Beast :: Beast.Beast
		beast.Jump = if k < 0.6 then math.sin(k / 0.6 * math.pi) * 6.5 else math.abs(math.sin((k - 0.6) * 6)) * 0.7 * math.max(0, 1 - (k - 0.6))
		local turn = if k < 0.6 then (1 - k / 0.6) * math.pi * 2 else 0
		beast:pose(s.Home * CFrame.Angles(0, -0.5 + turn, 0), 0, 0, 0, dt)
		local grow = math.min(1, k / 0.3)
		local wide = math.max(30, beast.High * 4.4) * grow
		halo.Size = UDim2.fromScale(wide, wide)
		rays.Rotation = t * 28
		local holder = halo.Parent :: BasePart
		local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
		local mid = at + Vector3.new(0, beast.High * 0.5, 0)
		Mover.put(holder, CFrame.new(mid + (mid - eye).Unit * 9))
		if k > 0.18 and not s.Told then
			s.Told = true
			Reveal.show(s.Pet, s.How, s.Sold)
		end
		if k > 1.7 and Crate.On then
			Crate.On = false
			ContextActionService:UnbindAction("CrateSkip")
			Reveal.done()
			s.Done()
		end
	end
	shot(dt)
	owner(dt)
end

function Crate.clear()
	local s = show
	show = nil
	Crate.On = false
	ContextActionService:UnbindAction("CrateSkip")
	Reveal.hide()
	Pen.Quiet = false
	Pen.stage(nil)
	if box then
		Mover.put(box, away)
		Mover.put(lid, away)
		halo.Enabled = false
	end
	if s then
		local id = s.Pet.Id
		if me.Character then
			Avatar.rest(me.Character, s.Home * CFrame.new(-s.Side, UPRIGHT, -0.6) * CFrame.Angles(0, -0.3, 0))
			Avatar.free(me.Character)
		end
		if s.Beast then
			local _, yaw = (s.Home * CFrame.Angles(0, -0.5, 0)):ToOrientation()
			s.Beast:free()
			if Pen.Hide == id then
				Pen.Hide = nil
				Pen.refresh()
				Pen.from(id, s.Home.Position, yaw)
			end
		end
	end
	if Pen.Hide then
		Pen.Hide = nil
		Pen.refresh()
	end
end

return Crate
