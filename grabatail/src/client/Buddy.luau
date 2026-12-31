--!strict
local Workspace = game:GetService("Workspace")

local Mini = require(script.Parent.Mini)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Shade = require(script.Parent.Shade)

local Buddy = {}
Buddy.__index = Buddy

local names = { "Granny", "Chef", "Viking", "Cowboy", "Astronaut", "Pirate", "Clown", "King", "Duck", "Shark", "Robot", "Hero" }
Buddy.Looks = {} :: { { Name: string } }
for index, name in names do
	Buddy.Looks[index] = { Name = name }
end
Buddy.Gap = 2.35

local BLEND = 0.2
local NEAR, FADE, CLEAR = 13, 5, 0.85
local away = CFrame.new(0, -4000, 0)
local limbs = { { "Body", "Body" }, { "Head", "Head" }, { "ArmR", "Arm" }, { "ArmL", "Arm" }, { "LegR", "Leg" }, { "LegL", "Leg" } }

function Buddy.new(who: number, parent: Instance)
	local look = Buddy.Looks[(who - 1) % #names + 1]
	local folder = Instance.new("Folder")
	folder.Name = look.Name
	local parts: { [string]: MeshPart } = {}
	local fit: { [string]: CFrame } = {}
	for _, limb in limbs do
		local mesh = "Mini" .. look.Name .. "_" .. limb[2]
		local part = Models.clone(mesh)
		part.Name = limb[1]
		part.Anchored = true
		part.CFrame = away
		part.Parent = folder
		parts[limb[1]] = part
		fit[limb[1]] = CFrame.new(Models.Infos[mesh].centre)
	end
	folder.Parent = parent
	return setmetatable({
		Look = look,
		Folder = folder,
		Parts = parts,
		Fit = fit,
		Core = away,
		Shade = Shade.new(2.6, 2.6, folder),
		Kind = "",
		Seated = false,
		Now = nil :: Mini.Pose?,
		From = nil :: Mini.Pose?,
		Since = 0,
		Age = 0,
		Far = 0,
		Hazy = 0,
		Clock = who * 0.73,
	}, Buddy)
end

export type Buddy = typeof(Buddy.new(1, workspace))

function Buddy.step(self: Buddy, feet: CFrame, kind: string, dt: number, speed: number)
	self.Age += dt
	self.Clock += dt
	self.Since += dt
	self.Core = feet
	if self.Kind ~= kind then
		self.From = self.Now
		self.Since = 0
		self.Kind = kind
	end
	local pose = Mini.Poses[kind](self.Clock, speed)
	local from = self.From
	if from then
		if self.Since < BLEND then
			pose = Mini.mix(from, pose, self.Since / BLEND)
		else
			self.From = nil
		end
	end
	self.Now = pose
	local hazy = math.clamp((NEAR - (feet.Position - (Workspace.CurrentCamera :: Camera).CFrame.Position).Magnitude) / FADE, 0, CLEAR)
	if math.abs(hazy - self.Hazy) > 0.04 or (hazy == 0 and self.Hazy > 0) then
		self.Hazy = hazy
		for _, part in self.Parts do
			part.LocalTransparencyModifier = hazy
		end
	end
	if not self.Seated then
		Shade.put(self.Shade, Vector3.new(feet.X, 0, feet.Z), 0, math.max(feet.Y, 0))
	end
	for name, at in Mini.place(feet, pose) do
		Mover.put(self.Parts[name], at * self.Fit[name])
	end
end

function Buddy.free(self: Buddy)
	self.Folder:Destroy()
end

return Buddy
