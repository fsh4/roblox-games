--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Rarity = require(Shared.Rarity)
local Util = require(Shared.Util)
local client = script.Parent.Parent
local Cosmos = require(client.Cosmos)
local Fx = require(client.Fx)
local Input = require(client.Input)
local Pose = require(client.Pose)
local Audio = require(client.Sound)
local Acts = require(script.Parent.Acts)
local D = require(script.Parent.Director)
local Glow = require(script.Parent.Glow)
local Kits = require(script.Parent.Kits)
local Moves = require(script.Parent.Moves)
local Track = require(script.Parent.Track)

export type Trip = { Pool: string, Dark: string, Ash: string, First: string, Drift: { string }?, Calm: number? }
export type Hero = {
	Name: string, Theme: string, Kit: string, Size: number, Tone: string, Colors: { string }, Enter: string, Voice: string, Call: string, Pitch: number?,
	Room: number?, Aim: number?, Trip: Trip?, Low: number?, Scatter: { D.Scatter }?, Props: { D.Prop }?, 
}

local V = Vector3.new
local at = Track.at
local Pull = { Line = 3.95 }
local DIVE, STAR, LINE, DARK, BURST, SLAM, POSE, LONG = 0.7, 3.3, Pull.Line, 4.4, 5.5, 6.05, 7.7, 9.3
local TOP, RADIUS, WALLS = 1500, 36, 12
local STAIRS = { { "5fc0ff", 0.7 }, { "b06bff", 1.55 }, { "ffcf2e", 2.45 } }
local STAIRS_UP = { { "5fc0ff", 0.7 }, { "b06bff", 1.3 }, { "ffcf2e", 1.95 }, { "", 2.6 } }
local LAST = { Mythic = "ff4f9a", Secret = "7ff0ff", Eternal = "fff3c4" }
local SKINS = { "Rain", "Veil", "Dust" }

local TURN = Track.new({ { BURST, 0.5 }, { SLAM, 0.36 }, { 7, -0.12 }, { POSE, -0.36 }, { LONG, -0.6 } })
local FAR = Track.new({ { BURST, 1.35 }, { SLAM, 1.85 }, { 6.5, 1.95 }, { POSE, 1.85 }, { LONG, 1.6 } })
local HIGH = Track.new({ { BURST, 0.02 }, { SLAM, 0.012 }, { 7, 0.02 }, { POSE, 0.03 }, { LONG, 0.06 } })
local LOOK = Track.new({ { BURST, 0.66 }, { SLAM, 0.66 }, { 7, 0.64 }, { POSE, 0.64 }, { LONG, 0.66 } })
local FOV = Track.new({ { BURST, 74 }, { SLAM, 60 }, { 7, 56 }, { POSE, 52 }, { LONG, 44 } })

local function trip(t: number): Vector3
	local far = 70 * t + 62 * t * t
	return V(math.sin(t * 2.1) * 7, TOP + math.sin(t * 1.6 + 1) * 5, -far)
end

local function cam(t: number, s: any): (Vector3, Vector3, number, number)
	if t < LINE then
		local spot = trip(t)
		local away = D.span(t, STAR - 0.1, LINE)
		local eye = spot + V(math.sin(t * 1.3) * 5, 5 - math.sin(t * 1.9) * 3, 13 + away * away * 70)
		return eye, trip(t + 0.3) + V(0, 1.5, -30), 66 + D.hump((t - DIVE + 0.2) / 0.7) * 16 + s.Kick * 14, math.sin(t * 2.4) * 0.16
	end
	local r: number, low: number, aim: number = s.R, s.Hero.Low or 0, s.Hero.Aim or 0
	if t < BURST then
		local k = (t - LINE) / (BURST - LINE)
		return V(-0.24 + k * 0.1, 0.03 + low, 2.4 - k * 0.42) * r + V(0, 6, 0), V(0, 0.46 + aim, 0) * r, 46 - k * 5, 0
	end
	local turn, far = at(TURN, t), at(FAR, t)
	local shake = s.Rumble * math.sin(t * 43) * 0.012
	return V(math.sin(turn) * far, at(HIGH, t) + low + shake, math.cos(turn) * far) * r + V(0, 6.4, 0), V(0, at(LOOK, t) + aim, 0) * r, at(FOV, t) - s.Kick * 8, math.sin(t * 0.9) * 0.03 + shake
end

function Pull.stairs(s: any): { { any } }
	local rank = Rarity.List[Animals.ByName[s.Name].Rarity].Name
	if not LAST[rank] and s.Variant == 1 then
		return STAIRS
	end
	local list = table.clone(STAIRS_UP)
	list[4] = { if s.Variant > 1 then s.Tone else LAST[rank], 2.6 }
	return list
end

local function setup(s: any)
	local hero: Hero = s.Hero
	Cosmos.swap("Warp")
	Cosmos.floor(nil)
	D.veil(nil)
	s.Kit = Kits[hero.Kit]
	s.Stairs = Pull.stairs(s)
	s.Hue, s.Kick, s.Rumble, s.Rung = "ffffff", 0, 0, 0
	s.Mask = D.solid(s, V(2040, 2040, 1), "000000", Enum.Material.SmoothPlastic)
	s.Mask.CFrame = CFrame.new(0, -4000, 0)
	s.Low3, s.High3 = Moves.measure(s)
	local size = s.High3 - s.Low3
	s.R = math.max(size.Y, size.X * 0.6, size.Z * 0.42) * (hero.Room or 1)
	local act = Acts[hero.Name]
	if act.Setup then
		act.Setup(s)
	end
end

local function tunnel(s: any, t: number, dt: number)
	local spot = trip(t)
	local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
	local back = s.At:PointToObjectSpace(eye).Z + 30
	local seen = D.span(t, 0.25, DIVE + 0.25)
	local pale = Util.hex(s.Hue):Lerp(Color3.new(1, 1, 1), 0.25):ToHex()
	for index = 1, WALLS do
		local a = index / WALLS * math.pi * 2 + t * 0.7
		local side = V(math.cos(a), math.sin(a), 0) * RADIUS
		local near = V(spot.X, spot.Y, 0) + side + V(0, 0, back)
		local ahead = trip(t + 0.9)
		local deep = V(ahead.X, ahead.Y, 0) + side * 0.5 + V(0, 0, spot.Z - 520)
		Glow.strip("Wall" .. index, s.At * deep, s.At * near, 9, { Image = SKINS[index % 3 + 1], Color = if index % 3 == 0 then pale else s.Hue, Clear = 1 - 0.85 * seen, Bright = 2.2, Speed = 3.4, Tile = 170, Taper = 0.12 }, 30)
	end
	local clouds = if Input.Kind == "Touch" then 8 else 14
	for index = 1, clouds do
		local loop = (index * 38.7 + t * 300 + t * t * 60) % 520
		local a = index * 2.4 + t * 0.3
		local wide = RADIUS * (0.95 + index % 3 * 0.16)
		local z = spot.Z - 500 + loop
		local k = math.clamp(loop / 160, 0, 1) * math.clamp((spot.Z + 30 - z) / 60, 0, 1)
		Glow.quad("Cloud" .. index, s.At * V(spot.X + math.cos(a) * wide, spot.Y + math.sin(a) * wide, z), 62, 62, a, { Image = if index % 2 == 0 then "Cloud" else "Fog", Color = if index % 4 == 0 then pale else s.Hue, Clear = 1 - 0.62 * seen * k, Bright = 1.6 })
	end
	local first = trip(DIVE)
	local open = D.out(t / 0.5) * (1 - D.span(t, DIVE, DIVE + 0.12))
	if open > 0.01 then
		for index, name in { "Vortex", "Spiral", "Thorn" } do
			Glow.quad("Door" .. index, s.At * (first - V(0, 0, 10 + index)), RADIUS * (4.4 - index * 0.4) * open, RADIUS * (4.4 - index * 0.4) * open, t * (3.4 - index) * 2, { Image = name, Color = if index == 2 then "ffffff" else "5fc0ff", Clear = 0.1, Bright = 2 })
		end
	end
	for index, stair in s.Stairs do
		local gate = trip(stair[2]) - V(0, 0, 9)
		local near = D.span(t, stair[2] - 0.75, stair[2] - 0.35)
		if t < stair[2] + 0.06 and near > 0 and index > 1 then
			Glow.quad("Gate" .. index, s.At * gate, RADIUS * 2.1, RADIUS * 2.1, t * 3, { Image = "Halo", Color = stair[1], Clear = 1 - near, Bright = 3 })
			Glow.quad("GateB" .. index, s.At * gate, RADIUS * 2.7, RADIUS * 2.7, -t * 2, { Image = "Thorn", Color = stair[1], Clear = 1 - near * 0.8, Bright = 2 })
		end
		if D.at(s, stair[2]) then
			s.Rung, s.Kick = index, 1
			s.Hue = stair[1]
			D.wash(stair[1], 0.75)
			Fx.shake(0.3 + index * 0.05)
			Audio.play("Boomer", 1.05 + index * 0.1, 0.6 + index * 0.12)
			Audio.play("Shine", 0.8 + index * 0.17, 0.8)
			D.chunks(s, spot + V(0, 0, -20), 16 + index * 6, 1.4, 20, 60, 20, { stair[1], "ffffff" }, V(0, 0, 60))
		end
	end
	local flash = D.span(t, STAR - 0.4, LINE)
	local star = s.At * (trip(t + 0.6) - V(0, 0, 430 - flash * 250))
	local wide = 26 + 26 * D.span(t, DIVE, STAR) + flash * flash * 660
	Glow.quad("Sun", star, wide, wide, 0, { Image = "Glow", Color = pale, Clear = 0.05, Bright = 3 })
	Glow.quad("SunRay", star, wide * 3, wide * 3, t * 0.6, { Image = "Rays", Color = pale, Clear = 0.35, Bright = 2 })
	Glow.quad("SunStar", star, wide * 3, wide * 3, 0, { Image = "Star", Color = "ffffff", Clear = 0, Bright = 3 })
	local gone = D.span(t, STAR, LINE)
	local core = spot + V(0, 3.4, -7 - gone * gone * 220)
	local beat = 1 + math.sin(t * 38) * 0.08
	Glow.quad("Core", s.At * core, 9 * beat, 9 * beat, 0, { Image = "Glow", Color = "ffffff", Clear = 0, Bright = 3, Front = 1 })
	Glow.quad("CoreHue", s.At * core, 24 * beat, 24 * beat, t * 2, { Image = "Plasma", Color = s.Hue, Clear = 0.1, Bright = 2.4 })
	Glow.quad("CoreStar", s.At * core, 40 * beat, 40 * beat, 0, { Image = "Cross", Color = "ffffff", Clear = 0.1, Bright = 2, Front = 1 })
	local hand = core + V(0, -1.4, 6)
	Glow.strip("Tail", s.At * core, s.At * (hand + V(0, 0, 2)), 4.6, { Image = "Core", Color = s.Hue, Clear = 0, Bright = 3 }, 1.4)
	D.cling(s, s.At * hand, V(math.sin(t * 3) * 0.12, 0.16, -1), s.Clock)
	if D.tick(s, "Core", 0.05, dt) then
		Fx.burst("Twinkle", s.At * (core + V(math.random(-3, 3), math.random(-2, 3), 0)), 2, s.Hue)
	end
	D.lines(D.span(t, DIVE, DIVE + 0.4) * 0.75)
	D.wash("ffffff", math.max(0.55 * s.Kick, D.span(t, LINE - 0.3, LINE - 0.02) * 1.1))
	D.tint(nil, 0.16, 0.12, 0)
end

local function line(s: any, t: number)
	local k = (t - LINE) / (DARK - LINE)
	local r = s.R
	local spot = s.At * (V(-0.22, 0.08 + (s.Hero.Low or 0), 2.4) * r + V(0, 9, -60))
	s.Mask.CFrame = CFrame.lookAt(s.At * V(-0.22 * r, 0.2 * r, 2.4 * r - 64), s.At * V(-0.22 * r, 0.2 * r, 9 * r))
	local wide = 130 * (1 - D.span(k, 0.35, 1)) + 1
	Glow.quad("Line", spot, wide, 5 * (1 - k * 0.6), 0, { Image = "Line", Color = "ffffff", Clear = 0, Bright = 3 })
	Glow.quad("LineHue", spot, wide * 1.2, 12 * (1 - k), 0, { Image = "Lens", Color = s.Hue, Clear = 0.1, Bright = 3 })
	Glow.quad("Dot", spot, 5 - k * 3, 5 - k * 3, 0, { Image = "Star", Color = "ffffff", Clear = 0, Bright = 3 })
	D.wash("ffffff", 1 - k * 4)
	D.lines(0)
end

local function backdrop(s: any, t: number)
	local r, kit, row = s.R, s.Kit, s.Hero
	local u = t - BURST
	local eye = s.At:PointToObjectSpace((Workspace.CurrentCamera :: Camera).CFrame.Position)
	local away = (V(-eye.X, 0, -eye.Z)).Unit
	local heart = V(0, 0.56 * r + (s.Hero.Aim or 0) * r, 0)
	local shown = if u < 0 then D.span(t, DARK + 0.1, BURST) else 1
	local pop = 1 + D.hump(u / 0.5) * 0.35
	local calm = if row.Trip then row.Trip.Calm or 0.55 else 1
	local soft = if u < 0 then 0.62 else 0.48 + D.span(u, 2, 3.4) * 0.17
	Glow.quad("Back", s.At * (heart + away * 0.7 * r), r * 3.1 * pop, r * 3.1 * pop, 0, { Image = "Glow", Color = s.Tone, Clear = 1 - (1 - soft) * shown * (if u < 0 then 1 else calm), Bright = 1.2 })
	Glow.quad("Sigil", s.At * (heart + away * 0.65 * r), r * kit.Wide * pop, r * kit.Wide * pop, t * kit.Spin, { Image = kit.Back, Color = kit.Color or s.Tone, Clear = 1 - (if u < 0 then 0.55 else 0.8 * calm) * shown, Bright = 1.8 })
	if u < 0 then
		return
	end
	Glow.quad("Rays", s.At * (heart + away * 0.8 * r), r * 5, r * 5, t * 0.5, { Image = "Rays", Color = s.Tone, Clear = 1 - (0.65 - D.span(u, 0.4, 2) * 0.35) * calm, Bright = 1.5 })
	local burst = D.out(u / 0.55)
	if burst < 1 then
		Glow.quad("Crown", s.At * heart, r * 5 * burst, r * 5 * burst, 0, { Image = "Crown", Color = "ffffff", Clear = burst, Bright = 3 })
		Glow.quad("Spike", s.At * heart, r * 3.4 * burst, r * 3.4 * burst, 1, { Image = "Spike", Color = s.Tone, Clear = burst, Bright = 3 })
	end
	local rise = D.out(u / 0.4) * (1 - 0.45 * D.span(u, 1.6, 3))
	for index = 1, 9 do
		local a = (index - 5) * 0.34 + math.atan2(away.X, away.Z)
		local foot = V(math.sin(a), 0, math.cos(a)) * r * (1.15 + index % 2 * 0.22)
		local high = r * rise * (1.1 + (index * 7 % 5) * 0.16) * (1 + math.sin(t * 5 + index * 2) * 0.06)
		local clear = 1 - (0.75 - D.span(u, 2, 3.6) * 0.25) * calm
		if kit.Flicker and (math.floor(t * 13) + index * 3) % 5 > 1 then
			clear = 1
		end
		Glow.strip("Pillar" .. index, s.At * foot, s.At * (foot + V(0, high, 0)), r * kit.Thick, { Image = kit.Wall, Color = if index % 3 == 0 then kit.Second or "ffffff" else kit.Color or s.Tone, Clear = clear, Bright = 1.7, Speed = kit.Speed, Taper = 0.1 }, r * kit.Thick * 0.8)
	end
end

local function hero(s: any, t: number, dt: number)
	local r, kit, row = s.R, s.Kit, s.Hero
	local u = t - BURST
	if u < 0 then
		s.Mask.CFrame = s.At * CFrame.new(0, 0, -math.min(1.9 * r, 285))
	elseif D.at(s, BURST) then
		s.Mask.CFrame = CFrame.new(0, -4000, 0)
	end
	if D.at(s, DARK) then
		s.Giant:ink(Color3.new(0.01, 0.01, 0.02), Util.hex(s.Tone):Lerp(Color3.new(1, 1, 1), 0.4))
		s.Giant:rim(Util.hex(s.Tone))
		Audio.play("Deep", 0.8, 1)
	end
	if D.at(s, DARK + 0.45) then
		s.Shone = t
		Audio.play("Shine", 0.7, 1)
	end
	if D.at(s, BURST - 0.75) then
		Audio.play("Riser", 1.7, 0.9)
	end
	if D.at(s, BURST) then
		Cosmos.swap(row.Theme)
		D.veil(row.Theme)
		Cosmos.floor(s.At)
		s.Giant:ink(nil)
		s.Kick, s.Rumble = 1, 0.5
		D.impact(s)
		Audio.play("Boomer", 0.85, 1.2)
		Audio.play("Glory", 1, 0.8)
		D.chunks(s, V(0, 0.45 * r, 0), if s.Gentle then 22 else 40, r * 0.045, r * 0.7, r * (if s.Gentle then 0.6 else 1), r * 0.3, s.Colors, s.Gentle)
	end
	if D.at(s, BURST + 0.7) then
		s.Giant:rim(nil)
	end
	if D.at(s, SLAM) then
		s.Kick, s.Rumble = 0.8, 1
		D.quake(s, 0, 0, r * 3, 26, kit.Dust, kit.Hit, 1.1)
		D.impact(s)
		for index = 1, 10 do
			local a = index / 10 * math.pi * 2
			local spot = s.At * V(math.sin(a) * r * 0.62, 2, math.cos(a) * r * 0.62)
			Fx.burst(kit.Puff, spot, 7, kit.Color or s.Tone, Vector3.yAxis)
		end
		D.chunks(s, V(0, 3, 0.3 * r), if s.Gentle then 18 else 30, r * 0.05, r * 0.9, r * (if s.Gentle then 0.5 else 0.9), r * 0.5, s.Colors, s.Gentle)
	end
	if u > 0 and D.tick(s, "Mote", 0.07, dt) then
		local a = math.random() * math.pi * 2
		Fx.burst(kit.Mote, s.At * V(math.sin(a) * r, math.random() * r * 0.9, math.cos(a) * r * 0.8), 2, if math.random() < 0.5 then "ffffff" else s.Tone)
	end
	backdrop(s, t)
	s.Giant:face(if u > -0.3 then "Mad" else "Open")
	Moves.play(s, t, u, SLAM - BURST, POSE - BURST, dt)
	if s.Shone and t - s.Shone < 1 then
		local k = t - s.Shone
		local wide = r * (0.62 * D.hump(k * 1.7) + 0.16 * (1 - k))
		for side = -1, 1, 2 do
			Glow.quad("Eye" .. side, s.Giant:eye(side) + s.At:VectorToWorldSpace(V(0, 0, r * 0.03)), wide, wide, k * 0.5, { Image = "Cross", Color = "ffffff", Clear = k * k, Bright = 3, Front = 3 })
		end
	end
	local spot = V(-0.24, 0, 2.4) * r + V(-8, 0, -46) - V(0, 0, 0.42 * r * D.span(t, LINE, BURST))
	if u < 0 then
		D.stand(s, spot.X, 0, spot.Z, 0.12, 0, Pose.brace(s.Clock))
		Glow.quad("Halo", s.At * (spot + V(0, 3, -4)), 22, 18, 0, { Image = "Glow", Color = s.Tone, Clear = 1 - 0.5 * D.span(t, DARK, DARK + 0.4), Bright = 1.2 })
	else
		local turn = at(TURN, t)
		local out = V(math.sin(turn), 0, math.cos(turn)) * r * at(FAR, t)
		local flat = V(out.X, 0, out.Z)
		local side = V(math.cos(turn), 0, -math.sin(turn))
		local stand = flat - flat.Unit * 40 - side * 14
		D.stand(s, stand.X, 0, stand.Z, turn, if u < 1.9 then 0.28 else 0, if u < 1.9 then Pose.flail(s.Clock) else Pose.cheer(u))
	end
	if t > DARK and t < DARK + 0.1 then
		D.wake(s, nil)
	end
	D.lines(if row.Trip then 0 else D.hump(u / 0.9) * 0.9 + s.Voice * 0.7)
	D.tint(if u < 0 then nil else Color3.new(1, 1, 1):Lerp(Util.hex(s.Tone), 0.12), 0.12, if u < 0 then 0.1 else 0.14, 0)
	D.wash("ffffff", math.max(0, 0.95 - u / 0.3) * (if u >= 0 then 1 else 0))
end

local function play(s: any, t: number, dt: number)
	s.Kick = math.max(0, s.Kick - dt * 3.2)
	s.Rumble = math.max(0, s.Rumble - dt * 1.4)
	if t < LINE then
		tunnel(s, t, dt)
	elseif t < DARK then
		if s.Stage ~= "Line" then
			s.Stage = "Line"
			s.Hue = s.Stairs[#s.Stairs][1]
			Audio.play("Sweep", 0.6, 0.6)
			D.wake(s, nil)
		end
		D.rider(s, CFrame.new(0, -4000, 0), Pose.brace(0), true)
		line(s, t)
	else
		hero(s, t, dt)
	end
	Glow.sweep()
end

function Pull.film(row: Hero): D.Film
	return {
		Name = row.Name, Theme = row.Theme, Size = row.Size, Tone = row.Tone, Mist = "ffffff", Colors = row.Colors, Grab = "Riser",
		Long = LONG, From = DARK - 0.02, Title = SLAM + 0.2, Cam = cam, Play = play, Cuts = { LINE, BURST }, Void = true,
		Scatter = row.Scatter, Props = row.Props,
		Setup = function(s: any)
			s.Hero = row
			setup(s)
		end,
		Cues = { { 0, "Riser", 1.2, 0.8 }, { 0.05, "Sweep", 1.1, 0.8 }, { STAR - 0.1, "Riser", 1.9, 0.9 }, { STAR + 0.3, "Glory", 1.2, 0.7 } },
	} :: any
end

return Pull
