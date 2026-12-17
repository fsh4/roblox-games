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

local VULTURES = 4
local rng = Random.new()
local folder: Folder? = nil
local vultures: { Vulture } = {}
local nextCall = 12
local Sound = require(script.Parent:WaitForChild("SoundController"))
local Journey = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Journey"))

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

local function poseInto(b: Bird, cf: CFrame, lift: number, outParts: { BasePart }, outCFrames: { CFrame })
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
		table.insert(outParts, pc.part)
		table.insert(outCFrames, c)
	end
end

local function pose(b: Bird, cf: CFrame, lift: number)
	poseInto(b, cf, lift, parts, cframes)
end

local function daytime(): boolean
	local t = Lighting.ClockTime
	return t > 6.2 and t < 18.8
end

-- thermals: fixed spots in the world, a few km apart, well off the road; vultures circle there and nowhere else
type Thermal = { pos: Vector3, n: number }
local thermals: { Thermal } = {}
local active: { [Vulture]: Thermal } = {}
local assignT = 0

local function buildThermals(seed: number)
	local sp = Journey.spine(seed)
	local r = Journey.rng(seed * 13 + 5)
	local s = 900 + r() * 900
	while s < sp.length - 300 do
		local side = if r() < 0.5 then -1 else 1
		local pos = Journey.at(sp, s, side * (140 + r() * 180))
		table.insert(thermals, { pos = Vector3.new(pos.X, 0, pos.Z), n = if r() < 0.4 then 2 else 1 })
		s += 1500 + r() * 1800
	end
end

local function assign(p: Vector3)
	local near: { { th: Thermal, d: number } } = {}
	for _, th in thermals do
		local d = Vector3.new(th.pos.X - p.X, 0, th.pos.Z - p.Z).Magnitude
		if d < 900 then
			table.insert(near, { th = th, d = d })
		end
	end
	table.sort(near, function(a: { th: Thermal, d: number }, b: { th: Thermal, d: number }): boolean
		return a.d < b.d
	end)
	local want: { Thermal } = {}
	for i = 1, math.min(2, #near) do
		for _ = 1, near[i].th.n do
			table.insert(want, near[i].th)
		end
	end
	local k = 1
	for _, v in vultures do
		local th = want[k]
		k += 1
		if active[v] ~= th then
			active[v] = th
			v.ang = rng:NextNumber(0, math.pi * 2)
		end
		v.model.Parent = if th then folder else nil
	end
end

local function step(dt: number)
	local ch = Players.LocalPlayer.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not folder then
		return
	end
	local p = root.Position
	assignT -= dt
	if assignT <= 0 then
		assignT = 1
		assign(p)
	end
	table.clear(parts)
	table.clear(cframes)
	local day = daytime()
	for _, v in vultures do
		local th = active[v]
		if not th or not day then
			continue
		end
		v.ang += v.dir * v.speed / v.r * dt
		v.glide -= dt
		local beat = 0
		if v.glide < 0 then
			v.flap += dt * v.rate * math.pi * 2
			beat = math.sin(v.flap) * 24
			if v.glide < -2.4 then
				v.glide = rng:NextNumber(8, 16)
			end
		end
		local h = v.h + math.sin(v.ang * 0.7) * 8
		local pos = Vector3.new(th.pos.X + math.cos(v.ang) * v.r, h, th.pos.Z + math.sin(v.ang) * v.r)
		local tangent = Vector3.new(-math.sin(v.ang), 0, math.cos(v.ang)) * v.dir
		local cf = CFrame.lookAt(pos, pos + tangent) * CFrame.Angles(0, 0, math.rad(-20 * v.dir))
		pose(v, cf, 5 + beat)
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
	nextCall -= dt
	if nextCall <= 0 then
		nextCall = rng:NextNumber(60, 130)
		for v, th in active do
			if th and day and (v.pieces[1].part.Position - p).Magnitude < 420 then
				Sound.playAt(v.pieces[1].part, "screech", 0.25, 460)
				break
			end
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
		v.r = rng:NextNumber(40, 75)
		v.h = rng:NextNumber(110, 160)
		v.speed = rng:NextNumber(15, 20)
		v.dir = if i % 2 == 0 then -1 else 1
		v.glide = rng:NextNumber(2, 8)
		v.ang = 0
		v.model.Parent = nil
		table.insert(vultures, v)
	end
	task.spawn(function()
		local seed = tonumber(Workspace:GetAttribute("JourneySeed"))
		while not seed do
			Workspace:GetAttributeChangedSignal("JourneySeed"):Wait()
			seed = tonumber(Workspace:GetAttribute("JourneySeed"))
		end
		buildThermals(seed :: number)
		RunService.PreRender:Connect(step)
	end)
end

BirdController.makeBird = makeBird
BirdController.poseInto = poseInto
BirdController.thermals = thermals
BirdController.buildThermals = buildThermals
return BirdController
