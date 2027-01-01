--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Stampede = require(ReplicatedStorage:WaitForChild("Shared").Stampede)
local Cosmos = require(script.Parent.Parent.Cosmos)
local Audio = require(script.Parent.Parent.Sound)
local Low = require(script.Parent.Parent.Low)
local Models = require(script.Parent.Parent.Models)
local Mover = require(script.Parent.Parent.Mover)

type Extra = { Name: string, Scale: number, Part: MeshPart? }
type Idol = { Model: string, Scale: number, Glow: Color3, Halo: number, Move: string, Extra: { Extra }, Part: MeshPart?, Up: number }

local Idols = {}
local FAR = 300
local BATH = Vector3.new(-0.12, 0.1, -1).Unit
local HUB, ROAD = Vector3.new(-0.02, 0.44, 1).Unit, Vector3.new(-0.42, 0.34, -1).Unit
local away = CFrame.new(0, -4000, 0)
local LIST: { [number]: Idol } = {
	[14] = { Model = "SkyDuo", Scale = 2.1, Glow = Color3.fromRGB(214, 200, 255), Halo = 290, Move = "Spin", Extra = { { Name = "KoiYin", Scale = 2.4 }, { Name = "KoiYang", Scale = 2.4 } }, Up = 0 },
	[15] = { Model = "SkyPower", Scale = 2.7, Glow = Color3.fromRGB(255, 196, 84), Halo = 260, Move = "Lift", Extra = {}, Up = 0 },
	[17] = { Model = "SkyDuck", Scale = 2.5, Glow = Color3.fromRGB(255, 244, 252), Halo = 280, Move = "Bob", Extra = {}, Up = 0 },
	[16] = { Model = "SkyMoon", Scale = 2.5, Glow = Color3.fromRGB(255, 232, 170), Halo = 260, Move = "Rock", Extra = {}, Up = 0 },
}
local halo: Cosmos.Panel = nil :: any
local zeds: { Cosmos.Panel } = {}
local clock, hop, rest = 0, 1, 3
local folder = Instance.new("Folder")
folder.Name = "Idols"
folder.Parent = Workspace

local function make(name: string, scale: number): MeshPart
	local part = Models.clone(name, scale)
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.CFrame = away
	part.Parent = folder
	return part
end

local function put(part: MeshPart, name: string, at: CFrame, scale: number)
	local info = Models.Infos[name]
	part.Size = info.size * scale
	Mover.put(part, at * CFrame.new(info.centre * scale))
end

local function swim(idol: Idol, face: CFrame, k: number)
	local reach = 27 * 1.1 * idol.Scale * 1.25
	for index, row in idol.Extra do
		if Low.On and row.Part then
			Mover.put(row.Part, away)
		elseif not Low.On then
			local fish = row.Part or make(row.Name, row.Scale)
			row.Part = fish
			local angle = -clock * 0.42 + index * math.pi
			local ring = face * CFrame.new(math.cos(angle) * reach, math.sin(angle) * reach, -12)
			put(fish, row.Name, ring * CFrame.Angles(0, 0, angle) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, math.sin(clock * 3 + index) * 0.16, 0), row.Scale * k)
		end
	end
end

local function doze(face: CFrame, k: number)
	for index = 1, 3 do
		local panel = zeds[index] or Cosmos.panel("Zed", Enum.NormalId.Front)
		zeds[index] = panel
		local t = (clock * 0.22 + index / 3) % 1
		local fade = math.min(t * 5, (1 - t) * 2.4, 1) * k
		Cosmos.show(panel, if fade > 0.02 then face * CFrame.new(-44 - t * 34 - math.sin(t * 7) * 6, 2 + t * 74, -14) * CFrame.Angles(0, 0, math.sin(t * 6) * 0.2) else nil, 15 + t * 18, 1 - fade * 0.9)
	end
end

local function bounce(dt: number): number
	hop = math.min(hop + dt / 0.9, 1)
	rest -= dt
	if rest <= 0 then
		rest, hop = 7 + math.random() * 5, 0
		Audio.play("Duck", 0.86 + math.random() * 0.12)
	end
	return math.sin(hop * math.pi)
end

function Idols.step(dt: number, kind: number, eye: Vector3, way: Vector3)
	clock += dt
	local lit = false
	local road = way.Z <= 0
	way = if not road then HUB elseif kind == Stampede.Bath then BATH else ROAD
	for index, idol in LIST do
		local was = idol.Up
		idol.Up = math.clamp(was + (if index == kind then dt / 1.6 else -dt / 0.9), 0, 1)
		if idol.Up > 0 then
			local part = idol.Part or make(idol.Model, idol.Scale)
			idol.Part = part
			local k = 1 - (1 - idol.Up) ^ 3
			local at = eye + way * FAR + Vector3.new(0, math.sin(clock * 0.8) * 5 - (1 - k) * 160, 0)
			local face = CFrame.lookAt(at, eye)
			local turn = if idol.Move == "Spin" then CFrame.Angles(0, 0, clock * 0.3) elseif idol.Move == "Rock" then CFrame.Angles(0, 0, math.sin(clock * 0.9) * 0.07) else CFrame.Angles(0, math.sin(clock * 0.6) * 0.55, 0) * CFrame.Angles(0, 0, 0.3 + math.sin(clock * 1.7) * 0.06)
			if idol.Move == "Bob" then
				local jump = bounce(dt)
				face *= CFrame.new(0, jump * 26 - (if road then 6 else 22), 0)
				turn = CFrame.Angles(0, math.sin(clock * 0.35) * 0.75 + jump * 0.5, 0) * CFrame.Angles(math.sin(clock * 1.1) * 0.05, 0, math.sin(clock * 1.4) * 0.1)
			end
			put(part, idol.Model, face * turn, idol.Scale * k * (if road and idol.Move == "Bob" then 0.5 else 1))
			halo = halo or Cosmos.panel("Burst", Enum.NormalId.Front)
			Cosmos.show(halo, face * CFrame.new(0, 0, 40) * CFrame.Angles(0, 0, clock * 0.04), idol.Halo * k, 0.4, idol.Glow)
			lit = true
			if idol.Move == "Spin" then
				swim(idol, face, k)
			elseif idol.Move == "Rock" then
				doze(face, k)
			end
		elseif was > 0 then
			if idol.Part then
				Mover.put(idol.Part, away)
			end
			for _, row in idol.Extra do
				if row.Part then
					Mover.put(row.Part, away)
				end
			end
			if idol.Move == "Rock" then
				doze(CFrame.identity, 0)
			end
		end
	end
	if halo and not lit then
		Cosmos.show(halo, nil, 1, 1)
	end
end

return Idols
