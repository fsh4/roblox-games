--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Rigs = require(Shared.Data.TitanRigs) :: { [string]: any }
local Aura = require(script.Parent.Aura)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)

export type Shape = { [string]: Vector3 }
type Bone = { Name: string, Parent: string?, Part: MeshPart, Skin: string, Pivot: Vector3, Gap: CFrame, Centre: CFrame, Eyes: boolean }

local Colossus = {}
Colossus.__index = Colossus

local away = CFrame.new(0, -4000, 0)
local PAIR = { LegF = true, ShinF = true, LegB = true, ShinB = true, FootB = true }
local PATH = { "Tail", "Tail2", "Tail3", "Tail4" }

local function far(spec: any): Vector3
	local c, h = spec.centre, spec.size / 2
	local y, z = math.abs(c.Y) / h.Y, math.abs(c.Z) / h.Z
	if y > z then
		return Vector3.new(0, c.Y + math.sign(c.Y) * h.Y * 0.96, c.Z)
	end
	return Vector3.new(0, c.Y, c.Z + math.sign(c.Z) * h.Z * 0.96)
end

function Colossus.has(name: string): boolean
	return Rigs[name] ~= nil
end

function Colossus.new(name: string, variant: number, parent: Instance, scale: number)
	local rig = Rigs[name].parts
	local source = Models.children("A_Titan" .. name)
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
		local base = if from then rig[spec.parent].pivot * (if PAIR[spec.parent] then flip else Vector3.one) else Vector3.zero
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
		Name = name, Variant = variant, Folder = folder, Bones = bones, Rim = rim, Scale = scale, High = high * scale, Hip = rig.LegB.pivot.Y * scale,
		Glow = Aura.new(variant, rig.Body.size.X * scale, high * scale, rig.Body.size.Z * scale, true), Clock = os.clock(),
		At = {} :: { [string]: CFrame }, Pivots = {} :: { [string]: Vector3 }, Last = tail, Tip = far(rig[tail]), Mood = "",
	}, Colossus)
	for _, bone in bones do
		self.Pivots[bone.Name] = bone.Pivot
	end
	self:face("Open")
	return self
end

export type Colossus = typeof(Colossus.new("TRex", 1, workspace, 1))

function Colossus.pose(self: Colossus, root: CFrame, shape: Shape, unseen: boolean?)
	local at = self.At
	for _, bone in self.Bones do
		local key = bone.Name
		local frame = (if bone.Parent then at[bone.Parent] else root) * bone.Gap
		local turn = shape[key]
		if turn then
			frame *= CFrame.Angles(0, turn.Y, 0) * CFrame.Angles(turn.X, 0, turn.Z)
		end
		at[key] = frame
		Mover.put(bone.Part, if unseen then away else frame * bone.Centre)
	end
	local now = os.clock()
	if self.Glow and not unseen then
		Aura.step(self.Glow, root, at.Body or root, 0, now - self.Clock)
	end
	self.Clock = now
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
