--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Pens)
local Intro = require(Shared.Intro)
local Eggs = require(script.Parent.UI.Eggs)
local Theme = require(script.Parent.UI.Theme)
local Fx = require(script.Parent.Fx)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Pen = require(script.Parent.Pen)
local Signs = require(script.Parent.Signs)
local Audio = require(script.Parent.Sound)
local Store = require(script.Parent.Store)

type Egg = { Key: string, Body: MeshPart?, Lid: MeshPart?, Side: number, Size: number, Age: number, Rock: number, Clock: TextLabel?, Shown: string }

local Nest = { Reach = 9 }
local SPOT, SCALE = CFrame.new(12.4, 0, -6.4), 0.62
local HOT, HUSH = 12, 60
local eggs: { Egg } = {
	{ Key = "", Side = 6 * 0.42 * SCALE, Size = 0.42, Age = 0, Rock = 0, Shown = "" },
	{ Key = "", Side = -13 * 0.42 * SCALE, Size = 0.25, Age = 0, Rock = 0, Shown = "" },
}
local home: CFrame?
local index = 0
local floor: MeshPart?
local folder: Folder
local clock, puff, knock = 0, 0, 0

local function drop(egg: Egg)
	if egg.Body and egg.Lid then
		Models.give(egg.Key, egg.Body)
		Models.give(egg.Key .. "_Lid", egg.Lid)
	end
	egg.Body, egg.Lid, egg.Key = nil, nil, ""
end

local function build(mine: number)
	index = mine
	local at = Layout.at(mine) * SPOT
	home = at
	local base = floor or Models.clone("EggNest", SCALE)
	base.CFrame = at * Models.offset("EggNest", SCALE)
	base.CanCollide = false
	base.Parent = folder
	floor = base
	for order, egg in eggs do
		local old = egg.Clock and egg.Clock.Parent
		if old and old.Parent then
			old.Parent:Destroy()
		end
		local gui = Signs.bill(at * Vector3.new(egg.Side, if order == 1 then 7.6 else 5.1, 0), if order == 1 then 3.4 else 3, if order == 1 then 1 else 0.85, 70, folder, 22, 40)
		egg.Clock = Signs.line(gui, 0, 1, Theme.White)
		egg.Shown = ""
	end
end

local function want(order: number): (string, number?)
	local profile = Store.Profile
	if not profile or not profile.Egg then
		return "", nil
	end
	if order == 1 then
		local left = Eggs.left()
		return if left then profile.Egg.Key else "", left
	end
	local left = Eggs.dream()
	return if left then "EggDream" else "", left
end

local function pose(egg: Egg, at: CFrame, left: number, dt: number)
	egg.Age += dt
	local grow = math.min(egg.Age / 0.45, 1)
	local size = egg.Size * (1 - (1 - grow) ^ 3 * math.cos(grow * 9))
	local heat = if left <= 0 then 1 else math.clamp(1 - left / HOT, 0, 0.8)
	egg.Rock += dt * (3 + heat * 13)
	local tilt = math.sin(egg.Rock) * (0.03 + heat * 0.15)
	local hop = if left <= 0 then math.abs(math.sin(clock * 5)) * 0.5 else 0
	local base = at * CFrame.new(egg.Side, 0.35 + hop, 0) * CFrame.Angles(tilt * 0.4, math.sin(clock * 0.5) * 0.3, tilt)
	local body, lid = egg.Body :: MeshPart, egg.Lid :: MeshPart
	body.Size = Models.Infos[egg.Key].size * size
	lid.Size = Models.Infos[egg.Key .. "_Lid"].size * size
	Mover.put(body, base * Models.offset(egg.Key, size))
	Mover.put(lid, base * Models.offset(egg.Key .. "_Lid", size))
end

function Nest.far(at: Vector3): number
	return if home then ((home.Position - at) * Vector3.new(1, 0, 1)).Magnitude else math.huge
end

function Nest.goal(): Vector3?
	return if home then (home * CFrame.new(0, 0, -5)).Position else nil
end

function Nest.step(at: Vector3?, dt: number)
	local mine = Pen.mine()
	if mine and mine ~= index and Intro.on(Store.Profile, "Nest") then
		build(mine)
	end
	local spot = home
	if not spot then
		return
	end
	clock += dt
	puff -= dt
	knock -= dt
	local far = if at then Nest.far(at) else math.huge
	for order, egg in eggs do
		local key, left = want(order)
		if key ~= egg.Key then
			drop(egg)
			if key ~= "" then
				egg.Key, egg.Age = key, 0
				egg.Body, egg.Lid = Models.take(key, folder), Models.take(key .. "_Lid", folder)
				if far < HUSH then
					Fx.burst("Star", (spot * CFrame.new(egg.Side, 3, 0)).Position, 10)
					Audio.play("Put", 1.2)
				end
			end
		end
		local text = if not left or key == "" then "" elseif left <= 0 then "Hatch!" else Eggs.clock(left)
		if text ~= egg.Shown and egg.Clock then
			egg.Shown = text
			egg.Clock.Text = text
			egg.Clock.TextColor3 = if left and left <= 0 then Theme.Cash else Theme.White
		end
		if key ~= "" and left then
			pose(egg, spot, left, dt)
			if left <= 0 and far < HUSH then
				if puff <= 0 then
					Fx.burst("Twinkle", (spot * CFrame.new(egg.Side, 3, 0)).Position, 4)
				end
				if knock <= 0 and far < 30 then
					Audio.play("Knock", 1.5, 0.35)
				end
			end
		end
	end
	puff = if puff <= 0 then 0.5 else puff
	knock = if knock <= 0 then 1.4 else knock
end

function Nest.start(parent: Folder)
	folder = parent
end

return Nest
