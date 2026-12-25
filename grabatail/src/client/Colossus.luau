--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Titans = require(Shared.Data.TitanRigs) :: { [string]: any }
local Plain = require(Shared.Data.AnimalRigs) :: { [string]: any }
local Aura = require(script.Parent.Aura)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)

export type Shape = { [string]: Vector3 }
type Bone = { Name: string, Parent: string?, Part: MeshPart, Skin: string, Pivot: Vector3, Gap: CFrame, Centre: CFrame, Eyes: boolean }

local grown: { [string]: any } = {}

local function whole(name: string): any
	local plain = Plain[name]
	if not plain or grown[name] then
		return grown[name]
	end
	local parts = table.clone(plain.parts)
	local hold = plain.marks and plain.marks.TailPivot
	if parts.Tail and hold then
		local tail = table.clone(parts.Tail)
		tail.pivot = hold
		parts.Tail = tail
	end
	local rig = table.clone(plain)
	rig.parts = parts
	grown[name] = rig
	return rig
end

local Rigs: { [string]: any } = setmetatable({}, {
	__index = function(_: any, name: string): any
		return Titans[name] or whole(name)
	end,
}) :: any

local function meshes(name: string): { [string]: MeshPart }
	return Models.children((if Titans[name] then "A_Titan" else "A_") .. name)
end

local Colossus = {}
Colossus.__index = Colossus

local away = CFrame.new(0, -4000, 0)
local PAIR = { LegF = true, ShinF = true, LegB = true, ShinB = true, FootB = true }
local PATH = { "Tail", "Tail2", "Tail3", "Tail4" }
local FEEL: { [string]: { number } } = {
	Body = { 3.2, 0.75 }, Neck = { 2.8, 0.62 }, Head = { 3, 0.55 }, Jaw = { 6.5, 0.5 }, Tail = { 2.2, 0.5 }, Tail2 = { 1.9, 0.45 }, Tail3 = { 1.6, 0.4 }, Tail4 = { 1.4, 0.36 },
	EarR = { 2.6, 0.32 }, EarL = { 2.4, 0.32 }, Trunk = { 2.6, 0.6 }, Trunk2 = { 2.2, 0.5 }, Trunk3 = { 1.9, 0.42 }, WingR = { 5, 0.7 }, WingL = { 5, 0.7 }, TipR = { 3.4, 0.5 }, TipL = { 3.4, 0.5 },
	Neck2 = { 2.3, 0.55 }, Hind = { 2.4, 0.6 }, Hind2 = { 2, 0.5 }, Crown = { 3, 0.4 }, Grab = { 2, 0.35 }, GrabR = { 6, 0.6 }, GrabL = { 6, 0.6 },
}
for index = 1, 9 do
	FEEL["Fan" .. index] = { 2.1 + index % 3 * 0.12, 0.42 }
end
local STIFF = { 9, 0.9 }
local TRAIL: { [string]: number } = { Tail = 0.5, Tail2 = 0.75, Tail3 = 1, Tail4 = 1.2, Trunk2 = 0.5, Trunk3 = 0.8 }
local STEP = 1 / 90

local function far(spec: any): Vector3
	local c, h = spec.centre, spec.size / 2
	local y, z = math.abs(c.Y) / h.Y, math.abs(c.Z) / h.Z
	if y > z then
		return Vector3.new(0, c.Y + math.sign(c.Y) * h.Y * 0.96, c.Z)
	end
	return Vector3.new(0, c.Y, c.Z + math.sign(c.Z) * h.Z * 0.96)
end

function Colossus.has(name: string): boolean
	return Titans[name] ~= nil
end

local function branch(rig: any, stem: string): any
	local kept = { [stem] = table.clone(rig[stem]) }
	kept[stem].parent = nil
	for _ = 1, 8 do
		for key, spec in rig do
			if spec.parent and kept[spec.parent] then
				kept[key] = spec
			end
		end
	end
	return kept
end

function Colossus.new(name: string, variant: number, parent: Instance, scale: number, stem: string?)
	local rig = if stem then branch(Rigs[name].parts, stem) else Rigs[name].parts
	local source = meshes(name)
	if name == "Dragon" then
		for key, part in Models.children("A_TitanDragonWing") do
			source[key] = part
		end
	end
	local suffix = Animals.Variants[variant].Suffix
	local folder = Instance.new("Model")
	folder.Name = "Colossus"
	local bones: { Bone } = {}
	local made: { [string]: boolean } = {}
	local function add(key: string, slot: string, from: string?, side: number)
		local spec = rig[key]
		local mesh = source[key .. suffix] or source[key]
		local part = mesh:Clone()
		part.Name = slot
		part.Size = spec.size * scale
		part.CFrame = away
		part.CastShadow = false
		part.Parent = folder
		local flip = Vector3.new(side, 1, 1)
		local base = if stem and not from then spec.pivot * flip elseif from then rig[spec.parent].pivot * (if PAIR[spec.parent] then flip else Vector3.one) else Vector3.zero
		table.insert(bones, { Name = slot, Parent = from, Part = part, Skin = part.TextureID, Pivot = spec.pivot * flip, Gap = CFrame.new((spec.pivot * flip - base) * scale), Centre = CFrame.new(spec.centre * flip * scale), Eyes = string.sub(key, 1, 4) == "Eyes" })
		made[slot] = true
	end
	local left = 0
	for _ in rig do
		left += 1
	end
	local done: { [string]: boolean } = {}
	for _ = 1, 8 do
		for key, spec in rig do
			local up = spec.parent
			if not done[key] and (not up or done[up]) then
				done[key] = true
				left -= 1
				if PAIR[key] then
					for index, tag in { "R", "L" } do
						add(key, key .. tag, if PAIR[up] then up .. tag else up, if index == 1 then 1 else -1)
					end
				else
					add(key, key, up, 1)
				end
			end
		end
		if left == 0 then
			break
		end
	end
	local rim = Instance.new("Highlight")
	rim.FillTransparency = 1
	rim.OutlineTransparency = 0
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Adornee = folder
	rim.Enabled = false
	rim.Parent = folder
	folder.Parent = parent
	local tail = "Tail"
	for _, key in PATH do
		if rig[key] then
			tail = key
		end
	end
	local high = 0
	for _, spec in rig do
		high = math.max(high, spec.pivot.Y + spec.centre.Y + spec.size.Y / 2)
	end
	local self = setmetatable({
		Name = name, Variant = variant, Folder = folder, Bones = bones, Rim = rim, Scale = scale, High = high * scale, Hip = (rig.LegB or { pivot = { Y = high * 0.4 } }).pivot.Y * scale,
		Glow = if stem then nil else Aura.new(variant, rig.Body.size.X * scale, high * scale, rig.Body.size.Z * scale, true), Clock = os.clock(),
		Angles = {} :: { [string]: Vector3 }, Speeds = {} :: { [string]: Vector3 }, Root = nil :: CFrame?, Stride = 0, Drift = Vector3.zero, Sway = 0, Dyed = nil :: Color3?,
		At = {} :: { [string]: CFrame }, Pivots = {} :: { [string]: Vector3 }, Last = tail, Tip = if rig[tail] then far(rig[tail]) else Vector3.zero, Mood = "",
	}, Colossus)
	for _, bone in bones do
		self.Pivots[bone.Name] = bone.Pivot
	end
	self:face("Open")
	return self
end

export type Colossus = typeof(Colossus.new("TRex", 1, workspace, 1))

function Colossus.piece(name: string, key: string, variant: number, scale: number, parent: Instance): MeshPart
	local source = meshes(name)
	local part = (source[key .. Animals.Variants[variant].Suffix] or source[key]):Clone()
	part.Size = Rigs[name].parts[key].size * scale
	part.CFrame = away
	part.CastShadow = false
	part.Parent = parent
	return part
end

function Colossus.pose(self: Colossus, root: CFrame, shape: Shape, unseen: boolean?, trial: boolean?)
	local at = self.At
	for _, bone in self.Bones do
		local key = bone.Name
		local frame = (if bone.Parent then at[bone.Parent] else root) * bone.Gap
		local turn = shape[key]
		if turn then
			frame *= CFrame.Angles(0, turn.Y, 0) * CFrame.Angles(turn.X, 0, turn.Z)
		end
		at[key] = frame
		if not trial then
			Mover.put(bone.Part, if unseen then away else frame * bone.Centre)
		end
	end
	if trial then
		return
	end
	local now = os.clock()
	if self.Glow and not unseen then
		Aura.step(self.Glow, root, at.Body or root, 0, now - self.Clock)
	end
	self.Clock = now
end

function Colossus.walk(self: Colossus, stem: CFrame, reach: number): number
	local last = self.Root
	if last then
		self.Stride += ((stem.Position - last.Position) * Vector3.new(1, 0, 1)).Magnitude / (self.Hip * reach)
	end
	return self.Stride
end

function Colossus.low(self: Colossus): number
	local low = math.huge
	for _, bone in self.Bones do
		local key = string.sub(bone.Name, 1, 4)
		if key == "Shin" or key == "Foot" then
			local half = bone.Part.Size / 2
			local frame = self.At[bone.Name] * bone.Centre
			low = math.min(low, (frame * Vector3.new(0, -half.Y, half.Z)).Y, (frame * Vector3.new(0, -half.Y, -half.Z)).Y)
		end
	end
	return low
end

function Colossus.act(self: Colossus, stem: CFrame, shape: Shape, dt: number, floor: number?)
	local last = self.Root
	local fresh = last == nil or dt <= 0
	if last and dt > 0 then
		local moved = stem:VectorToObjectSpace(stem.Position - last.Position) / dt / self.Scale
		local turn = last:ToObjectSpace(stem)
		local k = 1 - math.exp(-9 * dt)
		self.Drift += (moved - self.Drift) * k
		self.Sway += (math.atan2(-turn.LookVector.X, -turn.LookVector.Z) / dt - self.Sway) * k
	end
	self.Root = stem
	local lag = Vector3.new(math.clamp(self.Drift.Y * 0.012, -0.32, 0.32), math.clamp(-self.Sway * 0.26, -0.5, 0.5), 0)
	local eased: Shape = {}
	local count = math.max(1, math.ceil(dt / STEP))
	local h = dt / count
	for _, bone in self.Bones do
		local key = bone.Name
		local goal = shape[key] or Vector3.zero
		local loose = TRAIL[key]
		if loose then
			goal += lag * loose
		end
		local now, speed = self.Angles[key], self.Speeds[key]
		if fresh or not now then
			now, speed = goal, Vector3.zero
		else
			local feel = FEEL[key] or STIFF
			local w = feel[1] * math.pi * 2
			for _ = 1, count do
				speed += ((goal - now) * w * w - speed * 2 * feel[2] * w) * h
				now += speed * h
			end
		end
		self.Angles[key], self.Speeds[key] = now, speed
		eased[key] = now
	end
	if floor then
		self:pose(stem, eased, false, true)
		stem += Vector3.new(0, floor - self:low(), 0)
	end
	self:pose(stem, eased)
end

function Colossus.hide(self: Colossus)
	for _, bone in self.Bones do
		Mover.put(bone.Part, away)
	end
end

function Colossus.spot(self: Colossus, key: string, offset: Vector3): Vector3
	return self.At[key] * (offset * self.Scale)
end

function Colossus.eye(self: Colossus, side: number): Vector3
	local mark = Rigs[self.Name].parts.EyesOpen
	return self.At.EyesOpen * ((mark.centre + Vector3.new(mark.size.X / 2 * side, 0, 0)) * self.Scale)
end

function Colossus.top(self: Colossus, key: string, back: number?): Vector3
	local spec = Rigs[self.Name].parts[key]
	return self.At[key] * ((spec.centre + Vector3.new(0, spec.size.Y / 2, (back or 0))) * self.Scale)
end

function Colossus.tip(self: Colossus): Vector3
	return self.At[self.Last] * (self.Tip * self.Scale)
end

function Colossus.face(self: Colossus, mood: string)
	if self.Mood ~= mood then
		self.Mood = mood
		for _, bone in self.Bones do
			if bone.Eyes then
				bone.Part.Transparency = if bone.Name == "Eyes" .. mood then 0 else 1
			end
		end
	end
end

function Colossus.ink(self: Colossus, color: Color3?, glow: Color3?)
	if self.Dyed == color then
		return
	end
	self.Dyed = color
	for _, bone in self.Bones do
		local paint = if bone.Eyes then glow else color
		bone.Part.TextureID = if paint then "" else bone.Skin
		bone.Part.Color = paint or Color3.new(1, 1, 1)
		bone.Part.Material = if not paint then Enum.Material.Plastic elseif bone.Eyes then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
end

function Colossus.rim(self: Colossus, color: Color3?)
	self.Rim.Enabled = color ~= nil
	if color then
		self.Rim.OutlineColor = color
	end
end

function Colossus.free(self: Colossus)
	if self.Glow then
		Aura.free(self.Glow)
		self.Glow = nil
	end
	self.Folder:Destroy()
end

return Colossus
