--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Rigs = require(Shared.Data.AnimalRigs) :: { [string]: any }
local Util = require(Shared.Util)
local Aura = require(script.Parent.Aura)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Shade = require(script.Parent.Shade)

export type Mood = "Sleep" | "Wake" | "Run" | "Mad" | "Idle"
type Joint = { Part: MeshPart, Pivot: Vector3, Centre: CFrame, Side: number, Skin: string }

local Beast = {}
Beast.__index = Beast

local store: { [string]: { [string]: MeshPart } } = {}
local resting: { any } = {}
local REST = 36
local BIG = 1.14
local ROAR = 1.25
local FACE = { "Head", "Jaw", "EyesOpen", "EyesShut", "EyesMad", "EarR", "EarL" }
local INK = Color3.new(0.02, 0.02, 0.05)
local away = CFrame.new(0, -4000, 0)
local SHOWN: { [string]: string } = { Sleep = "EyesShut", Mad = "EyesMad" }
local STROLL: { [string]: string } = { Gallop = "Trot", Lope = "Trot", Slide = "Waddle" }
local STRIDE: { [string]: number } = { Gallop = 2.1, Lope = 1.9, Bounce = 2.4, Biped = 1.7, Swim = 3, Slither = 2.6, Rock = 2.6, Skate = 5, Flop = 2.2, Roll = 2.4 }
local FLOAT: { [string]: boolean } = { Swim = true, Slither = true, Roll = true, Skate = true, Rock = true }
local STIFF: { [string]: boolean } = { Roll = true, Skate = true, Rock = true }

local function library(name: string): { [string]: MeshPart }
	local found = store[name]
	if not found then
		found = Models.children("A_" .. name)
		store[name] = found
	end
	return found
end

local function wake(key: string): any
	for index = #resting, 1, -1 do
		if resting[index].Key == key then
			return table.remove(resting, index)
		end
	end
	return nil
end

function Beast.new(name: string, variant: number, parent: Instance, scale: number?)
	local size = scale or 1
	local key = name .. variant .. ":" .. size
	local old = wake(key)
	if old then
		old.Resting = false
		old.Folder.Parent = parent
		old.Pitch, old.Jump, old.Fold, old.Lean, old.LeanV = 0, 0, 0, 0, 0
		old.Stroll, old.Nod, old.Look, old.Roll, old.Cry = false, 0, 0, 0, 0
		old:hold(false)
		old:dark(false)
		old:fade(0, 1)
		old:face("Run")
		return old
	end
	local source = library(name)
	local rig = Rigs[name]
	local suffix = Animals.Variants[variant].Suffix
	local folder = Instance.new("Model")
	folder.Name = name
	local joints: { [string]: Joint } = {}
	local function add(slot: string, from: string, side: number)
		local spec = rig.parts[from]
		local mesh = source[from .. suffix] or source[from]
		if not spec or not mesh then
			return
		end
		local part = mesh:Clone()
		part.Name = slot
		part.Size = spec.size * size
		part.CFrame = away
		part.Parent = folder
		joints[slot] = {
			Part = part,
			Pivot = Vector3.new(spec.pivot.X * side, spec.pivot.Y, spec.pivot.Z) * size,
			Centre = CFrame.new(Vector3.new(spec.centre.X * side, spec.centre.Y, spec.centre.Z) * size),
			Side = side,
			Skin = part.TextureID,
		}
	end
	for _, slot in { "Body", "Head", "Jaw", "EyesOpen", "EyesShut", "EyesMad", "WingR", "WingL", "EarR", "EarL", "Hind", "Hind2", "Spin", "SpinF", "Tail", "Iris" } do
		add(slot, slot, 1)
	end
	add("LegFR", "LegF", 1)
	add("LegFL", "LegF", -1)
	add("LegBR", "LegB", 1)
	add("LegBL", "LegB", -1)
	add("ShinFR", "ShinF", 1)
	add("ShinFL", "ShinF", -1)
	add("ShinBR", "ShinB", 1)
	add("ShinBL", "ShinB", -1)
	local mark = rig.marks.TailPivot * size
	if joints.Tail then
		joints.Tail.Pivot = mark
	end
	local info = Animals.ByName[name]
	local skull = joints.Head
	local grow = if skull and not info.Necks and not STIFF[info.Gait] then BIG else 1
	if grow > 1 then
		local root = skull.Pivot
		for _, slot in FACE do
			local joint = joints[slot]
			if joint then
				joint.Part.Size *= grow
				joint.Pivot = root + (joint.Pivot - root) * grow
				joint.Centre = CFrame.new(joint.Centre.Position * grow)
			end
		end
	end
	local body = rig.parts.Body
	local high = 0
	for slot, spec in rig.parts do
		if slot == "Body" or slot == "Head" then
			high = math.max(high, spec.pivot.Y + (spec.centre.Y + spec.size.Y / 2) * (if slot == "Head" then grow else 1))
		end
	end
	local low = math.max(body.pivot.Y + body.centre.Y - body.size.Y / 2, 0)
	local hip = (if rig.parts.LegB then rig.parts.LegB.pivot.Y else math.max(body.pivot.Y, 1.2)) * size
	local drop = if STIFF[info.Gait] or info.Pole then 0 elseif FLOAT[info.Gait] or not rig.parts.LegB then low * size else hip * 0.62
	local wide = body.size.X * size
	folder.Parent = parent
	local self = setmetatable({
		Name = name,
		Variant = variant,
		Info = info,
		Folder = folder,
		Joints = joints,
		Mark = mark,
		Hip = hip,
		Drop = drop,
		Dist = 0,
		Ear = 0,
		EarV = 0,
		Base = body.pivot * size,
		Long = body.size.Z * size,
		Wide = wide,
		Tall = (body.pivot.Y + body.centre.Y + body.size.Y / 2) * size,
		High = high * size,
		Scale = size,
		Phase = math.random() * 6,
		Clock = math.random() * 9,
		Mood = "" :: string,
		Held = false,
		Ghost = 0,
		Dark = false,
		Lean = 0,
		LeanV = 0,
		Pitch = 0,
		Fold = 0,
		Jump = 0,
		Stroll = false,
		Nod = 0,
		Cry = 0,
		Look = 0,
		Roll = 0,
		Tail = CFrame.new(),
		Head = CFrame.new(),
		Core = CFrame.new(),
		Spot = CFrame.new(),
		Hidden = false,
		Step = 0,
		Steps = 0,
		Knees = rig.parts.ShinB ~= nil,
		Bend = { 0, 0, 0, 0 },
		Last = { 0, 0, 0, 0 },
		Blink = 1 + math.random() * 4,
		Shut = false,
		Land = 0,
		LandV = 0,
		Air = 0,
		Key = key,
		Glow = nil :: Aura.Aura?,
		Shade = Shade.new(wide * 1.5 + 0.6, body.size.Z * size * 1.3 + 0.6, folder),
	}, Beast)
	self:face("Run")
	return self
end

export type Beast = typeof(Beast.new("Pig", 1, workspace))

function Beast.face(self: Beast, mood: Mood)
	if self.Mood == mood then
		return
	end
	self.Mood = mood
	self.Shut = false
	local shown = SHOWN[mood] or "EyesOpen"
	for _, key in { "EyesOpen", "EyesShut", "EyesMad" } do
		local joint = self.Joints[key]
		if joint then
			joint.Part.Transparency = if key == shown then self.Ghost else 1
		end
	end
end

function Beast.hold(self: Beast, on: boolean)
	if self.Held ~= on then
		self.Held = on
		local tail = self.Joints.Tail
		if tail then
			tail.Part.Transparency = if on then 1 else 0
		end
	end
end

function Beast.roar(self: Beast)
	self.Cry = 1
end

function Beast.dark(self: Beast, on: boolean)
	if self.Dark ~= on then
		self.Dark = on
		for _, joint in self.Joints do
			joint.Part.TextureID = if on then "" else joint.Skin
			joint.Part.Color = INK
		end
	end
end

function Beast.gap(self: Beast, eye: Vector3): number
	local at = self.Core:PointToObjectSpace(eye)
	local top = self.High - self.Base.Y
	local x = math.max(math.abs(at.X) - self.Wide / 2, 0)
	local y = math.max(at.Y - top, -self.Base.Y - at.Y, 0)
	local z = math.max(at.Z - self.Long / 2, -self.Long / 2 - self.High * 0.35 - at.Z, 0)
	return math.sqrt(x * x + y * y + z * z)
end

function Beast.fade(self: Beast, goal: number, dt: number)
	local value = Util.toward(self.Ghost, goal, dt * (if goal == 1 then 14 else 5))
	if value == self.Ghost then
		return
	end
	self.Ghost = value
	for key, joint in self.Joints do
		if key ~= "Tail" and string.sub(key, 1, 4) ~= "Eyes" then
			joint.Part.Transparency = value
		end
	end
	local eyes = self.Joints[SHOWN[self.Mood] or "EyesOpen"]
	if eyes then
		eyes.Part.Transparency = value
	end
end

local sin, cos, abs, max = math.sin, math.cos, math.abs, math.max

local function blink(self: any, dt: number)
	self.Blink -= dt
	if self.Blink > 0 then
		return
	end
	local shut = not self.Shut and (self.Mood == "Idle" or self.Mood == "Run") and self.Ghost == 0
	self.Shut = shut
	self.Blink = if shut then 0.11 elseif math.random() < 0.2 then 0.14 else 2 + math.random() * 3.6
	if shut then
		self.EarV += if math.random() < 0.5 then 5 else 0
	end
	local open, closed = self.Joints.EyesOpen, self.Joints.EyesShut
	if open and closed and SHOWN[self.Mood] == nil then
		open.Part.Transparency = if shut then 1 else self.Ghost
		closed.Part.Transparency = if shut then 0 else 1
	end
end

function Beast.pose(self: Beast, at: CFrame, speed: number, turn: number, air: number, dt: number)
	local info = self.Info
	local stroll = self.Stroll
	self.Spot = at
	local gait = if stroll then STROLL[info.Gait] or info.Gait else info.Gait
	local mood = self.Mood
	self.Clock += dt
	local t = self.Clock
	local stride = max(self.Hip, 1.4) * (STRIDE[gait] or 1.6)
	local rate = math.min(speed / stride, 17)
	if gait == "Fly" then
		rate = 9
	elseif gait == "Slide" then
		rate = math.min(speed * 0.2, 13)
	end
	local go = math.clamp(speed / 18, 0, 1)
	local swing = 0.85
	if stroll and gait ~= "Fly" and not FLOAT[gait] then
		local leg = max(self.Hip, 0.9)
		go = math.clamp(speed / leg, 0, 1)
		swing = 0.5 + 0.22 * math.clamp(speed / leg / 4 - 0.4, 0, 1)
		rate = math.min(speed / (if gait == "Bounce" then leg * 0.42 else 0.64 * leg * sin(swing)), 13)
	end
	self.Phase += rate * dt
	local p = self.Phase
	self.Lean, self.LeanV = Util.spring(self.Lean, self.LeanV, math.clamp(turn / 26, -1, 1), 90, 13, dt)
	local lean = self.Lean
	local s = self.Scale
	local bob, pitch, yaw, roll = 0, 0, -lean * 0.32, -lean * 0.2
	local fr, fl, br, bl = 0, 0, 0, 0
	local headX, headY, headZ = 0, -lean * 0.25, 0
	local wing, jaw = 0, 0
	local arm, bend, bend2, wag = 0, 0, 0, 0
	local dip = 0
	local rear = 0
	if gait == "Trot" or gait == "Crawl" then
		local a = (if stroll then swing elseif gait == "Crawl" then 0.6 else 0.85) * go
		fr, bl, fl, br = sin(p) * a, sin(p) * a, -sin(p) * a, -sin(p) * a
		bob = abs(cos(p)) * (if stroll then 0.2 else 0.12) * self.Hip * go
		pitch = sin(p * 2) * 0.05 * go
		roll += sin(p) * (if stroll then 0.09 else 0.05) * go
		headX = -sin(p * 2 + 0.6) * 0.1 * go
		if gait == "Crawl" then
			yaw += sin(p) * 0.14 * go
			headY -= sin(p) * 0.2 * go
		end
	elseif gait == "Gallop" or gait == "Lope" then
		local a = (if gait == "Lope" then 0.72 else 1.02) * go
		fr, fl = sin(p) * a, sin(p + 0.55) * a
		br, bl = sin(p + 2.5) * a, sin(p + 3.05) * a
		pitch = sin(p + 1.2) * (if gait == "Lope" then 0.09 else 0.15) * go
		bob = max(0, sin(p + 1.9)) * (if gait == "Lope" then 0.16 else 0.3) * self.Hip * go
		headX = -sin(p + 1.4) * 0.17 * go
		if self.Joints.WingR and not info.Necks then
			wing = (0.2 + sin(p) * 0.55) * go - 0.25 * (1 - go)
		end
	elseif gait == "Bounce" then
		local h = abs(sin(p * 0.5))
		local a = go * (if self.Joints.WingR then 0.3 else 0.75)
		fr, fl = cos(p) * a, cos(p + 0.2) * a
		br, bl = -cos(p) * a, -cos(p + 0.2) * a
		bob = h * 0.62 * max(self.Hip, 2) * go
		pitch = cos(p) * 0.1 * go
		headX = -cos(p) * 0.12 * go
		if info.Pole then
			pitch = -0.12 * go + cos(p) * 0.16 * go
			roll += sin(p * 0.5) * 0.12 * go
			wing = sin(p + 0.6) * 0.3 * go + sin(t * 1.6) * 0.06
			headZ = sin(p * 0.5 + 0.8) * 0.16 * go
		end
	elseif gait == "Biped" then
		local a = (if stroll then swing else 0.98) * go
		br, bl = sin(p) * a, -sin(p) * a
		bob = abs(cos(p)) * 0.16 * self.Hip * go
		roll += sin(p) * 0.07 * go
		pitch = 0.1 * go
		headX = sin(p * 2) * 0.12 * go - 0.08 * go
		wing = (0.3 + sin(p * 2) * 0.35) * (if stroll then 0.25 else 1) * go
		jaw = (0.12 + abs(sin(p * 0.5)) * 0.2) * (if stroll then 0 else go)
	elseif gait == "Slide" then
		pitch = -1.28 * go
		bob = -(self.Base.Y - 1.3 * s) * go + abs(sin(p)) * 0.12
		roll += sin(p * 0.5) * 0.08 * go
		br, bl = -1 * go + sin(p) * 0.2, -1 * go - sin(p) * 0.2
		headX = 1.1 * go
		wing = 0.5 * go + sin(p) * 0.6 * go
	elseif gait == "Waddle" then
		br, bl = sin(p) * swing * go, -sin(p) * swing * go
		roll += sin(p) * 0.16 * go
		yaw += sin(p) * 0.12 * go
		bob = abs(cos(p)) * 0.1 * self.Hip * go
		wing = 0.3 * go
	elseif gait == "Swim" then
		local free = 0.35 + 0.65 * go
		local beat = p * 0.9 + t * 1.6
		bob = sin(t * 2.1) * 0.22 * s
		if info.Kick then
			pitch = sin(beat) * 0.09 * free
			dip = sin(beat - 1) * 0.36 * free
			headX = -sin(beat) * 0.06 * free
		else
			yaw += sin(beat) * 0.1 * free
			bend = -sin(beat - 1.1) * 0.34 * free
			headY -= sin(beat) * 0.09 * free
		end
		wing = sin(beat * 0.8) * 0.36 * free
		arm = sin(beat * 0.8 + 0.7) * 0.22 * free
		br, bl = sin(beat) * 0.4 * free, -sin(beat) * 0.4 * free
		wag = sin(beat - 2) * 0.3 * free
	elseif gait == "Slither" then
		local beat = p + t * 0.8
		local free = 0.25 + 0.75 * go
		yaw += sin(beat) * 0.2 * free
		bend = -sin(beat - 0.9) * 0.46 * free
		bend2 = -sin(beat - 1.9) * 0.52 * free
		wag = -sin(beat - 2.8) * 0.5 * free
		headY -= sin(beat - 0.3) * 0.2 * free
		headX = sin(t * 1.7) * 0.05
		jaw = max(0, sin(t * 0.9)) * 0.16
	elseif gait == "Roll" then
		bob = abs(sin(p * 2)) * 0.07 * s * go
		pitch = sin(p * 2) * 0.02 * go
		roll += sin(p) * 0.03 * go
		headX = sin(p * 2 + 0.7) * 0.05 * go
		headZ = sin(p) * 0.06 * go
	elseif gait == "Skate" then
		local push = sin(p)
		local shove = max(0, push)
		pitch = -0.04 * go
		roll += sin(p * 0.5) * 0.09 * go
		yaw += sin(p * 0.5) * 0.12 * go
		bl = -shove * 1.1 * go + max(0, -push) * 0.5 * go
		fr, fl = 0.12 * go, -0.08 * go
		headX = -0.08 * go + push * 0.05 * go
	elseif gait == "Rock" then
		pitch = sin(p) * 0.3 * go
		bob = max(0, -sin(p + 0.5)) * 0.5 * s * go
		headX = -sin(p + 0.7) * 0.16 * go
	elseif gait == "Flop" then
		pitch = sin(p) * 0.13 * go
		bob = max(0, sin(p + 0.9)) * 0.55 * s * go
		headX = -sin(p + 0.5) * 0.2 * go
		dip = -sin(p - 0.7) * 0.36 * go
		arm = sin(p + 1.2) * 0.7 * go
		wing = 0.12 * go
	elseif gait == "Fly" then
		fr, fl, br, bl = -0.7, -0.7, -0.9, -0.9
		bob = -sin(p) * 0.45 * s
		pitch = 0.04 + sin(p) * 0.03
		wing = sin(p) * 0.75
		jaw = 0.12 + abs(sin(t * 1.4)) * 0.15
		headX = -sin(p) * 0.06
	end
	if info.Arms and gait ~= "Swim" and gait ~= "Flop" then
		arm = (if br ~= 0 then bl else sin(p) * go) * 0.9 + sin(t * 1.8) * 0.04
		wing = -0.03
	end
	if go < 1 and mood ~= "Sleep" then
		local rest = 1 - go
		bob += sin(t * 2.2) * 0.05 * s * rest
		headY += sin(t * 0.7) * 0.3 * rest
		headX += sin(t * 1.1) * 0.06 * rest
	end
	headY += self.Look
	blink(self, dt)
	if self.Knees and gait ~= "Biped" and mood ~= "Sleep" then
		jaw += (0.05 + max(0, sin(p + 0.8)) * 0.17) * go
		headY += sin(p * 0.5) * 0.06 * go
	end
	if self.Nod > 0.01 then
		headX -= (0.62 + sin(t * 6) * 0.07) * self.Nod
		pitch -= 0.05 * self.Nod
	end
	if self.Cry > 0 then
		self.Cry = max(0, self.Cry - dt / ROAR)
		local k = 1 - self.Cry
		local a = sin(math.clamp(k / 0.22, 0, 1) * math.pi / 2) * (1 - sin(math.clamp((k - 0.72) / 0.28, 0, 1) * math.pi / 2) ^ 2)
		local shake = sin(t * 46) * a
		headX += 0.62 * a + shake * 0.035
		headZ += shake * 0.05
		jaw = max(jaw, 0.85 * a)
		pitch += 0.2 * a
		arm += 0.5 * a
		bob += 0.12 * s * a
	end
	self.Fold = Util.approach(self.Fold, if mood == "Sleep" then 1 else 0, if mood == "Sleep" then 6 else 16, dt)
	if self.Fold > 0.01 then
		local f = self.Fold
		bob -= self.Drop * f - (0.06 + sin(t * 1.7) * 0.09) * s * f
		if self.Drop > 0 and gait ~= "Swim" then
			local front, back = if self.Knees then -0.75 else -1.35, if self.Knees then 1.15 else 1.35
			fr, fl = fr + front * f, fl + front * f
			br, bl = br + back * f, bl + back * f
		end
		wing *= 1 - f
		headX -= (0.3 + sin(t * 1.7) * 0.04) * f
		headZ += 0.12 * f
	end
	if mood == "Mad" then
		pitch += sin(t * 15) * 0.2
		bob += abs(sin(t * 15)) * 0.4 * s
		headX += sin(t * 31) * 0.09 + 0.1
		headZ += sin(t * 27) * 0.1
		jaw += 0.3
	elseif mood == "Wake" then
		headX += 0.32
		rear = 0.12
	end
	if air > 0.4 then
		local a = math.clamp(air / 4, 0, 1)
		fr, fl = fr * (1 - a) + 1.1 * a, fl * (1 - a) + 0.9 * a
		br, bl = br * (1 - a) - 1.1 * a, bl * (1 - a) - 0.9 * a
	end
	if self.Air > 1 and air < 0.3 then
		self.LandV -= math.min(self.Air, 6) * 1.5
	end
	self.Air = air
	self.Land, self.LandV = Util.spring(self.Land, self.LandV, 0, 210, 13, dt)
	bob += self.Land * 0.34 * self.Hip
	pitch += rear + self.Pitch
	roll += self.Roll
	bob += self.Jump
	local base = self.Base
	local _, heading = at:ToOrientation()
	Shade.put(self.Shade, (at * CFrame.new(0, -air, base.Z)).Position, heading + yaw, air + max(self.Jump, 0), self.Ghost)
	local core = at * CFrame.new(0, base.Y + bob, base.Z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll)
	self.Core = core
	local joints = self.Joints
	local function set(joint: Joint?, turnBy: CFrame, from: CFrame?, root: Vector3?): CFrame
		if not joint then
			return core
		end
		local cf = (from or core) * CFrame.new(joint.Pivot - (root or base)) * turnBy
		Mover.put(joint.Part, cf * joint.Centre)
		return cf
	end
	Mover.put(joints.Body.Part, core * joints.Body.Centre)
	local head = set(joints.Head, CFrame.Angles(headX, headY, headZ))
	self.Head = head
	for _, key in { "EyesOpen", "EyesShut", "EyesMad" } do
		local eyes = joints[key]
		if eyes then
			Mover.put(eyes.Part, head * CFrame.new(eyes.Pivot - joints.Head.Pivot) * eyes.Centre)
		end
	end
	if joints.Iris then
		Mover.put(joints.Iris.Part, head * CFrame.new(joints.Iris.Pivot - joints.Head.Pivot) * CFrame.Angles(0, 0, t * 0.35) * joints.Iris.Centre)
	end
	if joints.Jaw then
		Mover.put(joints.Jaw.Part, head * CFrame.new(joints.Jaw.Pivot - joints.Head.Pivot) * CFrame.Angles(-jaw, 0, 0) * joints.Jaw.Centre)
	end
	local one, two = 0, 0
	if stroll and gait ~= "Fly" and gait ~= "Bounce" and not FLOAT[gait] and gait ~= "Flop" then
		local high = self.Hip * 0.16 * go * (1 - self.Fold)
		one, two = max(0, cos(p)) * high, max(0, -cos(p)) * high
	end
	local upFR = set(joints.LegFR, CFrame.new(0, one, 0) * CFrame.Angles(fr, 0, 0))
	local upFL = set(joints.LegFL, CFrame.new(0, two, 0) * CFrame.Angles(fl, 0, 0))
	local upBR = set(joints.LegBR, CFrame.new(0, if joints.LegFR then two else one, 0) * CFrame.Angles(br, 0, 0))
	local upBL = set(joints.LegBL, CFrame.new(0, if joints.LegFR then one else two, 0) * CFrame.Angles(bl, 0, 0))
	if self.Knees then
		local fold = self.Fold
		local lift = math.clamp(air / 4, 0, 1)
		local press = max(0, -self.Land) * 0.5
		local tick = max(rate * dt, 1e-3)
		local reach = if stroll then 2.1 else 1.35
		local function shin(index: number, joint: Joint?, upper: Joint?, from: CFrame, angle: number, rest: number, tuck: number)
			if not joint or not upper then
				return
			end
			local moved = (angle - self.Last[index]) / tick
			self.Last[index] = angle
			local goal = if rate > 0.3 then -math.clamp(moved * reach, 0, 1.45) * (1 - fold) * (1 - lift) else 0
			goal += rest * fold - tuck * lift - press
			self.Bend[index] = Util.approach(self.Bend[index], goal, 26, dt)
			set(joint, CFrame.Angles(self.Bend[index], 0, 0), from, upper.Pivot)
		end
		shin(1, joints.ShinFR, joints.LegFR, upFR, fr, 2.1, 1)
		shin(2, joints.ShinFL, joints.LegFL, upFL, fl, 2.1, 0.7)
		shin(3, joints.ShinBR, joints.LegBR, upBR, br, -2.3, 0.5)
		shin(4, joints.ShinBL, joints.LegBL, upBL, bl, -2.3, 0.3)
	end
	if joints.WingR then
		if info.Necks then
			local free = 1 - self.Fold
			set(joints.WingR, CFrame.Angles(sin(t * 1.9) * 0.1 * free - headX * 0.5, sin(t * 1.1) * 0.22 * free, sin(p + 1) * 0.05 * go))
			set(joints.WingL, CFrame.Angles(sin(t * 1.6 + 2) * 0.12 * free - headX * 0.5, sin(t * 0.9 + 1) * 0.24 * free, -sin(p) * 0.05 * go))
		elseif gait == "Swim" and info.Arms then
			set(joints.WingR, CFrame.Angles(arm, sin(t * 1.3) * 0.16, wing))
			set(joints.WingL, CFrame.Angles(-arm, -sin(t * 1.3 + 1) * 0.16, -wing))
		elseif gait == "Flop" then
			set(joints.WingR, CFrame.Angles(arm, 0, wing))
			set(joints.WingL, CFrame.Angles(arm, 0, -wing))
		else
			set(joints.WingR, CFrame.Angles(arm, 0, wing))
			set(joints.WingL, CFrame.Angles(-arm, 0, -wing))
		end
	end
	if joints.EarR and joints.Head then
		self.Ear, self.EarV = Util.spring(self.Ear, self.EarV, (sin(p * (if gait == "Trot" then 2 else 1) + 0.4) * 0.32 + 0.18) * go, 130, 9, dt)
		local flap = self.Ear
		set(joints.EarR, CFrame.Angles(-flap * 0.5, 0, max(0, flap)), head, joints.Head.Pivot)
		set(joints.EarL, CFrame.Angles(-flap * 0.5, 0, -max(0, flap)), head, joints.Head.Pivot)
	end
	self.Dist += speed * dt
	for _, key in { "Spin", "SpinF" } do
		local wheel = joints[key]
		if wheel then
			set(wheel, CFrame.Angles(-(self.Dist / max(wheel.Pivot.Y, 0.4)) % (math.pi * 2), 0, 0))
		end
	end
	local last, root = core, base
	local hind = joints.Hind
	if hind then
		if info.Key then
			set(hind, CFrame.Angles((t * (0.6 + go * 5)) % (math.pi * 2), 0, 0))
		else
			last = set(hind, CFrame.Angles(dip * (1 - self.Fold), bend * (1 - self.Fold), 0))
			root = hind.Pivot
			if joints.Hind2 then
				last = set(joints.Hind2, CFrame.Angles(0, bend2 * (1 - self.Fold), 0), last, root)
				root = joints.Hind2.Pivot
			end
		end
	end
	local tail = last * CFrame.new(self.Mark - root)
	self.Tail = tail
	if joints.Tail then
		if self.Held then
			Mover.put(joints.Tail.Part, away)
		else
			Mover.put(joints.Tail.Part, tail * CFrame.Angles(sin(p * 0.5 + 1) * 0.15 * go, (sin(t * (if info.Wag then 13 else 7)) * (if info.Wag then 0.55 elseif FLOAT[gait] then 0.08 else 0.2 + 0.2 * go) + wag) * (1 - self.Fold), 0) * joints.Tail.Centre)
		end
	end
	local lit = (self.Variant > 1 or info.Hidden) and not self.Dark and self.Ghost < 0.5
	local glow = self.Glow
	if lit then
		if not glow then
			glow = Aura.new(if info.Hidden then Aura.Secret else self.Variant, self.Joints.Body.Part.Size.X, self.High, self.Long)
			self.Glow = glow
		end
		if glow then
			Aura.step(glow, at, core, speed, dt)
		end
	elseif glow then
		Aura.free(glow)
		self.Glow = nil
	end
	local beat = math.floor(p / math.pi)
	if beat ~= self.Step then
		self.Step = beat
		self.Steps += 1
	end
end

function Beast.resize(self: Beast, scale: number, rough: boolean?)
	local k = scale / self.Scale
	for _, joint in self.Joints do
		joint.Part.Size *= k
		joint.Pivot *= k
		joint.Centre = CFrame.new(joint.Centre.Position * k)
	end
	self.Mark *= k
	self.Base *= k
	self.Hip *= k
	self.Drop *= k
	self.Long *= k
	self.Wide *= k
	self.Tall *= k
	self.High *= k
	self.Scale = scale
	self.Key = self.Name .. self.Variant .. ":" .. scale
	self.Shade.Part.Size = Vector3.new(self.Wide * 1.5 + 0.6, 0.05, self.Long * 1.3 + 0.6)
	if self.Glow and not rough then
		Aura.free(self.Glow)
		self.Glow = nil
	end
end

function Beast.free(self: Beast)
	if self.Resting then
		return
	end
	self.Resting = true
	for _, joint in self.Joints do
		Mover.put(joint.Part, away)
	end
	if self.Glow then
		Aura.free(self.Glow)
		self.Glow = nil
	end
	Shade.hide(self.Shade)
	table.insert(resting, self)
	if #resting > REST then
		table.remove(resting, 1).Folder:Destroy()
	end
end

return Beast
