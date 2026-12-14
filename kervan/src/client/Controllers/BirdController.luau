--!strict
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BirdController = {}

type Piece = { part: BasePart, seg: string, off: CFrame }
type Bird = {
	pieces: { Piece },
	model: Model,
	cf: CFrame,
	flap: number,
	rate: number,
	span: number,
	sc: number,
}
type Vulture = Bird & { ang: number, r: number, h: number, speed: number, dir: number, glide: number }
type Flock = { birds: { Bird & { lead: Vector3 } }, origin: Vector3, vel: Vector3, t: number, life: number }

local VULTURES = 3
local rng = Random.new()
local folder: Folder? = nil
local vultures: { Vulture } = {}
local flocks: { Flock } = {}
local centre = Vector3.zero
local nextFlock = 8
local nextCall = 12
local Sound = require(script.Parent:WaitForChild("SoundController"))

local function part(model: Model, size: Vector3, color: Color3): BasePart
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local function makeBird(kind: string, parent: Instance, scale: number?): Bird
	local sc = scale or 1
	local model = Instance.new("Model")
	model.Name = kind
	local pieces: { Piece } = {}
	local function add(seg: string, size: Vector3, off: CFrame, color: Color3)
		table.insert(pieces, { part = part(model, size * sc, color), seg = seg, off = CFrame.new(off.Position * sc) * off.Rotation })
	end
	local span
	if kind == "Vulture" then
		local dark, mid, pale = Color3.fromRGB(46, 36, 32), Color3.fromRGB(78, 62, 52), Color3.fromRGB(226, 214, 196)
		local skin = Color3.fromRGB(196, 92, 82)
		add("body", Vector3.new(1.6, 1.1, 3.4), CFrame.new(), mid)
		add("body", Vector3.new(1.2, 0.9, 0.9), CFrame.new(0, 0.25, -1.9), pale)
		add("body", Vector3.new(0.7, 0.7, 0.9), CFrame.new(0, 0.45, -2.6), skin)
		add("body", Vector3.new(0.3, 0.3, 0.5), CFrame.new(0, 0.35, -3.2), Color3.fromRGB(232, 206, 150))
		add("body", Vector3.new(1.8, 0.2, 1.6), CFrame.new(0, 0, 2.2), dark)
		span = 4.2
		for _, s in { -1, 1 } do
			local side = if s < 0 then "L" else "R"
			add("in" .. side, Vector3.new(span, 0.25, 2.2), CFrame.new(s * span / 2, 0, 0), mid)
			add("out" .. side, Vector3.new(span * 0.9, 0.2, 1.7), CFrame.new(s * span * 0.45, 0, 0.1), dark)
			for f = 0, 2 do
				add("out" .. side, Vector3.new(0.5, 0.12, 1.1), CFrame.new(s * (span * 0.9 + 0.15), 0, -0.4 + f * 0.6), dark)
			end
		end
	else
		local body, wing = Color3.fromRGB(120, 92, 66), Color3.fromRGB(84, 64, 48)
		add("body", Vector3.new(0.5, 0.45, 1.1), CFrame.new(), body)
		add("body", Vector3.new(0.35, 0.35, 0.35), CFrame.new(0, 0.12, -0.65), Color3.fromRGB(150, 118, 86))
		add("body", Vector3.new(0.1, 0.1, 0.2), CFrame.new(0, 0.1, -0.9), Color3.fromRGB(230, 190, 90))
		add("body", Vector3.new(0.4, 0.08, 0.5), CFrame.new(0, 0.05, 0.75), wing)
		span = 0.9
		for _, s in { -1, 1 } do
			local side = if s < 0 then "L" else "R"
			add("in" .. side, Vector3.new(span, 0.08, 0.55), CFrame.new(s * span / 2, 0, 0), wing)
			add("out" .. side, Vector3.new(span * 0.8, 0.06, 0.4), CFrame.new(s * span * 0.4, 0, 0.05), wing)
		end
	end
	model.Parent = parent
	return { pieces = pieces, model = model, cf = CFrame.new(), flap = rng:NextNumber(0, 6), rate = if kind == "Vulture" then 2.2 else 14, span = span * sc, sc = sc }
end

local parts: { BasePart } = {}
local cframes: { CFrame } = {}

local function pose(b: Bird, cf: CFrame, lift: number)
	local half = 0.5 * b.sc
	local inner = math.rad(lift)
	local outer = math.rad(lift * 0.6 + 6)
	for _, pc in b.pieces do
		local seg = pc.seg
		local c: CFrame
		if seg == "body" then
			c = cf * pc.off
		else
			local s = if string.sub(seg, -1) == "L" then -1 else 1
			local shoulder = cf * CFrame.new(s * half * 0.6, 0.25 * b.sc, -0.1 * b.sc) * CFrame.Angles(0, 0, s * inner)
			if string.sub(seg, 1, 2) == "in" then
				c = shoulder * pc.off
			else
				c = shoulder * CFrame.new(s * b.span, 0, 0) * CFrame.Angles(0, 0, s * outer) * pc.off
			end
		end
		table.insert(parts, pc.part)
		table.insert(cframes, c)
	end
end

local function daytime(): boolean
	local t = Lighting.ClockTime
	return t > 6.2 and t < 18.8
end

local function spawnFlock(at: Vector3)
	local f = folder
	if not f then
		return
	end
	local ang = rng:NextNumber(0, math.pi * 2)
	local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
	local speed = rng:NextNumber(22, 30)
	local origin = at - dir * 160 + Vector3.new(0, rng:NextNumber(22, 38), 0) + Vector3.new(-dir.Z, 0, dir.X) * rng:NextNumber(-40, 40)
	local flock: Flock = { birds = {}, origin = origin, vel = dir * speed, t = 0, life = 320 / speed }
	for i = 1, rng:NextInteger(5, 9) do
		local b = makeBird("Sparrow", f) :: any
		b.lead = Vector3.new(rng:NextNumber(-6, 6), rng:NextNumber(-2.5, 2.5), i * 1.8 + rng:NextNumber(-1, 1))
		table.insert(flock.birds, b)
	end
	table.insert(flocks, flock)
end

local function step(dt: number)
	local ch = Players.LocalPlayer.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not folder then
		return
	end
	local p = root.Position
	local want = Vector3.new(p.X, 0, p.Z) + root.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * 2
	centre = centre:Lerp(want, math.clamp(dt * 0.25, 0, 1))
	if (centre - want).Magnitude > 400 then
		centre = want
	end
	table.clear(parts)
	table.clear(cframes)
	local day = daytime()
	for _, v in vultures do
		v.ang += v.dir * v.speed / v.r * dt
		v.glide -= dt
		local beat = 0
		if v.glide < 0 then
			v.flap += dt * v.rate * math.pi * 2
			beat = math.sin(v.flap) * 26
			if v.glide < -2.2 then
				v.glide = rng:NextNumber(5, 11)
			end
		end
		local h = v.h + math.sin(v.ang * 0.7) * 6 + (if day then 0 else 400)
		local pos = Vector3.new(centre.X + math.cos(v.ang) * v.r, p.Y + h, centre.Z + math.sin(v.ang) * v.r)
		local tangent = Vector3.new(-math.sin(v.ang), 0, math.cos(v.ang)) * v.dir
		local cf = CFrame.lookAt(pos, pos + tangent) * CFrame.Angles(0, 0, math.rad(-22 * v.dir))
		pose(v, cf, 6 + beat)
	end
	for i = #flocks, 1, -1 do
		local f = flocks[i]
		f.t += dt
		if f.t > f.life then
			for _, b in f.birds do
				b.model:Destroy()
			end
			table.remove(flocks, i)
		else
			local head = f.origin + f.vel * f.t
			local fwd = f.vel.Unit
			local basis = CFrame.lookAt(head, head + fwd)
			for k, b in f.birds do
				b.flap += dt * b.rate * (1 + (k % 3) * 0.07)
				local glide = math.sin(f.t * 1.3 + k) > 0.6
				local lift = if glide then 4 else math.sin(b.flap) * 50
				local bob = math.sin(f.t * 2 + k) * 0.8
				pose(b, basis * CFrame.new(b.lead.X, b.lead.Y + bob, b.lead.Z), lift)
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
	nextCall -= dt
	if nextCall <= 0 then
		nextCall = rng:NextNumber(14, 34)
		local v = vultures[rng:NextInteger(1, math.max(1, #vultures))]
		if v and day then
			Sound.playAt(v.pieces[1].part, "screech", 0.5, 260)
		end
	end
	nextFlock -= dt
	if nextFlock <= 0 then
		nextFlock = rng:NextNumber(25, 55)
		if day and #flocks < 2 then
			spawnFlock(p)
		end
	end
end

function BirdController.start()
	if Workspace:GetAttribute("Mode") ~= "Journey" then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "Birds"
	f.Parent = Workspace
	folder = f
	for i = 1, VULTURES do
		local v = makeBird("Vulture", f, 1.5) :: any
		v.ang = i * math.pi * 2 / VULTURES
		v.r = rng:NextNumber(34, 60)
		v.h = rng:NextNumber(52, 80)
		v.speed = rng:NextNumber(13, 17)
		v.dir = if i % 2 == 0 then -1 else 1
		v.glide = rng:NextNumber(2, 8)
		table.insert(vultures, v)
	end
	RunService.PreRender:Connect(step)
end

BirdController.makeBird = makeBird
return BirdController
