--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Rigs = require(Shared.Data.GiantRigs) :: { [string]: any }
local Aura = require(script.Parent.Aura)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)

export type Shape = { Head: number?, Turn: number?, Jaw: number?, Bend: { number }?, Side: { number }?, Lift: number?, Sweep: number?, Tip: number? }
type Bone = { Name: string, Parent: string?, Part: MeshPart, Skin: string, Pivot: Vector3, Gap: CFrame, Centre: CFrame }

local Giant = {}
Giant.__index = Giant

local ORDER = { "Body", "Head", "Jaw", "EyeR", "EyeRShut", "EyeL", "EyeLShut", "FinR", "TipR", "FinL", "TipL", "Waist", "TailA", "TailB", "Fluke" }
local CHAIN = { Waist = 1, TailA = 2, TailB = 3, Fluke = 4 }
local INK = Color3.fromRGB(26, 16, 84)
local away = CFrame.new(0, -4000, 0)

function Giant.has(name: string): boolean
	return Rigs[name] ~= nil
end

function Giant.new(name: string, variant: number, parent: Instance, scale: number)
	local rig = Rigs[name].parts
	local source = Models.children("A_GiantWhale")
	local suffix = Animals.Variants[variant].Suffix
	local folder = Instance.new("Model")
	folder.Name = "Giant"
	local bones: { Bone } = {}
	for _, key in ORDER do
		local spec = rig[key]
		local part = (source[key .. suffix] or source[key]):Clone()
		part.Name = key
		part.Size = spec.size * scale
		part.CFrame = away
		part.CastShadow = false
		part.Parent = folder
		local from = if spec.parent then rig[spec.parent].pivot else Vector3.zero
		table.insert(bones, { Name = key, Parent = spec.parent, Part = part, Skin = part.TextureID, Pivot = spec.pivot, Gap = CFrame.new((spec.pivot - from) * scale), Centre = CFrame.new(spec.centre * scale) })
	end
	local rim = Instance.new("Highlight")
	rim.FillTransparency = 1
	rim.OutlineTransparency = 0
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Adornee = folder
	rim.Enabled = false
	rim.Parent = folder
	folder.Parent = parent
	local self = setmetatable({ Folder = folder, Bones = bones, Rim = rim, Scale = scale, At = {} :: { [string]: CFrame }, Pivots = {} :: { [string]: Vector3 }, Ghost = 0, Shut = false, Glow = Aura.new(variant, rig.Body.size.X * scale, rig.Body.size.Y * scale, rig.Body.size.Z * scale, true), Clock = os.clock() }, Giant)
	for _, bone in bones do
		self.Pivots[bone.Name] = bone.Pivot
	end
	self:lids(false)
	return self
end

export type Giant = typeof(Giant.new("StarWhale", 1, workspace, 1))

function Giant.pose(self: Giant, root: CFrame, shape: Shape, unseen: boolean?)
	local at = self.At
	local bend, side = shape.Bend or {}, shape.Side or {}
	local lift, sweep, tip = shape.Lift or 0, shape.Sweep or 0, shape.Tip or 0
	for _, bone in self.Bones do
		local key = bone.Name
		local turn = CFrame.identity
		local link = CHAIN[key]
		if link then
			turn = CFrame.Angles(bend[link] or 0, side[link] or 0, 0)
		elseif key == "Head" then
			turn = CFrame.Angles(shape.Head or 0, shape.Turn or 0, 0)
		elseif key == "Jaw" then
			turn = CFrame.Angles(-(shape.Jaw or 0), 0, 0)
		elseif key == "FinR" or key == "FinL" then
			local s = if key == "FinR" then 1 else -1
			turn = CFrame.Angles(0, -sweep * s, 0) * CFrame.Angles(0, 0, lift * s)
		elseif key == "TipR" or key == "TipL" then
			turn = CFrame.Angles(0, 0, tip * (if key == "TipR" then 1 else -1))
		end
		local frame = (if bone.Parent then at[bone.Parent] else root) * bone.Gap * turn
		at[key] = frame
		Mover.put(bone.Part, if unseen then away else frame * bone.Centre)
	end
	local now = os.clock()
	if self.Glow and not unseen then
		Aura.step(self.Glow, root, at.Body or root, 0, now - self.Clock)
	end
	self.Clock = now
end

function Giant.spot(self: Giant, key: string, point: Vector3): Vector3
	return self.At[key] * ((point - self.Pivots[key]) * self.Scale)
end

function Giant.lids(self: Giant, shut: boolean)
	self.Shut = shut
	for _, bone in self.Bones do
		if string.sub(bone.Name, 1, 3) == "Eye" then
			bone.Part.Transparency = if (#bone.Name > 4) == shut then self.Ghost else 1
		end
	end
end

function Giant.ink(self: Giant, on: boolean)
	for _, bone in self.Bones do
		bone.Part.TextureID = if on then "" else bone.Skin
		bone.Part.Color = INK
	end
end

function Giant.rim(self: Giant, color: Color3?)
	self.Rim.Enabled = color ~= nil
	if color then
		self.Rim.OutlineColor = color
	end
end

function Giant.free(self: Giant)
	if self.Glow then
		Aura.free(self.Glow)
		self.Glow = nil
	end
	self.Folder:Destroy()
end

function Giant.swim(phase: number, amount: number): Shape
	local function wave(late: number): number
		return math.sin(phase - late) * amount
	end
	return {
		Head = -0.35 * wave(-0.5), Jaw = 0, Turn = 0,
		Bend = { 0.42 * wave(0.7), 0.6 * wave(1.4), 0.72 * wave(2.1), 1.15 * wave(3) },
		Lift = -0.12 + 0.5 * wave(0.4), Tip = 0.7 * wave(1.3), Sweep = 0.12,
	}
end

return Giant
