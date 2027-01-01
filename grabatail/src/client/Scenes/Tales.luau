--!strict
local client = script.Parent.Parent
local Cosmos = require(client.Cosmos)
local Fx = require(client.Fx)
local Gait = require(client.Gait)
local Mover = require(client.Mover)
local Audio = require(client.Sound)
local D = require(script.Parent.Director)
local Glow = require(script.Parent.Glow)
local Track = require(script.Parent.Track)

local V, C = Vector3.new, CFrame.new
local PI = math.pi
local at = Track.at
local GONE = C(0, -5000, 0)
local INK, PAPER = Color3.fromHex("1b2150"), Color3.fromHex("f6ead0")
local BITS = { "ffc93a", "ff8fc6", "7ad8c8", "8a6ae8", "fff6de" }
local ROUND = 0.3

local Tales: { [string]: D.Film } = {}

local function disc(s: any, wide: number, color: string, glow: boolean?): Part
	local part = D.solid(s, V(1, wide, wide), color, if glow then Enum.Material.Neon else nil)
	part.Shape = Enum.PartType.Cylinder
	return part
end

local function lay(s: any, part: Part, x: number, y: number, z: number, wide: number)
	part.Size = V(1, wide, wide)
	Mover.put(part, s.At * C(x, y, z) * CFrame.Angles(0, 0, PI / 2))
end

local function pop(k: number): number
	if k <= 0 then
		return 0
	end
	return if k >= 1 then 1 else 1 + math.sin(k * PI * 1.35) * 0.3 * (1 - k) - (1 - k) ^ 3
end

local function held(s: any, t: number)
	D.hang(s, V(0, -1, 0.25), t)
end

local DROP, LAND, STAGE = 1.7, 3.5, 5
local MOON = V(0, 260, 620)
local ROLL = Track.new({ { STAGE, 130 }, { 7, 30 }, { 8.4, 0 }, { 10.4, 0 } })
local JEYE = Track.new({ { STAGE, V(-34, 26, -110) }, { 6.8, V(-84, 34, -124) }, { 8.5, V(62, 44, -150) }, { 10.4, V(0, 58, -160) } })

Tales.MoonJester = {
	Name = "MoonJester", Theme = "Hush", Size = 3, Tone = "ffe08a", Mist = "1b2150", Colors = BITS, Grab = "Chimes",
	Long = 10.4, From = STAGE, Title = 6, Cuts = { DROP, LAND, STAGE }, Slow = { { 8.5, 9.1, 0.5 } },
	Setup = function(s: any)
		s.Coin, s.Moon, s.Spot, s.Ride = D.ball(s, 8, "ffc93a", Enum.Material.Neon), D.ball(s, 180, "fff0c0", Enum.Material.Neon), disc(s, 100, "fff0c0", true), D.ball(s, 46, "e8508a")
		s.Juggle = {}
		for index = 1, 5 do
			s.Juggle[index] = D.ball(s, 11, BITS[index])
		end
		s.Belt = D.solid(s, V(9, 46.6, 46.6), "ffc93a")
		s.Belt.Shape = Enum.PartType.Cylinder
	end,
	Cam = function(t: number, s: any): (Vector3, Vector3, number, number)
		if t < DROP then
			return V(0, 30, -90), V(0, 30, 0), 50, 0
		elseif t < LAND then
			local out = 90 / ROUND * (1 + 0.75 * D.span(t, DROP + 0.25, LAND))
			local rise = 60 * D.span(t, DROP + 0.25, LAND)
			return MOON + V(0, rise, -out), MOON + V(0, rise, 0), 50, 0
		elseif t < STAGE then
			return V(0, 50 / ROUND, -3), V(0, 0, 0), 50, 0.35 * D.span(t, LAND + 0.1, STAGE)
		end
		return at(JEYE, t), V(0, s.Giant.High * 0.62 + 30 * (1 - D.span(t, 8.3, 8.8)), at(ROLL, t) * 0.8), 52, 0
	end,
	Play = function(s: any, t: number, dt: number)
		local high = s.Giant.High
		for _, part in { s.Coin, s.Moon, s.Spot, s.Ride, s.Belt } do
			Mover.put(part, GONE)
		end
		for _, part in s.Juggle do
			Mover.put(part, GONE)
		end
		if t < DROP then
			s.Giant:hide()
			local k = math.clamp(t / 1.45, 0, 1)
			local hop = math.abs(math.cos(k * PI * 2.5)) * (1 - k) * 34
			local near = 60 + (4 / ROUND - 90 - 60) * D.ease(k) ^ 1.6
			local spot = V(0, 30 - 14 * (1 - k) + hop - 6 * (1 - k), near)
			Mover.put(s.Coin, s.At * C(spot))
			Glow.quad("Halo", s.At * spot, 26, 26, 0, { Image = "Glow", Color = "ffc93a", Clear = 0.35, Bright = 1 })
			for index, when in { 0.29, 0.87 } do
				if D.at(s, when) then
					Audio.play("Chimes", 1 + index * 0.15, 0.6)
				end
			end
		elseif t < LAND then
			s.Giant:ink(INK, Color3.fromHex("fff0c0"))
			Mover.put(s.Moon, s.At * C(MOON))
			Glow.quad("Halo", s.At * (MOON + V(0, 0, 60)), 430, 430, 0, { Image = "Glow", Color = "ffe9a8", Clear = 0.55, Bright = 1 })
			local turn = 0.9 - 1 * (t - DROP) / (LAND - DROP)
			local p = t * 9
			s.Giant:act(s.At * C(MOON) * CFrame.Angles(0, 0, turn) * C(0, 89 + math.abs(math.sin(p)) * 3, 0) * CFrame.Angles(0, -PI / 2, 0), Gait.biped(p, 0.9), dt)
			held(s, t)
			if D.at(s, DROP) then
				Audio.play("Shine", 0.8, 0.8)
			end
		elseif t < STAGE then
			s.Giant:ink(nil)
			local rise = pop((t - LAND - 0.25) / 0.55)
			lay(s, s.Spot, 0, 0.6, 0, 100 * (1 - 0.1 * D.hump((t - LAND - 0.25) / 0.3)))
			local shape = Gait.stand(t)
			Gait.add(shape, "Head", V(0.75 * D.span(t, 4, 4.4), 0, 0))
			s.Giant:act(s.At * C(0, (rise - 1) * high * 1.15, 0) * CFrame.Angles(0, (1 - rise) * 7, 0), shape, dt)
			held(s, t)
			if D.at(s, LAND + 0.3) then
				Audio.play("Leap", 1.25, 0.7)
				D.chunks(s, V(0, 4, 0), 22, 4, 60, 40, 20, BITS)
			end
			if D.at(s, 4.5) then
				Audio.play("Chimes", 1.3, 0.7)
			end
		else
			s.Giant:ink(nil)
			local z = at(ROLL, t)
			local off = D.span(t, 8.45, 8.85)
			local p = z / 23
			local top = 46 * (1 - off) + math.sin(off * PI) * 30
			lay(s, s.Spot, 0, 0.6, z, 120)
			local ball = s.At * C(0, 23, z + off * 54)
			Mover.put(s.Ride, ball * CFrame.Angles(-p, 0, 0))
			Mover.put(s.Belt, ball * CFrame.Angles(-p, 0, 0))
			local shape = if off < 1 then Gait.biped(p * 2.2 + t * 2, 0.8 * (1 - off)) else Gait.stand(t)
			local bow = D.hump((t - 8.95) / 0.8)
			Gait.add(shape, "Body", V(-0.5 * bow, 0, math.sin(t * 5) * 0.06 * (1 - off)))
			Gait.add(shape, "Head", V(-0.2 * bow, 0, 0))
			s.Giant:act(s.At * C(0, top, z) * CFrame.Angles(0, 0, math.sin(t * 2.4) * 0.07 * (1 - off)), shape, dt)
			held(s, t)
			for index, part in s.Juggle do
				local a = t * 3.4 + index / 5 * PI * 2
				local spot = V(math.cos(a) * high * 0.62, top + high * 0.72 + math.sin(a) * high * 0.5, z - 12)
				local last = index == 1 and D.span(t, 9.55, 10.25) or 0
				if last > 0 then
					spot = spot:Lerp(V(0, 57, -160 + 5.5 / ROUND), last)
				end
				Mover.put(part, s.At * C(spot))
			end
			for index = -1, 1, 2 do
				Glow.strip("Beam" .. index, s.At * V(index * 190, 250, 120), s.At * V(0, 4, z), 90, { Image = "Cone", Color = "fff0c0", Clear = 0.55, Bright = 1, Taper = 0.12 })
			end
			if D.at(s, STAGE) then
				Audio.play("Glory", 1.1, 0.8)
			end
			if D.at(s, 8.85) then
				Audio.play("Stomp", 1.2, 0.5)
				D.chunks(s, V(0, 4, z), 24, 5, 60, 60, 20, BITS)
			end
			if D.at(s, 9) then
				Audio.play("Harp", 1.1, 0.8)
			end
		end
	end,
}

local LAMPS = { { -96, 150, 0.8 }, { 96, 110, 1.4 }, { -84, 40, 2 }, { 84, -6, 2.6 } }
local OPEN = 4.9
local FLY = Track.new({
	{ 3.7, V(0, 8, 10) }, { 4.9, V(0, 44, -40) }, { 6, V(70, 74, -90) }, { 7.2, V(-60, 96, -20) }, { 8.4, V(0, 60, 40) }, { 9.4, V(0, 26, -60) }, { 10.4, V(0, 24, -72) },
})
local MEYE = Track.new({ { 0, V(0, 46, -230) }, { 3.6, V(0, 42, -200) }, { 5, V(-20, 40, -190) }, { 6.4, V(-90, 60, -210) }, { 7.8, V(60, 46, -180) }, { 9.2, V(20, 56, -214) }, { 10.4, V(0, 60, -222) } })

Tales.LampMoth = {
	Name = "LampMoth", Theme = "Hush", Size = 3.8, Tone = "ffe08a", Mist = "1b2150", Colors = { "ffe08a", "ffffff", "8a6ae8", "ffc93a" }, Grab = "Chimes",
	Long = 10.4, From = 3.6, Title = 5.6, Slow = { { 4.9, 5.4, 0.5 } },
	Scatter = { { Names = { "StoryQuill", "StoryQuill2", "StoryPinwheel", "StoryCastle", "StoryBooks" }, Count = 26, Near = 330, Far = 620, Size = { 3, 5 }, Seed = 7 } },
	Setup = function(s: any)
		s.Wall = D.solid(s, V(900, 460, 6), "efe0bc")
		s.Shade = D.giant(s, "LampMoth", 9)
		s.Shade:ink(INK, Color3.fromHex("ffe08a"))
		s.Pools = {}
		for index, row in LAMPS do
			D.extra(s, "StoryLamp", row[1], 0, row[2], 1.4, if row[1] < 0 then 0 else PI)
			s.Pools[index] = disc(s, 70, "ffe9a8", true)
		end
	end,
	Cam = function(t: number): (Vector3, Vector3, number, number)
		local look = D.span(t, 4.4, 5.6)
		return at(MEYE, t), V(0, 84, 200):Lerp(at(FLY, math.max(t, 3.7)) * V(0.75, 0.9, 1) + V(0, 44, 0), look), 52, 0
	end,
	Play = function(s: any, t: number, dt: number)
		local lit = 0
		for index, row in LAMPS do
			local k = D.out((t - row[3]) / 0.18)
			local side = if row[1] < 0 then 1 else -1
			if k > 0 then
				lit = index
				local foot = V(row[1] + side * 22, 1, row[2])
				lay(s, s.Pools[index], foot.X, 0.5, foot.Z, 64 * k)
				Glow.strip("Cone" .. index, s.At * (foot + V(0, 62, 0)), s.At * foot, 60, { Image = "Cone", Color = "ffe9a8", Clear = 0.5, Bright = 1, Taper = 0.08 })
			else
				Mover.put(s.Pools[index], GONE)
			end
			if D.at(s, row[3]) then
				Audio.play("Knock", 1.5, 0.7)
				Audio.play("Chimes", 0.7 + index * 0.1, 0.4)
			end
		end
		local fall = D.span(t, OPEN - 0.1, OPEN + 0.7)
		s.Wall.Color = INK:Lerp(PAPER, math.min(lit * 0.2, 0.8))
		Mover.put(s.Wall, if fall < 1 then s.At * C(0, 0, 262) * CFrame.Angles(fall * PI / 2, 0, 0) * C(0, 230, 0) else GONE)
		if lit > 0 and t < 3.9 then
			local near = if t > 3.3 then 1 - D.span(t, 3.3, 3.9) else lit * 0.25
			s.Near = (s.Near or 0) + (near - (s.Near or 0)) * (1 - math.exp(-7 * dt))
			local flap = math.sin(t * 5)
			s.Shade:act(s.At * C(0, 10 + 90 * (1 - s.Near) * 0.3, 255 - s.Near * 150), { WingR = V(0, 0, flap * 0.5), WingL = V(0, 0, -flap * 0.5), Head = V(0, math.sin(t * 1.3) * 0.25, 0) }, dt)
		else
			s.Shade:hide()
		end
		if t < 3.7 then
			s.Giant:hide()
		else
			local spot, flow = at(FLY, t), Track.flow(FLY, t)
			local flap = math.sin(t * 13)
			local face = D.span(t, 8.3, 9)
			local yaw = math.atan2(-flow.X, -flow.Z) * (1 - D.span(t, 3.7, 3.8) * (1 - D.span(t, 5, 5.5))) * (1 - face)
			s.Giant:face(if t > 9.3 and t < 9.5 then "Shut" else "Open")
			s.Giant:act(D.place(s, spot.X, spot.Y + flap * 1.5, spot.Z, yaw, 0, -flow.X * 0.002), { WingR = V(0, 0, flap * 0.7), WingL = V(0, 0, -flap * 0.7), Tail = V(0.2, 0, 0), Head = V(0.05, 0, math.sin(t * 2) * 0.08) }, dt)
			D.hang(s, V(-flow.X * 0.004, -1, 0.3), t)
			local lamp = s.Giant:top("Head")
			local bloom = D.hump((t - OPEN + 0.25) / 0.9)
			Glow.quad("Lamp", lamp, 46 + bloom * 130, 46 + bloom * 130, t * 0.3, { Image = "Glow", Color = "ffd98a", Clear = 0.5, Bright = 1 })
			if D.every(s, 0.07, dt) then
				Fx.burst("Twinkle", lamp + V(math.random(-12, 12), math.random(-10, 10), 0), 2, "ffe9a8")
			end
		end
		if D.at(s, 3.65) then
			Audio.play("Shine", 1.2, 0.7)
		end
		if D.at(s, OPEN) then
			Cosmos.swap("Tale")
			Audio.play("Glory", 1, 0.9)
			D.chunks(s, V(0, 40, 30), 28, 6, 60, 90, 40, BITS)
		end
		if D.at(s, 9.3) then
			Audio.play("Knock", 1.5, 0.6)
		end
	end,
}

local BEAT = 1 / 8
local DONE = 5.5
local SCRAWL = {
	{ "Body", "LegFR", "Head", "LegBR", "Tail", "LegFL", "LegBL" },
	{ "LegFR", "LegFL", "Body", "Tail", "LegBR", "Head", "LegBL" },
	{ "LegBR", "LegBL", "LegFR", "LegFL", "Body", "Tail", "Head" },
}
local WRONG: { { [string]: CFrame } } = {
	{ Head = C(0.95, -0.35, 0) * CFrame.Angles(0, 0, 2.6), LegFR = C(-0.5, 0.75, 0) * CFrame.Angles(0, 0, 2.4), LegFL = C(0.5, 0.85, 0) * CFrame.Angles(0, 0, -2.2), Tail = C(-0.95, 0.5, 0) },
	{ Body = C(0, 0.55, 0) * CFrame.Angles(0, 0, PI), Head = C(0, -0.45, 0) * CFrame.Angles(0, 0, 0.2), Tail = C(0.15, 1.05, 0) * CFrame.Angles(0, 0, 1.4), LegFR = C(-0.9, 0.15, 0) * CFrame.Angles(0, 0, 1.5), LegFL = C(0.9, 0.15, 0) * CFrame.Angles(0, 0, -1.5) },
	{},
}
local STARTS, WIPES = { 0.35, 2.15, 3.95 }, { 1.5, 3.3 }
local OEYE = Track.new({ { DONE, V(0, 42, -560) }, { 6.5, V(-150, 46, -120) }, { 7.8, V(-96, 34, -110) }, { 9.8, V(64, 44, -130) } })
local OFOV = Track.new({ { DONE, 11.5 }, { 6.3, 52 }, { 9.8, 54 } })

local function stem(name: string): string
	return if string.sub(name, 1, 4) == "Shin" then "Leg" .. string.sub(name, 5) elseif string.sub(name, 1, 4) == "Eyes" then "Head" else name
end

Tales.Oddle = {
	Name = "Oddle", Theme = "Tale", Size = 3, Tone = "ff8fc6", Mist = "f6ead0", Colors = { "ff8fc6", "ffc93a", "7ad8c8", "ffffff" }, Grab = "Chimes",
	Long = 9.8, From = 3.9, Title = 6.4,
	Scatter = {
		{ Names = { "StoryBooks", "StoryQuill", "StoryPinwheel", "StoryInk", "StoryCurl", "StoryHeart" }, Count = 30, Near = 190, Far = 560, Size = { 2.4, 4 }, Seed = 15, Lane = 70 },
	},
	Setup = function(s: any)
		s.Sheet, s.Lines = D.solid(s, V(560, 250, 4), "efe2c4", Enum.Material.Neon), {}
		s.Mat = D.solid(s, V(560, 2, 620), "e6d6b2", Enum.Material.Neon)
		for index = 1, 9 do
			s.Lines[index] = D.solid(s, V(560, 1, 4.4), "9ab8e6", Enum.Material.Neon)
		end
		s.Rubber, s.Pencil = D.extra(s, "StoryRubber", 0, -900, 0, 4), D.extra(s, "StoryPencils", 0, -900, 0, 1.2)
		s.Ghost = {}
	end,
	Cam = function(t: number): (Vector3, Vector3, number, number)
		if t < DONE then
			return V(0, 42, -560), V(0, 42, 0), 11.5, 0
		end
		return at(OEYE, t), V(0, 42 - 6 * D.span(t, 6, 7), -14 * D.span(t, 6, 7)), at(OFOV, t), 0.05 * D.hump((t - DONE) / 1.4)
	end,
	Play = function(s: any, t: number, dt: number)
		local high = s.Giant.High
		local fall = D.span(t, 6, 6.7)
		local sheet = s.At * C(0, 0, 40) * CFrame.Angles(fall * PI / 2, 0, 0)
		Mover.put(s.Sheet, sheet * C(0, 125, 0))
		for index, line in s.Lines do
			Mover.put(line, sheet * C(0, index * 26 - 4, 0))
		end
		Mover.put(s.Mat, s.At * C(0, -0.8 - 3 * fall, -268))
		local still = math.floor(t / BEAT) * BEAT
		local round = if t < STARTS[2] then 1 elseif t < STARTS[3] then 2 else 3
		if t < DONE then
			local jig = math.floor(t / BEAT) % 2 * 2 - 1
			s.Giant:face(if round == 3 and t > 5.1 then "Open" else "Shut")
			s.Giant:pose(s.At * CFrame.Angles(0, 0, jig * 0.012), Gait.stand(0))
			local order, wrong = SCRAWL[round], WRONG[round]
			local shown, last = (still - STARTS[round]) / BEAT, nil :: string?
			local wipe = WIPES[round]
			local sweep = if wipe then (still - wipe) / 0.55 else -1
			local edge = -1.9 * high + math.clamp(sweep, 0, 1) * 3.8 * high
			for index, key in order do
				if shown >= index - 0.01 then
					last = key
				end
			end
			for _, bone in s.Giant.Bones do
				local key = stem(bone.Name)
				local from = s.Giant.At[bone.Name] * bone.Centre
				local spot = s.At:ToObjectSpace(from)
				local bend = wrong[key]
				if bend then
					local pivot: CFrame = C(s.At:PointToObjectSpace(s.Giant.At[key].Position) :: Vector3)
					spot = C(bend.Position * (high * 0.5)) * pivot * bend.Rotation * pivot:Inverse() * spot
				end
				local index = table.find(order, key) or 1
				local seen = shown >= index - 0.01 and not (sweep >= 0 and -spot.X < edge)
				Mover.put(bone.Part, if seen then s.At * spot else GONE)
				if key == last and bone.Name == key then
					s.Mark = spot.Position
				end
			end
			local busy = last ~= nil and shown < #order + 1.5
			D.move(s.Pencil, if busy and s.Mark then s.At * C(s.Mark + V(0, 0, -30)) * CFrame.Angles(0, 0, 2.35 + jig * 0.12) * C(0, -38, 0) else GONE)
			D.move(s.Rubber, if sweep >= 0 and sweep <= 1.05 then s.At * C(-edge, 30 + jig * 9, -30) * CFrame.Angles(0, 0, 0.5) else GONE)
			if last ~= s.Drawn then
				s.Drawn = last
				if last then
					Audio.play("Tink", 0.9 + math.random() * 0.3, 0.5)
				end
			end
			for _, when in WIPES do
				if D.at(s, when) then
					Audio.play("Swish", 0.8, 0.8)
				end
			end
			Mover.put(s.Character and s.Character.PrimaryPart or s.Sheet, if s.Character and s.Character.PrimaryPart then GONE else sheet * C(0, 125, 0))
		else
			D.move(s.Pencil, GONE)
			D.move(s.Rubber, GONE)
			local wake = D.hump((t - DONE) / 0.7)
			local trot = D.span(t, 6.5, 6.9) * (1 - D.span(t, 9, 9.3))
			local p = t * 11
			local shape = Gait.mix(Gait.stand(t), Gait.gallop(p, 0.9), trot)
			Gait.add(shape, "Body", V(0, math.sin(t * 42) * 0.18 * wake, 0))
			Gait.add(shape, "Head", V(0, -math.sin(t * 42) * 0.3 * wake, math.sin(t * 3) * 0.1))
			s.Giant:face(if t > 9.35 and t < 9.5 then "Shut" else "Open")
			s.Giant:act(s.At * C(0, math.abs(math.sin(p)) * 7 * trot, -14 * D.span(t, 6, 7)) * CFrame.Angles(0, 0.35 * trot, 0), shape, dt)
			D.hang(s, V(0.2, -1 + trot * 0.5, 0.3 + trot), t)
		end
		if D.at(s, DONE) then
			Audio.play("Leap", 1.2, 0.8)
			D.chunks(s, V(0, 30, 0), 24, 4, 50, 50, 26, s.Colors)
		end
		if D.at(s, 6.05) then
			Audio.play("Page", 0.7, 1)
		end
		if D.at(s, 6.7) then
			Audio.play("Glory", 1.15, 0.8)
			Fx.burst("Smoke", s.At * V(0, 4, 200), 14, "fff8e6")
		end
	end,
}

local STRIKE, WALK = 3.2, 5.2
local KEYE = Track.new({ { 0, V(0, 118, -470) }, { STRIKE, V(0, 118, -430) }, { 4, V(0, 104, -400) }, { WALK, V(0, 46, -110) }, { 6.6, V(-40, 42, -104) }, { 8, V(-100, 42, -14) }, { 8.7, V(-100, 42, 10) }, { 10.2, V(-84, 44, -74) } })
local KLOOK = Track.new({ { 0, V(0, 118, 0) }, { STRIKE, V(0, 118, 0) }, { WALK, V(0, 46, 20) }, { 6.6, V(0, 40, 0) }, { 8, V(0, 36, 10) }, { 8.7, V(0, 36, 14) }, { 10.2, V(0, 38, 2) } })

local SHELF: { { any } } = {
	{ "StoryBooks", -150, 90, 3 }, { "StoryQuill", 140, 130, 3 }, { "StoryPinwheel", -70, 210, 3 }, { "StoryInk", 90, 230, 3 }, { "StoryHeart", 210, 60, 3 }, { "StoryCastle", 0, 420, 4 },
	{ "StoryCurl", -240, 190, 3 }, { "StoryBooks", 250, 200, 3.4 }, { "StoryPinwheel2", 170, -70, 3 }, { "StoryQuill2", -190, 290, 3.4 }, { "StoryCloud", 190, 360, 4 }, { "StoryMoon", -150, 400, 4 },
}

Tales.Clockoo = {
	Name = "Clockoo", Theme = "Tale", Size = 3, Tone = "ff8a5a", Mist = "f6ead0", Colors = { "ff6a5a", "ffc93a", "7ad84a", "fff3d2" }, Grab = "Chimes",
	Long = 10.2, From = WALK, Title = 6.8,
	Setup = function(s: any)
		s.Doors, s.Walls = {}, {}
		for side = -1, 1, 2 do
			local rows = { { D.solid(s, V(130, 260, 6), "fffdf4"), C(-side * 65, 0, 0) }, { D.solid(s, V(6, 260, 8), "ffc93a"), C(-side * 4, 0, 0) } }
			for hour = 0, 5 do
				local turn = math.rad(hour * 30 + 15) * side
				local big = hour == 2 or hour == 3
				table.insert(rows, { D.solid(s, V(8, if big then 30 else 20, 4), if big then "e2483f" else "2a2140"), C(side * -130, 0, -4) * CFrame.Angles(0, 0, -turn) * C(0, 104, 0) })
			end
			s.Doors[side] = rows
			s.Walls[side] = D.solid(s, V(420, 420, 20), "a8603a")
			s.Walls[side * 2] = D.solid(s, V(16, 290, 26), "ffc93a")
			s.Walls[side * 3] = D.solid(s, V(300, 90, 20), "86472a")
			s.Walls[side * 4] = D.solid(s, V(290, 16, 26), "ffc93a")
		end
		for _, row in SHELF do
			D.extra(s, row[1], row[2], 0, row[3], row[4], row[2] * 0.01)
		end
		s.Long, s.Short, s.Pin = D.solid(s, V(8, 104, 4), "2a2140"), D.solid(s, V(12, 70, 4), "2a2140"), disc(s, 26, "e2483f")
	end,
	Cam = function(t: number): (Vector3, Vector3, number, number)
		return at(KEYE, t), at(KLOOK, t), 46, 0
	end,
	Play = function(s: any, t: number, dt: number)
		local front = s.At * C(0, 118, -170)
		local shown = t < WALK - 0.1
		local swing = D.span(t, STRIKE, STRIKE + 0.9)
		for side = -1, 1, 2 do
			local hinge = front * C(side * 130, 0, 0) * CFrame.Angles(0, side * swing * 1.9, 0)
			for _, row in s.Doors[side] do
				Mover.put(row[1], if shown then hinge * row[2] else GONE)
			end
			Mover.put(s.Walls[side], if shown then front * C(side * 350, 0, 4) else GONE)
			Mover.put(s.Walls[side * 2], if shown then front * C(side * 138, 0, 0) else GONE)
			Mover.put(s.Walls[side * 3], if shown then front * C(0, side * 182, 4) else GONE)
			Mover.put(s.Walls[side * 4], if shown then front * C(0, side * 138, 0) else GONE)
		end
		local beat = t / 0.4
		local whole = math.floor(beat)
		local ticks = math.min(whole + D.ease(math.clamp((beat - whole) * 2.6, 0, 1)), 7)
		local left = 7 - ticks
		local hand = front * C(0, 0, -9)
		Mover.put(s.Long, if swing <= 0 then hand * CFrame.Angles(0, 0, math.rad(left * 30)) * C(0, 44, 0) else GONE)
		Mover.put(s.Short, if swing <= 0 then hand * C(0, 0, 1) * CFrame.Angles(0, 0, math.rad(left * 9)) * C(0, 28, 0) else GONE)
		Mover.put(s.Pin, if swing <= 0 then hand * C(0, 0, -2) * CFrame.Angles(0, PI / 2, 0) else GONE)
		if t < 2.9 and whole ~= s.Tick then
			s.Tick = whole
			Audio.play(if whole % 2 == 0 then "Tink" else "Knock", 1.2, 0.5)
		end
		local hop = math.clamp((t - 4.1) / 0.55, 0, 4)
		local lift = math.sin((hop % 1) * PI)
		local away = 150 - 37.5 * (math.floor(hop) + D.ease(hop % 1))
		local calm = D.span(t, 6.3, 6.8)
		local sway = math.sin(t * 4.2)
		local shape = Gait.stand(t)
		Gait.add(shape, "Head", V(-0.3 * lift, sway * 0.16 * calm, sway * 0.1))
		Gait.add(shape, "Tail", V(0.1, sway * 0.5, 0))
		s.Giant:face(if t < STRIKE + 0.3 or (t > 8.9 and t < 9.05) then "Shut" else "Open")
		s.Giant:act(D.place(s, 0, lift * 16, away, 0, 0, sway * 0.03 * calm), shape, dt)
		D.hang(s, V(sway * 0.5, -1, 0.3), t)
		if D.at(s, STRIKE) then
			Audio.play("Chimes", 1, 1)
			D.chunks(s, V(0, 110, -150), 26, 5, 50, 70, 40, s.Colors)
		end
		for index = 1, 4 do
			if D.at(s, 4.1 + index * 0.55) then
				Audio.play("Knock", 0.8 + index * 0.1, 0.8)
				Fx.burst("Smoke", s.At * V(0, 3, 150 - 37.5 * index), 8, "fff8e6")
			end
		end
		if D.at(s, 6.4) then
			Audio.play("Glory", 1.1, 0.8)
		end
	end,
}

local POPS = {
	{ "StoryCastle", -150, 110, 2.6 }, { "StoryBooks", 150, 120, 3 }, { "StoryQuill", -220, 20, 2.6 }, { "StoryQuill2", 222, 30, 2.6 }, { "StoryMoon", -62, 168, 2.4 }, { "StoryCloud", 64, 168, 2.4 },
	{ "StoryPinwheel", -215, -90, 2 }, { "StoryPinwheel2", 215, -84, 2 }, { "StoryHeart", 130, -130, 1.6 }, { "StoryBoat", -130, -130, 2 },
}
local RISE, BLOOM, RUN, LEAP = 2.5, 4.2, 5.4, 9.2
local UEYE = Track.new({
	{ 0, V(0, 120, -210) }, { 1.6, V(0, 70, -170) }, { 3.4, V(-40, 36, -150) }, { 4.6, V(30, 40, -170) }, { 5.8, V(60, 46, -190) }, { 7, V(-40, 84, -250) }, { 8.3, V(0, 420, -760) }, { 9.3, V(0, 330, -900) }, { 10.2, V(0, 60, -760) }, { 12, V(14, 44, -716) },
})
local ULOOK = Track.new({ { 0, V(0, 20, 20) }, { 1.6, V(0, 6, 0) }, { 3.4, V(0, 40, 0) }, { 5.8, V(0, 44, 20) }, { 7, V(0, 40, 20) }, { 8.3, V(0, 0, -40) }, { 9.3, V(0, 40, -140) }, { 10.2, V(0, 40, -560) }, { 12, V(0, 34, -560) } })

Tales.Unwritten = {
	Name = "Unwritten", Theme = "Desk", Size = 3, Tone = "ffc93a", Mist = "f6ead0", Colors = BITS, Grab = "Harp",
	Long = 12, From = RUN, Title = 6, Slow = { { LEAP + 0.2, LEAP + 0.7, 0.45 } },
	Setup = function(s: any)
		s.Book = {}
		local function slab(size: Vector3, x: number, y: number, z: number, color: string)
			local part = D.solid(s, size, color)
			Mover.put(part, s.At * C(x, y, z))
			return part
		end
		slab(V(620, 10, 430), 0, -25, 0, "2b3a94")
		for side = -1, 1, 2 do
			slab(V(290, 20, 400), side * 147, -10.2, 0, "dccba2")
			slab(V(3, 20, 400), side * 293.6, -10.4, 0, "ffc93a")
			for index = 1, 9 do
				slab(V(250, 0.5, 2.5), side * 150, 0, 190 - index * 38, "8fb0e0")
			end
		end
		slab(V(3, 0.6, 400), 0, 0, 0, "d8c49a")
		slab(V(3600, 20, 2600), 0, -40, 0, "b06c42")
		for index = -3, 3 do
			slab(V(3600, 1, 5), 0, -29.9, index * 260, "8c5232")
		end
		D.extra(s, "StoryInk", 480, -30, 180, 9)
		D.extra(s, "StoryPencils", -520, -30, 220, 11)
		D.extra(s, "StoryRubber", -430, -30, -260, 9, 0.5)
		D.extra(s, "StoryCurl", 420, -30, -260, 9, -0.6)
		s.Sheet, s.Blot, s.Drop = D.solid(s, V(290, 1.5, 400), "d2bf92"), disc(s, 1, "1b2150"), D.ball(s, 14, "1b2150")
		s.Pops = {}
		for index, row in POPS do
			s.Pops[index] = D.extra(s, row[1] :: string, 0, -900, 0, row[4] :: number)
		end
	end,
	Cam = function(t: number): (Vector3, Vector3, number, number)
		return at(UEYE, t), at(ULOOK, t), 54, 0
	end,
	Play = function(s: any, t: number, dt: number)
		local high = s.Giant.High
		local turn = D.span(t, 0.1, 1.5)
		Mover.put(s.Sheet, if turn < 1 then s.At * C(0, 1, 0) * CFrame.Angles(0, 0, -turn * PI) * C(-146, 0, 0) else GONE)
		local fall = math.clamp((t - 1.5) / 0.45, 0, 1)
		Mover.put(s.Drop, if t > 1.5 and fall < 1 then s.At * C(0, 130 * (1 - fall * fall), 0) else GONE)
		local pool = 150 * D.out((t - 1.95) / 0.9) * (1 - D.span(t, BLOOM, BLOOM + 0.5))
		if pool > 1 then
			lay(s, s.Blot, 0, 0.4, 0, pool)
		else
			Mover.put(s.Blot, GONE)
		end
		for index, rows in s.Pops do
			local row = POPS[index]
			local k = pop((t - BLOOM - 0.05 - index * 0.09) / 0.5)
			D.move(rows, if k > 0 then s.At * C(row[2] :: number, 0, row[3] :: number) * CFrame.Angles((1 - k) * PI / 2, 0, 0) else GONE)
			if D.at(s, BLOOM + 0.05 + index * 0.09) and index % 2 == 1 then
				Audio.play("Page", 1 + index * 0.05, 0.5)
			end
		end
		if t < RISE then
			s.Giant:hide()
		else
			local up = D.out((t - RISE) / 1.1)
			local raw = t < BLOOM
			s.Giant:ink(if raw then PAPER else nil, if raw then INK else nil)
			s.Giant:rim(if raw then INK else nil)
			local spot, yaw, shape = V(0, (up - 1) * high * 1.05, 0), 0, Gait.stand(t)
			local roll = 0
			if t > RUN and t < LEAP then
				local k = D.span(t, RUN, RUN + 0.5) * (1 - D.span(t, LEAP - 0.5, LEAP))
				local a = -PI / 2 + (t - RUN) / (LEAP - RUN) * PI * 4
				spot = V(math.cos(a) * 74, 0, math.sin(a) * 74 + 36) * k
				yaw = -a + PI
				yaw *= D.span(t, RUN, RUN + 0.3)
				shape = Gait.gallop(s.Giant:walk(D.place(s, spot.X, 0, spot.Z, yaw), 0.95))
				roll = 0.12 * k
				if D.tick(s, "Hoof", 0.3, dt) then
					D.chunks(s, spot + V(0, 3, 0), 4, 4, 26, 16, 10, BITS)
					Audio.play("Hoof", 1, 0.5)
				end
			elseif t >= LEAP then
				local k = D.ease((t - LEAP) / 1)
				spot = V(0, math.sin(k * PI) * 150 - 30 * k, -560 * k)
				shape = if k < 1 then Gait.leap(Gait.gallop(t * 6, 0.2), 1 - k) else Gait.stand(t)
				local look = D.span(t, 10.3, 10.8)
				Gait.add(shape, "Head", V(-0.1 * look, 0, 0.16 * look))
			elseif raw and up >= 0.99 then
				Gait.add(shape, "Head", V(0, math.sin(t * 7) * 0.3, 0))
			end
			local flap = math.sin(t * (if t > LEAP then 9 else 4)) * 0.3
			shape.WingR, shape.WingL = V(0, 0, 0.2 + flap), V(0, 0, -0.2 - flap)
			s.Giant:face(if t > 11.1 and t < 11.28 then "Shut" else "Open")
			s.Giant:act(D.place(s, spot.X, spot.Y, spot.Z, yaw, 0, roll), shape, dt)
			if t > BLOOM then
				D.hang(s, V(0, -1, 0.5), t)
			end
		end
		for _, cue in { { 0.1, "Page", 0.6, 1 }, { 1.95, "Plunge", 1.5, 0.4 }, { RISE, "Riser", 1.2, 0.5 }, { BLOOM, "Glory", 1, 1 }, { 7.2, "Harp", 0.9, 0.8 }, { LEAP, "Leap", 0.8, 0.9 }, { LEAP + 1, "Stomp", 0.9, 0.8 }, { 11.1, "Chimes", 1.2, 0.7 } } do
			if D.at(s, cue[1] :: number) then
				Audio.play(cue[2] :: string, cue[3] :: number, cue[4] :: number)
			end
		end
		if D.at(s, BLOOM) then
			D.chunks(s, V(0, 20, 0), 34, 6, 90, 90, 40, BITS)
			Fx.shake(0.3)
		end
		if D.at(s, LEAP + 1) then
			Fx.burst("Smoke", s.At * V(0, -26, -560), 14, "f6ead0")
			Fx.shake(0.35)
		end
	end,
}

return Tales
