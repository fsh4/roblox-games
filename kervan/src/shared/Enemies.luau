--!strict
-- Night enemies (step 8e) and the weapons against them. Raiders are R15 people dressed from the avatar shop
-- (head scarves, bandit masks, robes) holding real Roblox gear; jackals are a small four-legged rig the clients
-- animate. Both come only at night, more the further the caravan has come and the more it carries. Fire and a
-- held torch keep jackals off; raiders go for people and for the camels' bags.
local Enemies = {}

export type Weapon = { kind: string, damage: number, reach: number, cooldown: number, gear: number, word: string }

Enemies.WEAPONS = {
	Club = { kind = "melee", damage = 15, reach = 7, cooldown = 0.55, gear = 13206984, word = "ATTACK" },
	Scimitar = { kind = "melee", damage = 24, reach = 8, cooldown = 0.5, gear = 71037076, word = "ATTACK" },
	Flintlock = { kind = "shot", damage = 60, reach = 90, cooldown = 2.8, gear = 17237675, word = "SHOOT" },
} :: { [string]: Weapon }
-- v27: every shot costs a round; a pouch of Ammo is this many, a gun you pick up comes with a few
Enemies.AMMO_POUCH = 6
Enemies.GUN_ROUNDS = 3
Enemies.MAX_ROUNDS = 60
-- seconds between two blows or shots; mul = the Marksman's quicker reload, guns only
function Enemies.cooldown(w: Weapon, mul: number?): number
	return if w.kind == "shot" then w.cooldown * (mul or 1) else w.cooldown
end
-- v22: bare hands when nothing in hand is a weapon. The PUNCH button shows when an enemy is this close; each
-- punch costs stamina.
Enemies.FIST = { kind = "melee", damage = 8, reach = 5.5, cooldown = 0.5, gear = 0, word = "PUNCH" } :: Weapon
Enemies.FIST_STAMINA = 9
Enemies.FIST_SHOW = 15
Enemies.LAG_SLACK = 2.5 -- studs of reach forgiven for a locked target (it moved while the blow was on the wire)
Enemies.CONE = 0.35 -- a swing reaches what is in front of you: cos of the half angle

Enemies.RAIDER = {
	health = 70,
	walk = 10,
	run = 17,
	damage = 19,
	reach = 5.5,
	cooldown = 1.1,
	thief = 0.4, -- share of raiders that go for the camels' bags
	stealReach = 7,
	stealTime = 1.6,
}

-- v27: raiders with guns (Dead Rails outlaws): they hold off and shoot after a short aim you can see coming.
-- Near the end of the road some come riding camels and circle the caravan, now and then even by day.
Enemies.GUNMAN = {
	share = 0.15, -- share of raiders with a gun on the first night (grows each night, see nightScale)
	near = 14, -- they hold between near and far from their target
	far = 32,
	reach = 75,
	cooldown = 3.4,
	aim = 0.8, -- seconds between raising the gun and the shot
	damage = 16,
}
Enemies.RIDER = {
	from = 0.55, -- share of the road after which riders come
	chance = 0.4, -- a night raid past that point comes mounted this often
	health = 200, -- a flintlock (60) needs 4 shots; not raised by the night scale
	camelHealth = 240, -- their camels can be shot too: down to 0 and the rider is thrown
	melee = 1.6, -- a blade or club pulls a rider from the saddle: a scimitar takes 6 swings, a club 9
	fist = 2.5, -- a punch: 10 of them
	group = { 2, 3 }, -- riders never come alone
	spread = 7, -- each rider of a group circles this much further out than the one before
	flee = 26, -- a riderless camel bolts this fast away from people
	fleeFor = 30, -- and is gone when out of sight or after this long
	speed = 30, -- a galloping camel (34) can outrun them
	gap = 24, -- they circle this far out
	dayFrom = 0.65,
	dayEvery = { 150, 260 }, -- seconds between day ambush rolls
	dayChance = 0.4,
	dayLife = 80, -- a day ambush gives up after this
}

-- where a rider heads: a spot on a circle round where its target will be, a little ahead of where it is now
function Enemies.riderPoint(pos: Vector3, target: Vector3, vel: Vector3, side: number, gap: number?): Vector3
	local out = Vector3.new(pos.X - target.X, 0, pos.Z - target.Z)
	out = if out.Magnitude > 0.1 then out.Unit else Vector3.new(1, 0, 0)
	local turn = CFrame.Angles(0, side * 0.5, 0)
	return target + Vector3.new(vel.X, 0, vel.Z) * 0.8 + turn:VectorToWorldSpace(out) * (gap or Enemies.RIDER.gap)
end

-- how many riders come at once: 2, or 3 now and then (always 3 for a big caravan)
function Enemies.riderGroup(players: number, r: number): number
	local G = Enemies.RIDER.group
	if players >= 3 or r < 0.4 then
		return G[2]
	end
	return G[1]
end

-- what one blow or shot takes from a rider in the saddle
function Enemies.riderDamage(w: Weapon): number
	if w.kind ~= "melee" then
		return w.damage
	end
	return w.damage * (if w == Enemies.FIST then Enemies.RIDER.fist else Enemies.RIDER.melee)
end

-- how likely a shot lands: far, fast-moving targets and shooting from a running camel all miss more
function Enemies.hitChance(dist: number, targetSpeed: number, mounted: boolean): number
	local c = 0.82 - dist / 110 - targetSpeed / 90 - (if mounted then 0.12 else 0)
	return math.clamp(c, 0.12, 0.8)
end

-- each night is harder than the last: faster jackals, tougher and more raiders, more of them with guns
function Enemies.nightScale(night: number)
	local k = math.max(0, night - 1)
	return {
		speed = math.min(1 + 0.06 * k, 1.4),
		health = math.min(1 + 0.1 * k, 1.6),
		count = math.min(1 + 0.2 * k, 2),
		guns = math.min(Enemies.GUNMAN.share + 0.1 * k, 0.55),
	}
end

Enemies.JACKAL = {
	health = 30,
	speed = 21,
	damage = 13,
	reach = 3.3, -- centre to centre, measured to where the target will be `lead` seconds on
	lead = 0.12, -- the server sees a running player this far in the past: aim at where they really are
	contact = 2.5, -- a biting jackal is pulled in to this distance so every screen sees the teeth touch
	cooldown = 0.85,
	ring = 15, -- they circle this far out and dart in
	chase = 7, -- seconds a lunging jackal keeps after its target before it circles again
	stay = 0.7, -- chance a jackal keeps biting instead of backing off after a bite
	fire = 24, -- no jackal comes this close to a burning fire
	torch = 13, -- or to someone holding a torch
	sprint = 30, -- v28: a target riding off at chaseFrom or faster gets the whole pack after it at this pace
	chaseFrom = 18,
	chaseUntil = 12,
	sprintFor = 9, -- seconds a jackal holds the sprint before it has to drop to its trot for tired seconds
	tired = 4,
	giveUp = 110, -- a rider this far ahead has got away
}

-- v28: when the night's jackals are all dead early and everyone still standing is above minHealth, a fresh pair
-- comes after a short wait, as long as more than minHours of night are left
Enemies.REFILL = { count = 2, minHealth = 0.2, minHours = 1, wait = { 14, 24 } }

-- hours of night left at hour h (night runs 19:00 to 05:30)
function Enemies.nightLeft(h: number): number
	if h >= 19 then
		return 24 - h + 5.5
	elseif h < 5.5 then
		return 5.5 - h
	end
	return 0
end

-- should a fresh pair come: nothing left to send, none alive, night not nearly over, nobody badly hurt
function Enemies.refill(left: number, alive: number, lowestHealth: number, hour: number): boolean
	return left <= 0 and alive <= 0 and lowestHealth > Enemies.REFILL.minHealth and Enemies.nightLeft(hour) > Enemies.REFILL.minHours
end

-- where a chasing jackal runs: a little ahead of a moving target and off to one side, so the pack flanks the camel
function Enemies.chasePoint(tpos: Vector3, vel: Vector3, slot: number): Vector3
	local flat = Vector3.new(vel.X, 0, vel.Z)
	if flat.Magnitude < 0.5 then
		return tpos
	end
	local side = flat.Unit:Cross(Vector3.yAxis) * (if slot % 2 == 0 then 3.5 else -3.5)
	return tpos + flat * 0.35 + side
end

Enemies.SPAWN = { near = 55, far = 80, gone = 150, firstJackals = 0.12, firstRaiders = 0.3 }

Enemies.ANIMS = {
	-- v25: raiders' own clips (tools/anim/CombatClips.luau, uploaded through Open Cloud)
	idle = 128719295679435,
	walk = 105202483660396,
	run = 136690311665280,
	slash = 98570034970777,
	flinch = 91321825663534,
	lunge = 522638767,
	-- the player's own weapon clips
	bladeSlash1 = 118169943969028,
	bladeSlash2 = 132062279690486,
	bladeThrust = 84061745041433,
	clubSmash = 105921922381036,
	gunFire = 74386936190368,
	gunReload = 107286287874623,
	sit = 2506281703, -- Roblox's default R15 sit: a raider in the saddle
	-- 8d2: our own R15 punch clips (tools/anim/punch.luau)
	punch1 = 100110439016675, -- right jab
	punch2 = 132728231705297, -- left hook
}

-- each weapon's swings in order; the combo goes round, and resets after a pause
Enemies.COMBO = ({
	Scimitar = { "bladeSlash1", "bladeSlash2", "bladeThrust" },
	Club = { "clubSmash", "bladeSlash2" },
	Flintlock = { "gunFire" },
} :: any) :: { [string]: { string } }
Enemies.COMBO_RESET = 1.4

-- how fast (studs a second) the raiders' walk and run loops travel at speed 1, so their feet do not slide
Enemies.STRIDE = { walk = 9, run = 17 }

-- what raiders wear: every look is real avatar-shop items, picked at random per raider
Enemies.HATS = {
	78470819073142, -- black keffiyeh turban
	16219963028, -- black Arabian head scarf
	12268509034, -- red Yemeni head scarf
	92597606520628, -- desert sandblasting hood
}
Enemies.FACES = {
	17695667, -- Desert World Bandit (Roblox)
	20642008, -- Bandit bandana (Roblox)
}
Enemies.CLOTHES = {
	{ shirt = 10186227415, pants = 106692209080393 },
	{ shirt = 117233850870346, pants = 106692209080393 },
}
Enemies.SKIN = { { 160, 112, 76 }, { 124, 84, 58 }, { 196, 148, 104 } }
Enemies.RAIDER_GEAR = { 12187431, 71037076, 38326803 } -- scimitars and a tribal spear (Roblox)

-- what falls when an enemy goes down: weights
Enemies.DROPS = {
	Raider = { DriedMeat = 3, Waterskin = 2, Bandage = 2, FeedSack = 2, Scimitar = 1, Flintlock = 0.35, Ammo = 2.5, [""] = 2 },
	Gunman = { Ammo = 5, Flintlock = 0.6, DriedMeat = 1, Bandage = 1, [""] = 1 },
	Jackal = { Fur = 2, DryGrass = 2, FeedSack = 1, DriedMeat = 1.5, [""] = 1.5 },
	Scorpion = { [""] = 1 },
	-- v49 raiders at the city gate always leave something to fight with (and a pouch of shot besides)
	Siege = { Ammo = 3, Flintlock = 1.4, Scimitar = 1.2 },
} :: { [string]: { [string]: number } }

-- 8d2: the day's scorpions (they sting camels, not people)
Enemies.SCORPION = {
	notice = 11, -- a camel this close wakes it
	reach = 3.4, -- sting range to the camel's centre
	lose = 34, -- the camel got this far: give up
	chase = 14, -- seconds of chasing at most
	cooldown = 1.6,
	stings = 2,
	wound = 22,
	life = 90, -- an unnoticed one goes after this (if nobody is near)
	every = { 70, 120 },
	max = 3,
	come = 40, -- seconds it keeps coming before it gives up and burrows off
	farSight = 70, -- out of view counts only this far out
	cone = 0.3, -- and outside this view cone (cos of the half angle)
}

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- how many come tonight: share = how far along the road (0..1), chill = how cold the night runs (0..1),
-- players = people still standing, cargo = silver value of what the camels carry. Returns jackals, raiders.
function Enemies.jackalCap(players: number): number
	return math.min(4 + math.max(1, players) * 3, 14)
end

-- how many jackals run in one pack: a bigger party meets bigger packs
function Enemies.packSize(players: number, roll: number): number
	local lo = math.min(2 + math.max(1, players) - 1, 5)
	local hi = math.min(lo + 2, 6)
	return lo + math.min(math.floor(roll * (hi - lo + 1)), hi - lo)
end

function Enemies.budget(share: number, chill: number, players: number, cargo: number, night: number?): (number, number)
	players = math.max(1, players)
	local more = Enemies.nightScale(night or 1).count
	local crowd = 1 + (players - 1) * 0.5
	-- v25: jackals scale with the party from the first night (2 people: about 5 at once)
	local pack = 1 + (players - 1) * 1.25
	-- v31: every night has jackals, a small pack at the very start of the road and more further on
	local jackals = math.floor((2 + 3 * smooth((share - Enemies.SPAWN.firstJackals) / 0.6) * (0.7 + 0.3 * chill)) * pack + 0.5)
	local raiders = 0
	if share >= Enemies.SPAWN.firstRaiders then
		local greed = smooth(cargo / 900)
		raiders = math.floor(1 + (2 * smooth((share - Enemies.SPAWN.firstRaiders) / 0.6) + 2 * greed) * crowd + 0.25)
	end
	return math.min(math.floor(jackals * more + 0.5), math.floor(Enemies.jackalCap(players) * more)), math.min(math.floor(raiders * more + 0.5), math.floor(6 * more))
end

-- a jackal at pos is afraid when a fire burns near or someone near holds a torch
function Enemies.afraid(pos: Vector3, fires: { Vector3 }, torches: { Vector3 }): Vector3?
	for _, f in fires do
		local d = Vector3.new(pos.X - f.X, 0, pos.Z - f.Z)
		if d.Magnitude < Enemies.JACKAL.fire then
			return f
		end
	end
	for _, t in torches do
		local d = Vector3.new(pos.X - t.X, 0, pos.Z - t.Z)
		if d.Magnitude < Enemies.JACKAL.torch then
			return t
		end
	end
	return nil
end

-- can a jackal at `from` bite a target at `to` moving at `vel`? (flat distance to the target's position a moment on)
function Enemies.canBite(from: Vector3, to: Vector3, vel: Vector3): boolean
	local J = Enemies.JACKAL
	local at = to + Vector3.new(vel.X, 0, vel.Z) * J.lead
	return Vector3.new(at.X - from.X, 0, at.Z - from.Z).Magnitude <= J.reach
end

-- melee: is the target inside the swing (in reach and in front of where you face)?
function Enemies.inSwing(from: Vector3, look: Vector3, to: Vector3, reach: number): boolean
	local d = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local m = d.Magnitude
	if m > reach then
		return false
	end
	if m < 2 then
		return true
	end
	local f = Vector3.new(look.X, 0, look.Z)
	if f.Magnitude < 1e-3 then
		return false
	end
	return d.Unit:Dot(f.Unit) >= Enemies.CONE
end

-- a weighted pick from a drop table with a 0..1 roll; "" means nothing
function Enemies.pick(weights: { [string]: number }, roll: number): string?
	local total = 0
	local keys: { string } = {}
	for k, w in weights do
		total += w
		table.insert(keys, k)
	end
	table.sort(keys)
	local x = roll * total
	for _, k in keys do
		x -= weights[k]
		if x <= 0 then
			return if k == "" then nil else k
		end
	end
	return nil
end

-- the jackal rig: parts (size, offset from the root, colour) and the joints the clients drive
Enemies.JACKAL_PARTS = {
	{ name = "Body", size = { 1.0, 0.95, 2.3 }, at = { 0, 0.2, 0.15 }, tone = 1, joint = "HumanoidRootPart" },
	{ name = "Saddle", size = { 0.74, 0.14, 1.9 }, at = { 0, 0.66, 0.15 }, tone = 6, weld = "Body" },
	{ name = "Belly", size = { 0.8, 0.22, 2.0 }, at = { 0, -0.2, 0.05 }, tone = 2, weld = "Body" },
	{ name = "Chest", size = { 1.1, 1.15, 1.0 }, at = { 0, 0.3, -1.05 }, tone = 1, joint = "Body", pivot = { 0, 0.3, -0.6 } },
	{ name = "Ruff", size = { 0.8, 0.7, 0.3 }, at = { 0, 0.05, -1.5 }, tone = 2, weld = "Chest" },
	{ name = "Neck", size = { 0.66, 0.9, 0.7 }, at = { 0, 0.85, -1.42 }, rot = { -35, 0, 0 }, tone = 1, weld = "Chest" },
	{ name = "Head", size = { 0.8, 0.75, 0.85 }, at = { 0, 1.32, -1.85 }, tone = 1, joint = "Chest", pivot = { 0, 0.98, -1.5 } },
	{ name = "Snout", size = { 0.42, 0.36, 0.7 }, at = { 0, 1.2, -2.55 }, tone = 1, weld = "Head" },
	{ name = "Jaw", size = { 0.36, 0.14, 0.58 }, at = { 0, 0.98, -2.46 }, tone = 2, weld = "Head" },
	{ name = "Nose", size = { 0.2, 0.16, 0.12 }, at = { 0, 1.3, -2.92 }, tone = 4, weld = "Head" },
	{ name = "EarL", size = { 0.34, 0.78, 0.12 }, at = { -0.25, 1.98, -1.72 }, rot = { 0, 0, 12 }, tone = 1, weld = "Head" },
	{ name = "EarR", size = { 0.34, 0.78, 0.12 }, at = { 0.25, 1.98, -1.72 }, rot = { 0, 0, -12 }, tone = 1, weld = "Head" },
	{ name = "InEarL", size = { 0.2, 0.5, 0.06 }, at = { -0.25, 1.92, -1.79 }, rot = { 0, 0, 12 }, tone = 2, weld = "Head" },
	{ name = "InEarR", size = { 0.2, 0.5, 0.06 }, at = { 0.25, 1.92, -1.79 }, rot = { 0, 0, -12 }, tone = 2, weld = "Head" },
	{ name = "EyeL", size = { 0.13, 0.11, 0.06 }, at = { -0.22, 1.44, -2.28 }, tone = 5, weld = "Head" },
	{ name = "EyeR", size = { 0.13, 0.11, 0.06 }, at = { 0.22, 1.44, -2.28 }, tone = 5, weld = "Head" },
	{ name = "Tail1", size = { 0.3, 0.3, 0.8 }, at = { 0, 0.45, 1.6 }, tone = 1, joint = "Body", pivot = { 0, 0.55, 1.25 } },
	{ name = "Tail2", size = { 0.36, 0.36, 0.8 }, at = { 0, 0.25, 2.3 }, tone = 3, joint = "Tail1", pivot = { 0, 0.35, 1.95 } },
	{ name = "LegFL", size = { 0.26, 1.3, 0.3 }, at = { -0.33, -0.65, -1.1 }, tone = 1, joint = "Chest", pivot = { -0.33, -0.05, -1.1 } },
	{ name = "LegFR", size = { 0.26, 1.3, 0.3 }, at = { 0.33, -0.65, -1.1 }, tone = 1, joint = "Chest", pivot = { 0.33, -0.05, -1.1 } },
	{ name = "LegBL", size = { 0.32, 1.3, 0.44 }, at = { -0.33, -0.65, 1.0 }, tone = 1, joint = "Body", pivot = { -0.33, -0.05, 1.0 } },
	{ name = "LegBR", size = { 0.32, 1.3, 0.44 }, at = { 0.33, -0.65, 1.0 }, tone = 1, joint = "Body", pivot = { 0.33, -0.05, 1.0 } },
	{ name = "PawFL", size = { 0.22, 0.6, 0.28 }, at = { -0.33, -1.53, -1.13 }, tone = 2, joint = "LegFL", pivot = { -0.33, -1.27, -1.1 } },
	{ name = "PawFR", size = { 0.22, 0.6, 0.28 }, at = { 0.33, -1.53, -1.13 }, tone = 2, joint = "LegFR", pivot = { 0.33, -1.27, -1.1 } },
	{ name = "PawBL", size = { 0.24, 0.6, 0.3 }, at = { -0.33, -1.53, 1.04 }, tone = 2, joint = "LegBL", pivot = { -0.33, -1.27, 1.0 } },
	{ name = "PawBR", size = { 0.24, 0.6, 0.3 }, at = { 0.33, -1.53, 1.04 }, tone = 2, joint = "LegBR", pivot = { 0.33, -1.27, 1.0 } },
}
Enemies.JACKAL_TONES = { { 176, 130, 82 }, { 224, 198, 152 }, { 52, 40, 32 }, { 24, 18, 16 }, { 255, 214, 120 }, { 104, 88, 72 } }
Enemies.JACKAL_ROOT = { 1.0, 1.0, 2.4 } -- the invisible collider every part hangs off
Enemies.JACKAL_FEET = 1.83 -- the root's centre this far above the ground puts the paws on it

return Enemies
