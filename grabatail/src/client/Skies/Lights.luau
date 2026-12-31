--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Road = require(Shared.Road)
local Util = require(Shared.Util)
local Input = require(script.Parent.Parent.Input)
local Low = require(script.Parent.Parent.Low)

export type Shaft = { Color: string, Clear: number, Wide: number, Lean: number }
export type Spec = { Shaft: Shaft?, Streak: string? }
type Ray = { Beam: Beam, Low: Attachment, High: Attachment, S: number, U: number, Phase: number }

local Lights = {}
local MOST, REACH = 7, 260
local rays: { Ray } = {}
local worn: Spec? = nil
local comet: Part, tail: Trail = nil :: any, nil :: any
local wait, flown, from, to = 2, 1, Vector3.zero, Vector3.zero
local clock = 0

local function solid(name: string, size: Vector3, clear: number, parent: Instance): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Anchored = true
	made.CanCollide, made.CanQuery, made.CanTouch, made.CastShadow = false, false, false, false
	made.Size = size
	made.Transparency = clear
	made.CFrame = CFrame.new()
	made.Parent = parent
	return made
end

local function build()
	local folder = Instance.new("Folder")
	folder.Name = "Lights"
	local holder = solid("Rays", Vector3.one, 1, folder)
	for index = 1, MOST do
		local low, high = Instance.new("Attachment"), Instance.new("Attachment")
		low.Parent, high.Parent = holder, holder
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = low, high
		beam.FaceCamera = true
		beam.Segments = 1
		beam.LightEmission, beam.LightInfluence = 1, 0
		beam.Enabled = false
		beam.Parent = holder
		rays[index] = { Beam = beam, Low = low, High = high, S = -1, U = 0, Phase = index * 1.7 }
	end
	comet = solid("Comet", Vector3.one * 2.4, 1, folder)
	comet.Material = Enum.Material.Neon
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.CFrame, b.CFrame = CFrame.new(0, 1.2, 0), CFrame.new(0, -1.2, 0)
	a.Parent, b.Parent = comet, comet
	tail = Instance.new("Trail")
	tail.Attachment0, tail.Attachment1 = a, b
	tail.Lifetime = 0.45
	tail.FaceCamera = true
	tail.LightEmission, tail.LightInfluence = 1, 0
	tail.Transparency = NumberSequence.new(0.1, 1)
	tail.WidthScale = NumberSequence.new(1, 0)
	tail.Enabled = false
	tail.Parent = comet
	folder.Parent = Workspace
end

local function wear(spec: Spec?)
	worn = spec
	local shaft = spec and spec.Shaft
	local most = if Low.On then 0 elseif Input.Kind == "Touch" then 4 else MOST
	for index, ray in rays do
		ray.Beam.Enabled = shaft ~= nil and index <= most
		ray.S = -1
		if shaft then
			ray.Beam.Color = ColorSequence.new(Util.hex(shaft.Color))
			ray.Beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, shaft.Clear), NumberSequenceKeypoint.new(1, math.max(0, shaft.Clear - 0.12)) })
			ray.Beam.Width0, ray.Beam.Width1 = shaft.Wide * 1.5, shaft.Wide * 0.5
		end
	end
	if not (spec and spec.Streak) then
		tail.Enabled = false
		comet.Transparency = 1
	else
		comet.Color = Util.hex(spec.Streak)
		tail.Color = ColorSequence.new(Color3.new(1, 1, 1), Util.hex(spec.Streak))
	end
end

function Lights.step(dt: number, spec: Spec?, road: Road.Road?, s: number, eye: CFrame)
	if not comet then
		if not spec then
			return
		end
		build()
	end
	if spec ~= worn then
		wear(spec)
	end
	if not spec or not road then
		return
	end
	clock += dt
	local shaft = spec.Shaft
	if shaft then
		for index, ray in rays do
			if not ray.Beam.Enabled then
				break
			end
			if ray.S < s + 34 or ray.S > s + REACH * 2 then
				ray.S = if ray.S < 0 then s + 60 + REACH * index / #rays else s + REACH + math.random(0, 40)
				ray.U = (if index % 2 == 0 then 1 else -1) * math.random(16, 62)
			end
			local at = road:point(ray.S, ray.U, 0)
			local sway = math.sin(clock * 0.5 + ray.Phase) * 5
			ray.Low.CFrame = CFrame.new(at)
			ray.High.CFrame = CFrame.new(at + Vector3.new(shaft.Lean + sway, 92, -14))
		end
	end
	if spec.Streak then
		if flown < 1 then
			flown = math.min(1, flown + dt / 0.9)
			comet.CFrame = CFrame.new(from:Lerp(to, flown))
			if flown >= 1 then
				comet.Transparency = 1
				tail.Enabled = false
			end
		else
			wait -= dt
			if wait <= 0 then
				wait = 1.6 + math.random() * 3
				local side = if math.random() < 0.5 then -1 else 1
				local mid = eye.Position + Vector3.new(side * math.random(20, 160), math.random(90, 170), -330)
				from, to = mid + Vector3.new(-side * 90, 42, 0), mid + Vector3.new(side * 90, -42, 0)
				flown = 0
				comet.CFrame = CFrame.new(from)
				comet.Transparency = 0
				tail:Clear()
				tail.Enabled = true
			end
		end
	end
end

return Lights
