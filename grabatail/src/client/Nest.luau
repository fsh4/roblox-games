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

local Nest = { Reach = 10 }
local FULL, LOOK = 0.62, 0.5
local HOT, HUSH = 12, 60
local LIP, TOP = 1.4, 0.7
local eggs: { Egg } = {
	{ Key = "", Side = 2.52, Size = 0.42, Age = 0, Rock = 0, Shown = "" },
	{ Key = "", Side = -5.46, Size = 0.25, Age = 0, Rock = 0, Shown = "" },
}
local home: CFrame?
local index, slots, scale = 0, 0, FULL
local bases: { [number]: { Part: MeshPart, Slots: number } } = {}
local folder: Folder
local clock, puff, knock, due = 0, 0, 0, 0

local function drop(egg: Egg)
	if egg.Body and egg.Lid then
		Models.give(egg.Key, egg.Body)
		Models.give(egg.Key .. "_Lid", egg.Lid)
	end
	egg.Body, egg.Lid, egg.Key = nil, nil, ""
end

local function lay(place: number, size: number)
	local base = bases[place]
	if base and base.Slots == size then
		return
	end
	local at, k = Layout.nest(place, size)
	local part = if base then base.Part else Models.clone("EggNest", k)
	part.Size = Models.Infos.EggNest.size * k
	part.CFrame = at * Models.offset("EggNest", k)
	part.CanCollide, part.CastShadow = false, false
	part.Parent = folder
	bases[place] = { Part = part, Slots = size }
end

local function build(mine: number, size: number)
	index, slots = mine, size
	local at, k = Layout.nest(mine, size)
	home, scale = at, k / FULL
	for order, egg in eggs do
		local old = egg.Clock and egg.Clock.Parent
		if old and old.Parent then
			old.Parent:Destroy()
		end
		local high = if order == 1 then 4.6 else 3.2
		local gui = Signs.bill(at * Vector3.new(egg.Side * FULL * scale, high * scale + TOP, -LIP), if order == 1 then 3.4 else 3, if order == 1 then 1 else 0.85, 70, folder, 22, 40)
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
	local size = egg.Size * scale * (1 - (1 - grow) ^ 3 * math.cos(grow * 9))
	local heat = if left <= 0 then 1 else math.clamp(1 - left / HOT, 0, 0.8)
	egg.Rock += dt * (3 + heat * 13)
	local tilt = math.sin(egg.Rock) * (0.03 + heat * 0.15)
	local hop = if left <= 0 then math.abs(math.sin(clock * 5)) * 0.5 else 0
	local base = at * CFrame.new(egg.Side * FULL * scale, 0.35 + hop, 0) * CFrame.Angles(tilt * 0.4, math.sin(clock * 0.5) * 0.3, tilt)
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
	return if home then (home * CFrame.new(0, -0.5, -6)).Position else nil
end

function Nest.step(at: Vector3?, dt: number)
	local mine = Pen.mine()
	local open = Intro.on(Store.Profile, "Nest")
	due -= dt
	if due < 0 then
		due = LOOK
		for place = 1, Layout.Count do
			if place ~= mine or open then
				lay(place, Pen.slots(place))
			end
		end
	end
	if mine and open and (mine ~= index or Pen.slots(mine) ~= slots) then
		build(mine, Pen.slots(mine))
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
					Fx.burst("Star", (spot * CFrame.new(egg.Side * FULL * scale, 3, 0)).Position, 10)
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
					Fx.burst("Twinkle", (spot * CFrame.new(egg.Side * FULL * scale, 3, 0)).Position, 4)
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
