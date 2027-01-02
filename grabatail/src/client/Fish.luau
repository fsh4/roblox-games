--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.Data.World) :: any
local Util = require(Shared.Util)
local Fx = require(script.Parent.Fx)
local Mover = require(script.Parent.Mover)
local Audio = require(script.Parent.Sound)

local Fish = {}
local me = Players.LocalPlayer
local NEAR, REACH, HEARD = 40, 26, 34
local LONG, HIGH, SPAN = 1.15, 3.6, 5.5
local WATER = -0.7
local AWAY = CFrame.new(0, -80, 0)
local COATS = { { "ff8a2b", "ffb65c" }, { "ff6f91", "ffb0c4" }, { "ffcf33", "fff0a0" } }
local rng = Random.new()

type Bit = { Part: Part, At: CFrame, Tail: boolean, Tone: number }
local bits: { Bit } = {}
local target: Part
local left, wait = 0, 4
local from, way = Vector3.zero, 1
local cheer, spun = false, 0
local lilies: { Vector3 } = {}

local function bit(parent: Instance, size: Vector3, at: Vector3, tone: number, tail: boolean?)
	local part = Instance.new("Part")
	part.Name = "Fin"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Material = Enum.Material.SmoothPlastic
	part.Size = size
	part.Color = Util.hex(if tone == 3 then "ffffff" else "1d1640")
	part.CFrame = AWAY
	part.Parent = parent
	table.insert(bits, { Part = part, At = CFrame.new(at), Tail = tail == true, Tone = tone })
end

local function yahoo()
	if left <= 0 or cheer then
		return
	end
	cheer = true
	Audio.at("Yahoo", target.CFrame.Position, HEARD, 1, rng:NextNumber(0.96, 1.12))
end

function Fish.start(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Fish"
	bit(folder, Vector3.new(0.5, 0.72, 1.1), Vector3.zero, 1)
	bit(folder, Vector3.new(0.42, 0.54, 0.34), Vector3.new(0, -0.02, -0.7), 1)
	bit(folder, Vector3.new(0.4, 0.2, 1), Vector3.new(0, -0.42, -0.06), 2)
	bit(folder, Vector3.new(0.14, 0.26, 0.5), Vector3.new(0, 0.46, 0.06), 2)
	bit(folder, Vector3.new(0.24, 0.36, 0.34), Vector3.new(0, 0, 0.7), 1, true)
	bit(folder, Vector3.new(0.13, 0.84, 0.36), Vector3.new(0, 0, 1.02), 2, true)
	for _, side in { -1, 1 } do
		bit(folder, Vector3.new(0.3, 0.1, 0.3), Vector3.new(side * 0.36, -0.2, -0.12), 2)
		bit(folder, Vector3.new(0.06, 0.24, 0.24), Vector3.new(side * 0.23, 0.08, -0.66), 3)
		bit(folder, Vector3.new(0.06, 0.14, 0.14), Vector3.new(side * 0.25, 0.08, -0.7), 4)
	end
	target = Instance.new("Part")
	target.Name = "Target"
	target.Anchored = true
	target.CanCollide, target.CanTouch, target.CastShadow = false, false, false
	target.Transparency = 1
	target.Size = Vector3.one * 4
	target.CFrame = AWAY
	target.Parent = folder
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = REACH
	click.Parent = target
	click.MouseClick:Connect(yahoo)
	for _, row in Data.Hub.props do
		if row[1] == "Lily" then
			table.insert(lilies, Vector3.new(row[2], 0, row[4]))
		end
	end
	folder.Parent = parent
end

local function spot(at: Vector3): Vector3?
	local creek, basin = Data.Hub.creek, Data.Hub.basin
	local x = at.X + rng:NextNumber(5, 15) * (if rng:NextNumber() < 0.5 then -1 else 1)
	way = if x > at.X then -1 else 1
	local middle = x + way * SPAN / 2
	if math.abs(middle) > creek.w - 12 or math.abs(middle - basin.x) < basin.w / 2 + 4 then
		return nil
	end
	local place = Vector3.new(x, WATER, creek.z + rng:NextNumber(-1.8, 0.6))
	for _, lily in lilies do
		if math.abs(lily.X - middle) < 7 then
			return nil
		end
	end
	return place
end

local function plop(at: Vector3)
	Fx.burst("Drip", at + Vector3.new(0, 0.3, 0), 7)
	Audio.at("Pop", at, HEARD, 0.3, rng:NextNumber(0.62, 0.74))
end

local function hide()
	for _, item in bits do
		Mover.put(item.Part, AWAY)
	end
	Mover.put(target, AWAY)
end

local function begin(at: Vector3)
	from, left, cheer, spun = at, LONG, false, 0
	local coat = COATS[rng:NextInteger(1, #COATS)]
	for _, item in bits do
		if item.Tone <= 2 then
			item.Part.Color = Util.hex(coat[item.Tone])
		end
	end
	plop(at)
end

function Fish.step(dt: number)
	if left > 0 then
		left -= dt
		if left <= 0 then
			hide()
			plop(from + Vector3.new(way * SPAN, 0, 0))
			return
		end
		local k = 1 - left / LONG
		local here = from + Vector3.new(way * SPAN * k, 4 * HIGH * k * (1 - k) - 0.5, 0)
		local slope = Vector3.new(way * SPAN, 4 * HIGH * (1 - 2 * k), 0)
		if cheer then
			spun = math.min(1, spun + dt / 0.45)
		end
		local pose = CFrame.lookAlong(here, slope, Vector3.yAxis) * CFrame.Angles(0, 0, spun * math.pi * 2)
		local wag = CFrame.new(0, 0, 0.55) * CFrame.Angles(0, math.sin(k * 34) * 0.5, 0) * CFrame.new(0, 0, -0.55)
		for _, item in bits do
			Mover.put(item.Part, pose * (if item.Tail then wag else CFrame.identity) * item.At)
		end
		Mover.put(target, CFrame.new(here))
		return
	end
	wait -= dt
	if wait > 0 then
		return
	end
	local body = if me.Character then me.Character.PrimaryPart else nil
	local creek = Data.Hub.creek
	if not body or math.abs(body.CFrame.Position.Z - creek.z) > NEAR then
		wait = 1
		return
	end
	local at = spot(body.CFrame.Position)
	if at then
		wait = rng:NextNumber(7, 15)
		begin(at)
	else
		wait = 0.3
	end
end

return Fish
