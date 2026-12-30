--!strict
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Road = require(Shared.Road)
local Intro = require(Shared.Intro)
local Stampede = require(Shared.Stampede)
local Util = require(Shared.Util)
local World = require(Shared.Data.World)
local Worlds = require(Shared.Worlds)
local Assets = require(script.Parent.Assets)
local Audio = require(script.Parent.Sound)
local Cosmos = require(script.Parent.Cosmos)
local Crate = require(script.Parent.Crate)
local Fx = require(script.Parent.Fx)
local Guard = require(script.Parent.Guard)
local Input = require(script.Parent.Input)
local Run = require(script.Parent.Run)
local Sky = require(script.Parent.Sky)
local Airs = require(script.Parent.Skies.Airs)
local Bolts = require(script.Parent.Skies.Bolts)
local Hole = require(script.Parent.Skies.Hole)
local Lights = require(script.Parent.Skies.Lights)
local Moods = require(script.Parent.Skies.Moods)
local Shower = require(script.Parent.Skies.Shower)
local Store = require(script.Parent.Store)

type Place = { Lobby: boolean, Road: Road.Road?, S: number, V: number, Zone: string? }

local LOOPS = { "Hum", "Rainfall", "Vortex" }
local METEOR, STORM, HOLE = 4, 6, 7
local FIRST = { HOLE, STORM, 5, METEOR, 3, 2, 1 }
local FLASH, SHEET, RUMBLE = 0.26, 0.1, 520
local Weather = { Kind = 0 }
local me = Players.LocalPlayer
local OPEN, BROAD, DRAG = 36, 64, 0.35
local clouds: { Part } = {}
local layers: { { ParticleEmitter } } = { {}, {} }
local center = false
local drip: ParticleEmitter = nil :: any
local flash: ColorCorrectionEffect = nil :: any
local loop: string?
local lit, wait, bolt, far, hero, call = 0, 0, 0, 0, 0, 0
local mask = 0
local levels: { [string]: number } = {}
local worn = ""
local HUB, ROAD = Vector3.new(0.34, 0.31, 1).Unit, Vector3.new(-0.56, 0.22, -1).Unit
local way = HUB
local late: { { At: number, Do: () -> () } } = {}

local function after(time: number, act: () -> ())
	table.insert(late, { At = os.clock() + time, Do = act })
end

local function spray(name: string): ParticleEmitter
	local made = Instance.new("ParticleEmitter")
	made.Name = name
	made.Shape = Enum.ParticleEmitterShape.Box
	made.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	made.Enabled = false
	made.LightInfluence = 0
	return made
end

local function build()
	local cloud = Instance.new("Part")
	cloud.Name = "Weather"
	cloud.Anchored = true
	cloud.CanCollide, cloud.CanTouch, cloud.CanQuery, cloud.CastShadow = false, false, false, false
	cloud.Transparency = 1
	cloud.Size = Vector3.new(90, 1, 90)
	for _, zone in Airs do
		if zone.Loop then
			table.insert(LOOPS, zone.Loop)
		end
	end
	local floor = cloud:Clone()
	clouds = { cloud, cloud:Clone() }
	for side, box in clouds do
		for index = 1, 2 do
			local layer = spray("Air" .. index)
			layer.Parent = box
			layers[side][index] = layer
		end
		box.Parent = Workspace
	end
	floor.Name = "Floor"
	floor.Size = Vector3.new(70, 0.2, 70)
	drip = spray("Drip")
	drip.Texture = Assets.Images.Bit
	drip.EmissionDirection = Enum.NormalId.Top
	drip.Rate = 120
	drip.Lifetime = NumberRange.new(0.16, 0.26)
	drip.Speed = NumberRange.new(7, 13)
	drip.SpreadAngle = Vector2.new(46, 46)
	drip.Acceleration = Vector3.new(0, -60, 0)
	drip.Size = NumberSequence.new(0.34, 0.1)
	drip.Color = ColorSequence.new(Util.hex("dff0ff"))
	drip.Transparency = NumberSequence.new(0.35, 1)
	drip.Parent = floor
	floor.Parent = Workspace
	flash = Instance.new("ColorCorrectionEffect")
	flash.Name = "Flash"
	flash.Enabled = false
	flash.Parent = Lighting
end

local function dress(emitter: ParticleEmitter, air: Moods.Air)
	local half = if Input.Kind ~= "Touch" then 1 elseif air.Image == "Rain" then 0.7 else 0.5
	half *= if center then 1 else 0.3
	local list = {}
	for index, tone in air.Colors do
		local t = if #air.Colors == 1 then 0 else (index - 1) / (#air.Colors - 1)
		table.insert(list, ColorSequenceKeypoint.new(t, Util.hex(tone)))
	end
	emitter.Texture = (Assets.Images :: any)[air.Image] or ""
	emitter.Rate = air.Rate * half
	emitter.Lifetime = NumberRange.new(air.Life[1], air.Life[2])
	emitter.Speed = NumberRange.new(air.Speed * 0.8, air.Speed * 1.2)
	emitter.Size = NumberSequence.new(air.Size[1], air.Size[2])
	emitter.Acceleration = if center then air.Fall else air.Fall * Vector3.new(DRAG, 1, DRAG)
	emitter.Color = ColorSequence.new(list)
	emitter.LightEmission = air.Glow
	emitter.RotSpeed = NumberRange.new(-air.Spin, air.Spin)
	emitter.Rotation = NumberRange.new(0, if air.Spin > 0 then 360 else 0)
	emitter.SpreadAngle = Vector2.new(air.Spread, air.Spread)
	emitter.EmissionDirection = if air.Rise then Enum.NormalId.Top else Enum.NormalId.Bottom
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, if air.Image == "Rain" then 0.62 else 0.2),
		NumberSequenceKeypoint.new(0.8, if air.Image == "Rain" then 0.66 else 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local function suit(list: { Moods.Air }, run: boolean)
	local wet = list[1] ~= nil and list[1].Image == "Rain"
	center = wet or not run
	for side, box in clouds do
		box.Size = if wet then Vector3.new(66, 1, 66) elseif center then Vector3.new(100, 30, 170) else Vector3.new(BROAD, 30, 170)
		layers[side][1].LockedToPart = wet
	end
	drip.Rate = if Input.Kind == "Touch" then 60 else 120
	for side, pair in layers do
		for index, layer in pair do
			if list[index] and (side == 1 or not center) then
				dress(layer, list[index])
			else
				layer.Rate = 0
			end
		end
	end
end

local function here(): Place?
	if me:GetAttribute("Loaded") ~= 1 or Crate.On or Cosmos.On then
		return nil
	end
	local sim = Run.now()
	if Run.State == "Hub" then
		return { Lobby = true, S = 0, V = 0 }
	elseif sim and (Run.State == "Run" or Run.State == "Follow") then
		return { Lobby = false, Road = Run.road(), S = sim.S, V = sim.VS, Zone = Worlds.List[Worlds.at(math.max(sim.S, 0))].Name }
	end
	return nil
end

local function ahead(eye: CFrame, at: Vector3): number
	local flat, look = (at - eye.Position) * Vector3.new(1, 0, 1), eye.LookVector * Vector3.new(1, 0, 1)
	return if flat.Magnitude < 1 or look.Magnitude < 0.01 then 1 else flat.Unit:Dot(look.Unit)
end

local function lawn(eye: CFrame, near: number, most: number, low: number): Vector3?
	local best: Vector3?, score = nil, -math.huge
	for _, at in World.Hub.craters do
		local gap = (at - eye.Position).Magnitude
		if gap > near and gap < most and at.Y >= low and not Shower.near(at, 14) then
			local value = math.min(ahead(eye, at), 0.72) * 1.6 + math.random() - gap / 500
			if value > score then
				best, score = at, value
			end
		end
	end
	return best
end

local function field(eye: CFrame): Vector3?
	if eye.LookVector.Z > -0.2 or math.random() < 0.3 then
		return nil
	end
	local side = if math.random() < 0.5 then -1 else 1
	return Run.road():point(math.random(70, 300), side * math.random(50, 140), 0)
end

local function beat(k: number)
	lit = math.max(lit, k)
end

local function giant(place: Place, eye: CFrame)
	local side = if math.random() < 0.5 then -1 else 1
	local to = if place.Road then place.Road:point(place.S + 560, side * 210, 10) else eye.Position * Vector3.new(1, 0, 1) + (eye.LookVector * Vector3.new(1, 0, 1)).Unit * 430 + Vector3.new(side * 60, 20, 0)
	local from = to + Vector3.new(side * 420, 330, 0)
	Shower.throw(to, 3.4, 3.4, false, 1.7, from)
	Audio.play("Comet", 0.7, 0.8)
	after(3.4, function()
		beat(0.13)
		Fx.shake(0.9)
		Audio.play("Boomer", 0.75, 0.6)
	end)
end

local function meteors(place: Place, eye: CFrame, dt: number)
	if hero > 0 then
		hero -= dt
		if hero <= 0 then
			giant(place, eye)
			wait = 4
		end
		return
	end
	wait -= dt
	if wait > 0 or not Shower.free(if Input.Kind == "Touch" then 3 else 5) then
		return
	end
	if place.Road then
		wait = 0.5 + math.random() * 0.8
		local side = if math.random() < 0.5 then -1 else 1
		Shower.throw(place.Road:point(place.S + math.random(170, 420), side * math.random(52, 130), 0), 0.8, 1.2 + math.random() * 0.5, false, 0.6)
	else
		wait = 1.2 + math.random() * 1.5
		local open = field(eye)
		local at = open or lawn(eye, 34, 270, -1)
		if at then
			Shower.throw(at, 0.8, 1.4 + math.random() * 0.4, open == nil, 0.8)
		end
	end
end

local function thunder(at: Vector3, eye: CFrame)
	local gap = (at - eye.Position).Magnitude
	local near = math.clamp(1.25 - gap / 620, 0.4, 1)
	Audio.play("Snap", 0.9 + math.random() * 0.2, 0.35 * near)
	after(gap / RUMBLE, function()
		Audio.play("Thunder", 0.85 + math.random() * 0.25, 0.75 * near)
		Fx.shake(0.35 * near)
	end)
end

local function storm(place: Place, eye: CFrame, dt: number)
	bolt -= dt
	far -= dt
	if far <= 0 then
		far = 9 + math.random() * 6
		beat(SHEET)
		Audio.play("Rumble", 0.9 + math.random() * 0.2, 0.7)
	end
	if bolt > 0 then
		return
	end
	bolt = 2.4 + math.random() * 2.2
	local at: Vector3?
	if place.Road then
		local side = if math.random() < 0.5 then -1 else 1
		at = place.Road:point(place.S + math.random(190, 340), side * math.random(48, 110), 0)
	else
		local flat = CFrame.lookAlong(eye.Position * Vector3.new(1, 0, 1), eye.LookVector * Vector3.new(1, 0, 1) + Vector3.new(0, 0, -1e-4))
		at = (flat * CFrame.Angles(0, math.rad(math.random(-32, 32)), 0) * CFrame.new(0, 0, -math.random(170, 300))).Position
	end
	if at then
		Bolts.strike(at)
		beat(FLASH)
		after(0.16, function()
			beat(FLASH * 0.7)
		end)
		thunder(at, eye)
	end
end

local function change(kind: number)
	Weather.Kind = kind
	local mood = Moods[kind]
	Sky.mood(mood, 2.6)
	loop = if mood then mood.Loop else nil
end

local function wear(place: Place?)
	local mood = Moods[Weather.Kind]
	local zone = if place and place.Zone then place.Zone else ""
	local run = zone ~= ""
	local name = if mood then "mood" .. Weather.Kind .. (if run then "road" else "") else zone
	if worn ~= name then
		worn = name
		suit(if mood and mood.Air then { mood.Air } elseif Airs[zone] then Airs[zone].Air else {}, run)
	end
end

local function chat(place: Place, dt: number)
	local zone = Airs[place.Zone or ""]
	if not zone or not place.Road then
		return
	end
	call -= dt
	if call <= 0 then
		call = zone.Every[1] + math.random() * (zone.Every[2] - zone.Every[1])
		local side = if math.random() < 0.5 then -1 else 1
		local at = place.Road:point(place.S + 30 + place.V * 1.2 + math.random(0, 60), side * math.random(60, 110), 8)
		Audio.at(zone.Calls[math.random(#zone.Calls)], at, 260, zone.Loud, 0.92 + math.random() * 0.16)
	end
end

local function loops(name: string?, dt: number)
	for _, key in LOOPS do
		local goal = if key == name then 1 else 0
		local level = levels[key] or 0
		if level > 0 or goal > 0 then
			level = Util.approach(level, goal, 1.6, dt)
			levels[key] = if level < 0.01 and goal == 0 then 0 else level
			Audio.loop(key, levels[key])
		end
	end
end

local function step(dt: number)
	local now = Workspace:GetServerTimeNow()
	local goal = if Intro.on(Store.Profile, "Storm") then Stampede.mask(now) else 0
	local kind = 0
	for _, index in FIRST do
		if Stampede.has(goal, index) then
			kind = index
			break
		end
	end
	local place = here()
	if not Cosmos.On and not Crate.On and me:GetAttribute("Loaded") == 1 and goal ~= mask then
		if Stampede.has(goal, METEOR) and not Stampede.has(mask, METEOR) then
			wait, hero = 2.8, 1.6
		end
		if Stampede.has(goal, STORM) and not Stampede.has(mask, STORM) then
			bolt, far = 2.8, 4
		end
		mask = goal
		if kind ~= Weather.Kind then
			change(kind)
		end
	end
	wear(place)
	local live = place ~= nil and Weather.Kind > 0
	local eye = Workspace.CurrentCamera.CFrame
	for _, pair in layers do
		for _, layer in pair do
			layer.Enabled = place ~= nil and layer.Rate > 0 and worn ~= ""
		end
	end
	drip.Enabled = live and Weather.Kind == STORM
	if place then
		local wet = Weather.Kind == STORM
		local flat = eye.LookVector * Vector3.new(1, 0, 1)
		local floor = if place.Road then place.Road:point(place.S, 0, 0).Y else 0
		local lead = if place.Road then if wet then 40 else 84 + place.V * 0.4 elseif wet then 40 else 26
		local middle = eye.Position + flat * lead + Vector3.new(0, if wet then 26 else 4, 0)
		for side, box in clouds do
			box.CFrame = if center then CFrame.new(middle) else CFrame.new(middle + Vector3.new((side * 2 - 3) * (OPEN + BROAD / 2), 0, 0))
		end;
		(drip.Parent :: Part).CFrame = CFrame.new(eye.Position.X + flat.X * 34, floor + 0.2, eye.Position.Z + flat.Z * 34)
		if Stampede.has(mask, METEOR) then
			meteors(place, eye, dt)
		end
		if Stampede.has(mask, STORM) then
			storm(place, eye, dt)
		end
		if Weather.Kind == HOLE then
			way = if place.Lobby then HUB else ROAD
			layers[1][1].Acceleration, layers[2][1].Acceleration = way * 15, way * 15
		end
		if not live then
			chat(place, dt)
		end
	end
	local sucking = live and Weather.Kind == HOLE
	Hole.step(dt, sucking, eye.Position, way)
	Shower.step(dt, eye.Position)
	Bolts.step(dt)
	for index = #late, 1, -1 do
		local row = late[index]
		if os.clock() >= row.At then
			table.remove(late, index)
			if place then
				row.Do()
			end
		end
	end
	local zone = if place and place.Zone then Airs[place.Zone] else nil
	Lights.step(dt, if zone and not live then zone.Glow else nil, if place then place.Road else nil, if place then place.S else 0, eye)
	loops(if live and loop then loop elseif zone then zone.Loop else nil, dt)
	if lit > 0 or flash.Enabled then
		lit = math.max(0, lit - dt * 0.42)
		flash.Brightness = lit
		flash.Enabled = lit > 0
	end
end

local function ready()
	local list = {}
	for _, mood in Moods do
		if mood.Faces then
			for _, name in mood.Faces do
				local id = (Assets.Images :: any)[name]
				if id and not table.find(list, id) then
					table.insert(list, id)
				end
			end
		end
	end
	pcall(function()
		ContentProvider:PreloadAsync(list :: any)
	end)
end

function Weather.clear()
	Shower.clear()
	Bolts.clear()
	table.clear(late)
end

function Weather.start()
	build()
	task.delay(12, ready)
	RunService.PreRender:Connect(function(dt)
		Guard.run("Weather", step, math.min(dt, 0.1))
	end)
end

return Weather
