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
local INK = Color3.new(0.02, 0.02, 0.05)
local away = CFrame.new(0, -4000, 0)
local SHOWN: { [string]: string } = { Sleep = "EyesShut", Mad = "EyesMad" }
local STROLL: { [string]: string } = { Gallop = "Trot", Lope = "Trot", Slide = "Waddle" }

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
		old.Stroll, old.Nod, old.Look, old.Roll = false, 0, 0, 0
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
	for _, slot in { "Body", "Head", "Jaw", "EyesOpen", "EyesShut", "EyesMad", "WingR", "WingL", "Tail" } do
		add(slot, slot, 1)
	end
	add("LegFR", "LegF", 1)
	add("LegFL", "LegF", -1)
	add("LegBR", "LegB", 1)
	add("LegBL", "LegB", -1)
	local mark = rig.marks.TailPivot * size
	if joints.Tail then
		joints.Tail.Pivot = mark
	end
	local body = rig.parts.Body
	local high = 0
	for slot, spec in rig.parts do
		if slot == "Body" or slot == "Head" then
			high = math.max(high, spec.pivot.Y + spec.centre.Y + spec.size.Y / 2)
		end
	end
	local hip = rig.parts.LegB.pivot.Y * size
	local wide = body.size.X * size
	folder.Parent = parent
	local self = setmetatable({
		Name = name,
		Variant = variant,
		Info = Animals.ByName[name],
		Folder = folder,
		Joints = joints,
		Mark = mark,
		Hip = hip,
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
		Look = 0,
		Roll = 0,
		Tail = CFrame.new(),
		Head = CFrame.new(),
		Core = CFrame.new(),
		Spot = CFrame.new(),
		Hidden = false,
		Step = 0,
		Steps = 0,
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

function Beast.pose(self: Beast, at: CFrame, speed: number, turn: number, air: number, dt: number)
	local info = self.Info
	local stroll = self.Stroll
	self.Spot = at
	local gait = if stroll then STROLL[info.Gait] or info.Gait else info.Gait
	local mood = self.Mood
	self.Clock += dt
	local t = self.Clock
	local stride = max(self.Hip, 1.4) * (if gait == "Gallop" then 2.1 elseif gait == "Lope" then 1.9 elseif gait == "Bounce" then 2.4 elseif gait == "Biped" then 1.7 else 1.6)
	local rate = math.min(speed / stride, 17)
	if gait == "Fly" then
		rate = 9
	elseif gait == "Slide" then
		rate = math.min(speed * 0.2, 13)
	end
	local go = math.clamp(speed / 18, 0, 1)
	local swing = 0.85
	if stroll and gait ~= "Fly" then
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
	local rear = 0
	if gait == "Trot" or gait == "Crawl" then
		local a = (if stroll then swing elseif gait == "Crawl" then 0.6 else 0.85) * go
		fr, bl, fl, br = sin(p) * a, sin(p) * a, -sin(p) * a, -sin(p) * a
		bob = abs(cos(p)) * 0.12 * self.Hip * go
		pitch = sin(p * 2) * 0.05 * go
		roll += sin(p) * 0.05 * go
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
	elseif gait == "Bounce" then
		local h = abs(sin(p * 0.5))
		local a = go * (if self.Joints.WingR then 0.3 else 0.75)
		fr, fl = cos(p) * a, cos(p + 0.2) * a
		br, bl = -cos(p) * a, -cos(p + 0.2) * a
		bob = h * 0.62 * max(self.Hip, 2) * go
		pitch = cos(p) * 0.1 * go
		headX = -cos(p) * 0.12 * go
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
	elseif gait == "Fly" then
		fr, fl, br, bl = -0.7, -0.7, -0.9, -0.9
		bob = -sin(p) * 0.45 * s
		pitch = 0.04 + sin(p) * 0.03
		wing = sin(p) * 0.75
		jaw = 0.12 + abs(sin(t * 1.4)) * 0.15
		headX = -sin(p) * 0.06
	end
	if go < 1 and mood ~= "Sleep" then
		local rest = 1 - go
		bob += sin(t * 2.2) * 0.05 * s * rest
		headY += sin(t * 0.7) * 0.3 * rest
		headX += sin(t * 1.1) * 0.06 * rest
	end
	headY += self.Look
	if self.Nod > 0.01 then
		headX -= (0.62 + sin(t * 6) * 0.07) * self.Nod
		pitch -= 0.05 * self.Nod
	end
	self.Fold = Util.approach(self.Fold, if mood == "Sleep" then 1 else 0, if mood == "Sleep" then 6 else 16, dt)
	if self.Fold > 0.01 then
		local f = self.Fold
		bob -= (self.Hip * 0.62) * f - (0.06 + sin(t * 1.7) * 0.09) * s * f
		fr, fl = fr - 1.35 * f, fl - 1.35 * f
		br, bl = br + 1.35 * f, bl + 1.35 * f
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
	pitch += rear + self.Pitch
	roll += self.Roll
	bob += self.Jump
	local base = self.Base
	local _, heading = at:ToOrientation()
	Shade.put(self.Shade, (at * CFrame.new(0, -air, base.Z)).Position, heading + yaw, air + max(self.Jump, 0), self.Ghost)
	local core = at * CFrame.new(0, base.Y + bob, base.Z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll)
	self.Core = core
	local joints = self.Joints
	local function set(joint: Joint?, turnBy: CFrame): CFrame
		if not joint then
			return core
		end
		local cf = core * CFrame.new(joint.Pivot - base) * turnBy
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
	if joints.Jaw then
		Mover.put(joints.Jaw.Part, head * CFrame.new(joints.Jaw.Pivot - joints.Head.Pivot) * CFrame.Angles(-jaw, 0, 0) * joints.Jaw.Centre)
	end
	local one, two = 0, 0
	if stroll and gait ~= "Fly" and gait ~= "Bounce" then
		local high = self.Hip * 0.16 * go * (1 - self.Fold)
		one, two = max(0, cos(p)) * high, max(0, -cos(p)) * high
	end
	set(joints.LegFR, CFrame.new(0, one, 0) * CFrame.Angles(fr, 0, 0))
	set(joints.LegFL, CFrame.new(0, two, 0) * CFrame.Angles(fl, 0, 0))
	set(joints.LegBR, CFrame.new(0, if joints.LegFR then two else one, 0) * CFrame.Angles(br, 0, 0))
	set(joints.LegBL, CFrame.new(0, if joints.LegFR then one else two, 0) * CFrame.Angles(bl, 0, 0))
	if joints.WingR then
		set(joints.WingR, CFrame.Angles(0, 0, wing))
		set(joints.WingL, CFrame.Angles(0, 0, -wing))
	end
	local tail = core * CFrame.new(self.Mark - base)
	self.Tail = tail
	if joints.Tail then
		if self.Held then
			Mover.put(joints.Tail.Part, away)
		else
			Mover.put(joints.Tail.Part, tail * CFrame.Angles(sin(p * 0.5 + 1) * 0.15 * go, sin(t * 7) * (0.2 + 0.2 * go) * (1 - self.Fold), 0) * joints.Tail.Centre)
		end
	end
	local lit = self.Variant > 1 and not self.Dark and self.Ghost < 0.5
	local glow = self.Glow
	if lit then
		if not glow then
			glow = Aura.new(self.Variant, self.Joints.Body.Part.Size.X, self.High, self.Long)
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
