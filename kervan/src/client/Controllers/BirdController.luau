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
type Vulture = Bird & { ang: number, r: number, h: number, speed: number, dir: number, glide: number, at: Vector3? }
type Flock = { birds: { Bird & { lead: Vector3 } }, origin: Vector3, vel: Vector3, t: number, life: number }

local VULTURES = 4
local NEAR, FAR = 170, 520
local rng = Random.new()
local folder: Folder? = nil
local vultures: { Vulture } = {}
local flocks: { Flock } = {}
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
		local dark, mid, pale = Color3.fromRGB(38, 30, 27), Color3.fromRGB(70, 56, 47), Color3.fromRGB(214, 200, 182)
		local skin, beak = Color3.fromRGB(184, 96, 84), Color3.fromRGB(224, 200, 150)
		add("body", Vector3.new(1.7, 1.15, 3.2), CFrame.new(), mid)
		add("body", Vector3.new(1.3, 0.8, 1.6), CFrame.new(0, -0.25, -0.6), dark)
		add("body", Vector3.new(1.5, 0.75, 0.8), CFrame.new(0, 0.3, -1.7), pale)
		add("body", Vector3.new(0.5, 0.5, 1.0), CFrame.new(0, 0.45, -2.4) * CFrame.Angles(math.rad(-12), 0, 0), skin)
		add("body", Vector3.new(0.6, 0.55, 0.6), CFrame.new(0, 0.6, -3.0), skin)
		add("body", Vector3.new(0.26, 0.3, 0.45), CFrame.new(0, 0.5, -3.45) * CFrame.Angles(math.rad(18), 0, 0), beak)
		add("body", Vector3.new(0.55, 0.25, 0.5), CFrame.new(0, -0.6, 0.7), skin)
		add("body", Vector3.new(1.4, 0.16, 1.2), CFrame.new(0, 0.05, 2.0), dark)
		add("body", Vector3.new(1.9, 0.12, 0.9), CFrame.new(0, 0.05, 2.7), dark)
		span = 4.6
		for _, s in { -1, 1 } do
			local side = if s < 0 then "L" else "R"
			add("in" .. side, Vector3.new(span, 0.28, 2.4), CFrame.new(s * span / 2, 0, 0.05), mid)
			add("in" .. side, Vector3.new(span * 0.95, 0.3, 0.7), CFrame.new(s * span / 2, 0.05, -0.85), dark)
			add("out" .. side, Vector3.new(span * 0.85, 0.22, 2.0), CFrame.new(s * span * 0.42, 0, 0.15), dark)
			add("out" .. side, Vector3.new(span * 0.7, 0.24, 0.55), CFrame.new(s * span * 0.36, 0.04, -0.75), mid)
			for f = 0, 4 do
				local len = 1.4 - math.abs(f - 2) * 0.12
				add("out" .. side, Vector3.new(len, 0.1, 0.32), CFrame.new(s * (span * 0.85 + len / 2 - 0.1), 0, -0.6 + f * 0.42) * CFrame.Angles(0, s * math.rad((f - 2) * 7), 0), dark)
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
	local off = rng:NextNumber(90, 220) * (if rng:NextNumber() < 0.5 then -1 else 1)
	local origin = at - dir * 260 + Vector3.new(0, rng:NextNumber(40, 70), 0) + Vector3.new(-dir.Z, 0, dir.X) * off
	local flock: Flock = { birds = {}, origin = origin, vel = dir * speed, t = 0, life = 520 / speed }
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
	local vel = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local ahead = if vel.Magnitude > 3 then vel.Unit else (Workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	table.clear(parts)
	table.clear(cframes)
	local day = daytime()
	for _, v in vultures do
		local at = v.at
		local flat = if at then Vector3.new(at.X - p.X, 0, at.Z - p.Z).Magnitude else math.huge
		if not at or flat > FAR * 1.6 or flat < 60 then
			local side = Vector3.new(-ahead.Z, 0, ahead.X) * rng:NextNumber(-1, 1)
			local dir = (ahead + side).Unit
			at = Vector3.new(p.X, 0, p.Z) + dir * rng:NextNumber(NEAR, FAR)
			v.at = at
		end
		local c = at :: Vector3
		v.ang += v.dir * v.speed / v.r * dt
		v.glide -= dt
		local beat = 0
		if v.glide < 0 then
			v.flap += dt * v.rate * math.pi * 2
			beat = math.sin(v.flap) * 24
			if v.glide < -2.4 then
				v.glide = rng:NextNumber(7, 14)
			end
		end
		local h = v.h + math.sin(v.ang * 0.7) * 8 + (if day then 0 else 600)
		local pos = Vector3.new(c.X + math.cos(v.ang) * v.r, p.Y + h, c.Z + math.sin(v.ang) * v.r)
		local tangent = Vector3.new(-math.sin(v.ang), 0, math.cos(v.ang)) * v.dir
		local cf = CFrame.lookAt(pos, pos + tangent) * CFrame.Angles(0, 0, math.rad(-20 * v.dir))
		pose(v, cf, 5 + beat)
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
		nextCall = rng:NextNumber(55, 120)
		local v = vultures[rng:NextInteger(1, math.max(1, #vultures))]
		if v and day and v.at and (v.pieces[1].part.Position - p).Magnitude < 380 then
			Sound.playAt(v.pieces[1].part, "screech", 0.28, 420)
		end
	end
	nextFlock -= dt
	if nextFlock <= 0 then
		nextFlock = rng:NextNumber(45, 90)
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
		local v = makeBird("Vulture", f, 2.2) :: any
		v.ang = i * math.pi * 2 / VULTURES
		v.r = rng:NextNumber(45, 85)
		v.h = rng:NextNumber(90, 150)
		v.speed = rng:NextNumber(15, 20)
		v.dir = if i % 2 == 0 then -1 else 1
		v.glide = rng:NextNumber(2, 8)
		table.insert(vultures, v)
	end
	RunService.PreRender:Connect(step)
end

BirdController.makeBird = makeBird
return BirdController
