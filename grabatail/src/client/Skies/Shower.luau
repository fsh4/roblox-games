--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Util = require(ReplicatedStorage:WaitForChild("Shared").Util)
local Fx = require(script.Parent.Parent.Fx)
local Models = require(script.Parent.Parent.Models)
local Mover = require(script.Parent.Parent.Mover)
local Audio = require(script.Parent.Parent.Sound)

type Rock = { Body: MeshPart, Trails: { Trail }, From: Vector3, To: Vector3, T: number, Span: number, Size: number, Rot: CFrame, Spin: Vector3, Puff: number, Hole: boolean, Loud: number }
type Hole = { Part: MeshPart, At: Vector3, T: number, Size: number, Puff: number }

local Shower = {}
local SLANT = Vector3.new(118, 196, -74)
local STAY, SINK, GROW = 13, 1.6, 0.16
local BITS = { "2b2140", "554578", "ff5f3a", "ffab3d", "7a5a48" }
local away = CFrame.new(0, -4000, 0)
local rocks: { Rock } = {}
local holes: { Hole } = {}
local folder = Instance.new("Folder")
folder.Name = "Shower"
folder.Parent = Workspace

local function trail(body: BasePart, high: number, life: number, hot: string, cold: string, clear: number): Trail
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.CFrame, b.CFrame = CFrame.new(0, high, 0), CFrame.new(0, -high, 0)
	a.Parent, b.Parent = body, body
	local made = Instance.new("Trail")
	made.Attachment0, made.Attachment1 = a, b
	made.Lifetime = life
	made.LightEmission, made.LightInfluence = 1, 0
	made.FaceCamera = true
	made.Color = ColorSequence.new(Util.hex(hot), Util.hex(cold))
	made.Transparency = NumberSequence.new(clear, 1)
	made.WidthScale = NumberSequence.new(1, 0)
	made.Enabled = false
	made.Parent = body
	return made
end

local function rock(size: number): Rock
	local body = Models.clone("Meteor", size)
	body.Anchored = true
	body.CanCollide, body.CanTouch, body.CanQuery, body.CastShadow = false, false, false, false
	body.CFrame = away
	body.Parent = folder
	local high = body.Size.Y / 2
	local made: Rock = {
		Body = body, Trails = { trail(body, high * 0.86, 0.75, "ff9a3a", "7a3aff", 0.25), trail(body, high * 0.42, 0.4, "fff6cc", "ff7a2e", 0) },
		From = Vector3.zero, To = Vector3.zero, T = 1, Span = 1, Size = size, Rot = CFrame.new(), Spin = Vector3.zero, Puff = 0, Hole = false, Loud = 1,
	}
	table.insert(rocks, made)
	return made
end

function Shower.free(most: number): boolean
	local busy = 0
	for _, item in rocks do
		busy += if item.T < 1 and item.Size < 1.5 then 1 else 0
	end
	return busy < most
end

function Shower.throw(to: Vector3, size: number, span: number, hole: boolean, loud: number, from: Vector3?)
	local found: Rock?
	for _, item in rocks do
		if item.T >= 1 and math.abs(item.Size - size) < 0.05 then
			found = item
			break
		end
	end
	local item = found or rock(size)
	item.From, item.To = from or to + SLANT, to
	item.T, item.Span, item.Hole, item.Loud, item.Puff = 0, span, hole, loud, 0
	item.Rot = CFrame.Angles(math.random() * 6, math.random() * 6, 0)
	item.Spin = Vector3.new(math.random(-30, 30) / 10, math.random(-30, 30) / 10, 3)
	item.Body.CFrame = CFrame.new(item.From)
	for _, tail in item.Trails do
		tail:Clear()
		tail.Enabled = true
	end
	Audio.at("Comet", to, 380, 0.5 * loud, 1.05 + math.random() * 0.2)
end

local function crater(at: Vector3, size: number)
	local item: Hole?
	for _, old in holes do
		if old.T >= STAY + SINK then
			item = old
			break
		end
	end
	if not item then
		if #holes >= 5 then
			return
		end
		local part = Models.clone("Crater")
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
		part.CFrame = away
		part.Parent = folder
		local made: Hole = { Part = part, At = at, T = 0, Size = size, Puff = 0 }
		table.insert(holes, made)
		item = made
	end
	local live = item :: Hole
	live.At, live.T, live.Size, live.Puff = at, 0, size, 0
end

local function land(item: Rock, eye: Vector3)
	local at, big = item.To, item.Size
	local gap = (at - eye).Magnitude
	local lift = at + Vector3.new(0, 2, 0)
	Fx.burst("Flare", lift, 1, "ffcf8a")
	Fx.burst("Smoke", lift, 6, "8a7aa4")
	Fx.burst("Blast", lift, 5, "ffb070")
	Fx.burst("Ember", lift, if gap < 260 then 16 else 8, "ff9a3a")
	if gap < 260 then
		Fx.debris(at, BITS, 9, Vector3.new(0, 22, 0))
	end
	Fx.shake(math.clamp(1 - gap / 210, 0, 1) * 0.75 * math.min(big + 0.4, 1.4))
	Audio.at("Boomer", at, 420, 0.75 * item.Loud, 1.2 + math.random() * 0.25)
	if item.Hole then
		crater(at, 0.68)
	end
end

function Shower.step(dt: number, eye: Vector3)
	for _, item in rocks do
		if item.T < 1 then
			item.T += dt / item.Span
			if item.T >= 1 then
				for _, tail in item.Trails do
					tail.Enabled = false
				end
				Mover.put(item.Body, away)
				land(item, eye)
			else
				local at = item.From:Lerp(item.To, item.T ^ 1.25)
				item.Rot *= CFrame.Angles(item.Spin.X * dt, item.Spin.Y * dt, item.Spin.Z * dt)
				Mover.put(item.Body, CFrame.new(at) * item.Rot)
				item.Puff -= dt
				if item.Puff <= 0 then
					item.Puff = 0.07
					Fx.burst("Ember", at, 1, "ffb04a")
				end
			end
		end
	end
	for _, hole in holes do
		if hole.T < STAY + SINK then
			hole.T += dt
			local grow = math.clamp(hole.T / GROW, 0, 1)
			local sink = math.clamp((hole.T - STAY) / SINK, 0, 1)
			if hole.T >= STAY + SINK then
				Mover.put(hole.Part, away)
				continue
			end
			local size = hole.Size * (1 + math.sin(grow * math.pi) * 0.25) * math.max(grow, 0.1)
			if grow < 1 or hole.T - dt < GROW then
				hole.Part.Size = Models.Infos.Crater.size * size
			end
			Mover.put(hole.Part, CFrame.new(hole.At - Vector3.new(0, sink * 4, 0)) * Models.offset("Crater", size))
			hole.Puff -= dt
			if hole.Puff <= 0 and sink == 0 then
				hole.Puff = 0.9 + hole.T * 0.08
				Fx.burst("Steam", hole.At + Vector3.new(0, 2.4, 0), 2, "c8b8d8")
				Fx.burst("Spark", hole.At + Vector3.new(0, 2.4, 0), 2, "ffab3d")
			end
		end
	end
end

function Shower.near(at: Vector3, gap: number): boolean
	for _, hole in holes do
		if hole.T < STAY + SINK and (hole.At - at).Magnitude < gap then
			return true
		end
	end
	return false
end

function Shower.clear()
	for _, item in rocks do
		item.T = 1
		item.Body.CFrame = away
		for _, tail in item.Trails do
			tail.Enabled = false
		end
	end
	for _, hole in holes do
		hole.T = STAY + SINK
		hole.Part.CFrame = away
	end
end

return Shower
