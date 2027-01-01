--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Road = require(Shared.Road)
local World = require(Shared.Data.World)
local Cosmos = require(script.Parent.Parent.Cosmos)
local Audio = require(script.Parent.Parent.Sound)
local Low = require(script.Parent.Parent.Low)
local Models = require(script.Parent.Parent.Models)
local Mover = require(script.Parent.Parent.Mover)

type Ball = { Panel: Cosmos.Panel, At: Vector3, Size: number, Age: number, Life: number }

local Suds = {}
local PILES, BALLS, GAP, WALK = 14, 7, 44, 33
local GROW = 1.2
local away = CFrame.new(0, -4000, 0)
local folder = Instance.new("Folder")
folder.Name = "Suds"
folder.Parent = Workspace
local piles: { { Part: MeshPart, Name: string } } = {}
local balls: { Ball } = {}
local clock, up = 0, 0

local function pile(index: number)
	local row = piles[index]
	if not row then
		local name = if index % 2 == 0 then "FoamA" else "FoamB"
		row = { Part = Models.clone(name, 1), Name = name }
		row.Part.Anchored = true
		row.Part.CanCollide, row.Part.CanTouch, row.Part.CanQuery, row.Part.CastShadow = false, false, false, false
		row.Part.CFrame = away
		row.Part.Parent = folder
		piles[index] = row
	end
	return row
end

local function foam(road: Road.Road?, s: number)
	local first = math.floor((s - 40) / GAP)
	for index = 1, PILES do
		local row = pile(index)
		local at: CFrame?, scale = nil, 1
		if road then
			local slot = first + (index - first) % PILES
			local side = if slot % 2 == 0 then 1 else -1
			scale = 1.15 + (slot * 0.618) % 1 * 0.7
			at = road:frame(slot * GAP, side * (WALK + (slot * 0.37) % 1 * 4), 0.8) * CFrame.Angles(0, slot * 2.4, 0)
		else
			local spots = World.Hub.craters
			local spot = spots[(index * 7) % #spots + 1]
			scale = 0.9 + (index * 0.618) % 1 * 0.5
			at = CFrame.new(spot) * CFrame.Angles(0, index * 2.4, 0)
		end
		if at then
			local info = Models.Infos[row.Name]
			local swell = scale * up * (1 + math.sin(clock * 1.6 + index) * 0.03)
			row.Part.Size = info.size * math.max(swell, 0.01)
			Mover.put(row.Part, at * CFrame.new(info.centre * swell))
		end
	end
end

local function float(road: Road.Road?, s: number, eye: CFrame, dt: number)
	for index = 1, if Low.On then 3 else BALLS do
		local ball = balls[index]
		if not ball then
			ball = { Panel = Cosmos.panel("Soap", Enum.NormalId.Front), At = Vector3.zero, Size = 1, Age = 0, Life = 0 }
			balls[index] = ball
		end
		ball.Age += dt
		if ball.Age >= ball.Life then
			if ball.Life > 0 and up > 0.9 and index % 3 == 0 then
				Audio.at("Pop", ball.At, 240, 0.4, 0.75 + math.random() * 0.2)
			end
			local side = if math.random() < 0.5 then -1 else 1
			ball.Age, ball.Life, ball.Size = 0, 5 + math.random() * 4, 9 + math.random() * 11
			ball.At = if road then road:point(s + math.random(110, 330), side * math.random(46, 92), 2) else eye.Position * Vector3.new(1, 0, 1) + CFrame.Angles(0, math.random() * math.pi * 2, 0).LookVector * math.random(60, 130) + Vector3.new(0, 4, 0)
		end
		ball.At += Vector3.new(math.sin(clock * 0.8 + index) * 1.6, 5.5, 0) * dt
		local left = ball.Life - ball.Age
		local swell = math.min(ball.Age / GROW, 1) * (if left < 0.12 then 1 + (0.12 - left) * 3 else 1)
		local fade = math.min(left / 0.12, 1) * up
		Cosmos.show(ball.Panel, if fade > 0.02 then CFrame.lookAt(ball.At, eye.Position) else nil, ball.Size * math.max(swell, 0.05), 1 - fade * 0.95)
	end
end

function Suds.step(dt: number, on: boolean, eye: CFrame, road: Road.Road?, s: number)
	local was = up
	up = math.clamp(up + (if on then dt / 1.4 else -dt / 0.8), 0, 1)
	if up > 0 then
		clock += dt
		foam(road, s)
		float(road, s, eye, dt)
	elseif was > 0 then
		for _, row in piles do
			Mover.put(row.Part, away)
		end
		for _, ball in balls do
			ball.Life = 0
			Cosmos.show(ball.Panel, nil, 1, 1)
		end
	end
end

return Suds
