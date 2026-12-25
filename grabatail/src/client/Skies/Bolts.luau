--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Util = require(ReplicatedStorage:WaitForChild("Shared").Util)
local Fx = require(script.Parent.Parent.Fx)
local Mover = require(script.Parent.Parent.Mover)

type Bolt = { Parts: { Part }, T: number }

local Bolts = {}
local JOINTS, HIGH, LIFE = 8, 250, 0.42
local away = CFrame.new(0, -4000, 0)
local bolts: { Bolt } = {}
local folder = Instance.new("Folder")
folder.Name = "Bolts"
folder.Parent = Workspace

local function bar(color: string, clear: number): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Material = Enum.Material.Neon
	part.Color = Util.hex(color)
	part.Transparency = clear
	part.CFrame = away
	part.Parent = folder
	return part
end

local function lay(part: Part, a: Vector3, b: Vector3, wide: number)
	part.Size = Vector3.new(wide, wide, (b - a).Magnitude + wide * 0.6)
	part.CFrame = CFrame.lookAt((a + b) / 2, b)
end

function Bolts.strike(at: Vector3)
	local bolt: Bolt?
	for _, old in bolts do
		if old.T >= LIFE then
			bolt = old
			break
		end
	end
	if not bolt then
		if #bolts >= 2 then
			return
		end
		local parts = {}
		for index = 1, JOINTS + 3 do
			parts[index * 2 - 1] = bar("ffffff", 0)
			parts[index * 2] = bar("8fb8ff", 0.62)
		end
		local made: Bolt = { Parts = parts, T = 0 }
		table.insert(bolts, made)
		bolt = made
	end
	local live = bolt :: Bolt
	live.T = 0
	local from = at + Vector3.new(math.random(-50, 50), HIGH, math.random(-50, 50))
	local last = from
	local fork = math.random(3, 5)
	for index = 1, JOINTS do
		local k = index / JOINTS
		local jag = if index == JOINTS then Vector3.zero else Vector3.new(math.random(-17, 17), math.random(-6, 6), math.random(-17, 17))
		local spot = from:Lerp(at, k) + jag
		lay(live.Parts[index * 2 - 1], last, spot, 2.2 - k * 0.8)
		lay(live.Parts[index * 2], last, spot, 5.4 - k * 1.6)
		if index == fork then
			local tip = spot
			local way = Vector3.new(math.random(-30, 30), -22, math.random(-30, 30))
			for arm = 1, 3 do
				local slot = JOINTS + arm
				local goal = tip + way * (1 - arm * 0.18) + Vector3.new(math.random(-9, 9), 0, math.random(-9, 9))
				lay(live.Parts[slot * 2 - 1], tip, goal, 1.5 - arm * 0.3)
				lay(live.Parts[slot * 2], tip, goal, 3.6 - arm * 0.7)
				tip = goal
			end
		end
		last = spot
	end
	local low = at + Vector3.new(0, 2, 0)
	Fx.burst("Flare", low, 1, "cfe2ff")
	Fx.burst("Spark", low, 16, "dfeaff")
	Fx.burst("Ember", low, 8, "9fc4ff")
	Fx.burst("Smoke", low, 3, "a8b4c8")
end

function Bolts.step(dt: number)
	for _, bolt in bolts do
		if bolt.T < LIFE then
			bolt.T += dt
			local k = bolt.T / LIFE
			local clear = if k < 0.3 then 0 else (k - 0.3) / 0.7
			if bolt.T >= LIFE then
				for _, part in bolt.Parts do
					Mover.put(part, away)
				end
				continue
			end
			for index, part in bolt.Parts do
				part.Transparency = if index % 2 == 1 then clear else 0.62 + clear * 0.38
			end
		end
	end
end

function Bolts.clear()
	for _, bolt in bolts do
		bolt.T = LIFE
		for _, part in bolt.Parts do
			part.CFrame = away
		end
	end
end

return Bolts
