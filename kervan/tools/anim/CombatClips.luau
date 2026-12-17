-- Combat clips: the player's blade combo (forehand, backhand, thrust), the club's overhead smash, the flintlock's
-- shot (raise, fire, recoil) and reload, and the raiders' own idle, walk, run, slash and flinch.
-- Player clips key only the upper body so the legs keep walking under them; they start and end in the same hold
-- pose PoseController uses, so nothing pops when a clip starts or fades.
local Clip = require("./Clip")
local with = Clip.with

local C = {}

local HOLD = { RightUpperArm = { 50, 0, -6 }, RightLowerArm = { 42, 0, 0 }, RightHand = { 0, 0, 0 }, UpperTorso = { 0, 0, 0 }, Head = { 0, 0, 0 }, LeftUpperArm = { 0, 0, 0 }, LeftLowerArm = { 0, 0, 0 } }
local GUN = { RightUpperArm = { 35, 0, -6 }, RightLowerArm = { 30, 0, 0 }, RightHand = { 0, 0, 0 }, UpperTorso = { 0, 0, 0 }, Head = { 0, 0, 0 }, LeftUpperArm = { 0, 0, 0 }, LeftLowerArm = { 0, 0, 0 } }
C.HOLD, C.GUN = HOLD, GUN

C.BladeSlash1 = {
	name = "KervanBladeSlash1",
	priority = "Action",
	frames = {
		{ 0, HOLD },
		{ 0.1, with(HOLD, { UpperTorso = { 2, -30, 0 }, Head = { 0, 24, 0 }, RightUpperArm = { 150, 0, 38 }, RightLowerArm = { 62, 0, 0 }, RightHand = { 0, 0, 0 }, LeftUpperArm = { 28, 0, -14 }, LeftLowerArm = { 30, 0, 0 } }), "Linear" },
		{ 0.2, with(HOLD, { UpperTorso = { -8, 34, 0 }, Head = { -2, -28, 0 }, RightUpperArm = { 72, 0, -44 }, RightLowerArm = { 12, 0, 0 }, RightHand = { -70, 0, 0 }, LeftUpperArm = { -12, 0, -18 }, LeftLowerArm = { 20, 0, 0 } }), markers = { "Hit" } },
		{ 0.28, with(HOLD, { UpperTorso = { -8, 38, 0 }, Head = { -2, -30, 0 }, RightUpperArm = { 48, 0, -52 }, RightLowerArm = { 18, 0, 0 }, RightHand = { -60, 0, 0 }, LeftUpperArm = { -14, 0, -18 }, LeftLowerArm = { 20, 0, 0 } }) },
		{ 0.5, HOLD },
	},
}

C.BladeSlash2 = {
	name = "KervanBladeSlash2",
	priority = "Action",
	frames = {
		{ 0, HOLD },
		{ 0.1, with(HOLD, { UpperTorso = { 0, 30, 0 }, Head = { 0, -24, 0 }, RightUpperArm = { 96, 0, -68 }, RightLowerArm = { 78, 0, 0 }, LeftUpperArm = { 20, 0, -10 }, LeftLowerArm = { 40, 0, 0 } }), "Linear" },
		{ 0.21, with(HOLD, { UpperTorso = { -6, -32, 0 }, Head = { -2, 26, 0 }, RightUpperArm = { 92, 0, 44 }, RightLowerArm = { 6, 0, 0 }, RightHand = { -72, 0, 0 }, LeftUpperArm = { 10, 0, -26 }, LeftLowerArm = { 30, 0, 0 } }), markers = { "Hit" } },
		{ 0.29, with(HOLD, { UpperTorso = { -6, -36, 0 }, Head = { -2, 28, 0 }, RightUpperArm = { 80, 0, 58 }, RightLowerArm = { 10, 0, 0 }, RightHand = { -62, 0, 0 }, LeftUpperArm = { 10, 0, -26 }, LeftLowerArm = { 30, 0, 0 } }) },
		{ 0.52, HOLD },
	},
}

C.BladeThrust = {
	name = "KervanBladeThrust",
	priority = "Action",
	frames = {
		{ 0, HOLD },
		{ 0.13, with(HOLD, { UpperTorso = { 4, -24, 0 }, Head = { 0, 20, 0 }, RightUpperArm = { 10, 0, 14 }, RightLowerArm = { 82, 0, 0 }, RightHand = { -84, 0, 0 }, LeftUpperArm = { 40, 0, -20 }, LeftLowerArm = { 50, 0, 0 } }) },
		{ 0.22, with(HOLD, { UpperTorso = { -10, 22, 0 }, Head = { 6, -18, 0 }, RightUpperArm = { 88, 0, -4 }, RightLowerArm = { 4, 0, 0 }, RightHand = { -86, 0, 0 }, LeftUpperArm = { -20, 0, -14 }, LeftLowerArm = { 20, 0, 0 } }), "Linear", markers = { "Hit" } },
		{ 0.32, with(HOLD, { UpperTorso = { -10, 20, 0 }, Head = { 6, -16, 0 }, RightUpperArm = { 86, 0, -4 }, RightLowerArm = { 6, 0, 0 }, RightHand = { -84, 0, 0 }, LeftUpperArm = { -20, 0, -14 }, LeftLowerArm = { 20, 0, 0 } }) },
		{ 0.56, HOLD },
	},
}

C.ClubSmash = {
	name = "KervanClubSmash",
	priority = "Action",
	frames = {
		{ 0, HOLD },
		{ 0.14, with(HOLD, { UpperTorso = { 10, -12, 0 }, Head = { 6, 8, 0 }, RightUpperArm = { 172, 0, 12 }, RightLowerArm = { 64, 0, 0 }, LeftUpperArm = { 44, 0, -10 }, LeftLowerArm = { 40, 0, 0 } }), "Linear" },
		{ 0.25, with(HOLD, { UpperTorso = { -20, 8, 0 }, Head = { -10, -4, 0 }, RightUpperArm = { 38, 0, -10 }, RightLowerArm = { 6, 0, 0 }, RightHand = { -60, 0, 0 }, LeftUpperArm = { -10, 0, -12 }, LeftLowerArm = { 20, 0, 0 } }), markers = { "Hit" } },
		{ 0.34, with(HOLD, { UpperTorso = { -22, 8, 0 }, Head = { -10, -4, 0 }, RightUpperArm = { 30, 0, -10 }, RightLowerArm = { 8, 0, 0 }, RightHand = { -55, 0, 0 }, LeftUpperArm = { -10, 0, -12 }, LeftLowerArm = { 20, 0, 0 } }) },
		{ 0.6, HOLD },
	},
}

local AIM = with(GUN, { UpperTorso = { 0, 12, 0 }, Head = { -4, -10, 0 }, RightUpperArm = { 90, 0, -4 }, RightLowerArm = { 0, 0, 0 }, LeftUpperArm = { 84, 0, 56 }, LeftLowerArm = { 30, 0, 0 } })
C.GunFire = {
	name = "KervanGunFire",
	priority = "Action",
	frames = {
		{ 0, GUN },
		{ 0.09, AIM, "Linear", markers = { "Fire" } },
		{ 0.15, with(AIM, { UpperTorso = { 8, 12, 0 }, Head = { 4, -10, 0 }, RightUpperArm = { 120, 0, -4 }, RightLowerArm = { 22, 0, 0 }, LeftUpperArm = { 98, 0, 52 }, LeftLowerArm = { 40, 0, 0 } }) },
		{ 0.42, AIM },
		{ 0.62, GUN },
	},
}

local RAM = with(GUN, { Head = { -22, 0, 0 }, UpperTorso = { -6, 0, 0 }, RightUpperArm = { 30, 0, -24 }, RightLowerArm = { 96, 0, 0 }, RightHand = { 0, 0, 0 }, LeftUpperArm = { 96, 0, 22 }, LeftLowerArm = { 70, 0, 0 } })
local RAM_DOWN = with(RAM, { LeftUpperArm = { 70, 0, 22 }, LeftLowerArm = { 96, 0, 0 } })
C.GunReload = {
	name = "KervanGunReload",
	priority = "Action",
	frames = {
		{ 0, GUN },
		{ 0.25, RAM },
		{ 0.5, RAM_DOWN },
		{ 0.75, RAM },
		{ 1.0, RAM_DOWN },
		{ 1.25, RAM },
		{ 1.6, GUN },
	},
}

-- raiders: whole body, a crouched fighter's stance with the weapon up
local STANCE = {
	LowerTorso = { 0, -14, 0, 0, -0.22, 0 },
	UpperTorso = { -8, 10, 0 },
	Head = { 6, 4, 0 },
	RightUpperLeg = { 22, 0, 4 },
	RightLowerLeg = { -30, 0, 0 },
	RightFoot = { 8, 0, 0 },
	LeftUpperLeg = { 4, 0, -6 },
	LeftLowerLeg = { -22, 0, 0 },
	LeftFoot = { 18, 0, 0 },
	RightUpperArm = { 58, 0, 8 },
	RightLowerArm = { 56, 0, 0 },
	RightHand = { 0, 0, 0 },
	LeftUpperArm = { 40, 0, -14 },
	LeftLowerArm = { 62, 0, 0 },
}
C.RaiderIdle = {
	name = "KervanRaiderIdle",
	priority = "Idle",
	loop = true,
	frames = {
		{ 0, STANCE },
		{ 1.0, with(STANCE, { UpperTorso = { -5, 12, 0 }, Head = { 4, 2, 0 }, RightUpperArm = { 62, 0, 8 }, LeftUpperArm = { 44, 0, -14 }, LowerTorso = { 0, -14, 0, 0, -0.26, 0 } }) },
		{ 2.0, STANCE },
	},
}

-- a walk: contact, passing, opposite contact, passing; weapon arm stays up, the free arm swings
local function walkCycle(name, period, hip, knee, lean, bob, arm, priority, weaponArm)
	local q = period / 4
	local function legs(side, phase)
		local p = {}
		if phase == "front" then
			p[side .. "UpperLeg"] = { hip, 0, 0 }
			p[side .. "LowerLeg"] = { -6, 0, 0 }
			p[side .. "Foot"] = { 14, 0, 0 }
		elseif phase == "back" then
			p[side .. "UpperLeg"] = { -hip * 0.8, 0, 0 }
			p[side .. "LowerLeg"] = { -knee * 0.35, 0, 0 }
			p[side .. "Foot"] = { -18, 0, 0 }
		elseif phase == "lift" then
			p[side .. "UpperLeg"] = { hip * 0.35, 0, 0 }
			p[side .. "LowerLeg"] = { -knee, 0, 0 }
			p[side .. "Foot"] = { -6, 0, 0 }
		else
			p[side .. "UpperLeg"] = { -hip * 0.1, 0, 0 }
			p[side .. "LowerLeg"] = { -8, 0, 0 }
			p[side .. "Foot"] = { 0, 0, 0 }
		end
		return p
	end
	local function pose(legPose, rest)
		return with(rest, legPose)
	end
	local base = {
		UpperTorso = { -lean, 0, 0 },
		Head = { lean * 0.6, 0, 0 },
		RightUpperArm = weaponArm or { 0, 0, 0 },
		RightLowerArm = if weaponArm then { 54, 0, 0 } else { 20, 0, 0 },
		RightHand = { 0, 0, 0 },
	}
	local contactR = pose(with(legs("Right", "front"), legs("Left", "back")), with(base, { LowerTorso = { -lean * 0.4, 6, 0, 0, -bob, 0 }, LeftUpperArm = { arm, 0, -6 }, LeftLowerArm = { 30, 0, 0 } }))
	local passR = pose(with(legs("Right", "stand"), legs("Left", "lift")), with(base, { LowerTorso = { -lean * 0.4, 0, 0, 0, bob * 0.6, 0 }, LeftUpperArm = { 0, 0, -6 }, LeftLowerArm = { 24, 0, 0 } }))
	local contactL = pose(with(legs("Left", "front"), legs("Right", "back")), with(base, { LowerTorso = { -lean * 0.4, -6, 0, 0, -bob, 0 }, LeftUpperArm = { -arm, 0, -6 }, LeftLowerArm = { 16, 0, 0 } }))
	local passL = pose(with(legs("Left", "stand"), legs("Right", "lift")), with(base, { LowerTorso = { -lean * 0.4, 0, 0, 0, bob * 0.6, 0 }, LeftUpperArm = { 0, 0, -6 }, LeftLowerArm = { 24, 0, 0 } }))
	if not weaponArm then
		contactR.RightUpperArm, contactL.RightUpperArm = { -arm, 0, 6 }, { arm, 0, 6 }
		passR.RightUpperArm, passL.RightUpperArm = { 0, 0, 6 }, { 0, 0, 6 }
	end
	return {
		name = name,
		priority = priority,
		loop = true,
		frames = { { 0, contactR, "Linear" }, { q, passR, "Linear" }, { q * 2, contactL, "Linear" }, { q * 3, passL, "Linear" }, { period, contactR } },
	}
end

-- studs per second each loop covers at speed 1 (the server sets AdjustSpeed = WalkSpeed / this)
C.RaiderWalk = walkCycle("KervanRaiderWalk", 0.9, 32, 50, 6, 0.1, 22, "Movement", { 64, 0, 8 })
C.RaiderWalk.studsPerSecond = 9
C.RaiderRun = walkCycle("KervanRaiderRun", 0.62, 52, 100, 16, 0.22, 48, "Movement", { 72, 0, 10 })
C.RaiderRun.studsPerSecond = 17

C.RaiderSlash = {
	name = "KervanRaiderSlash",
	priority = "Action",
	frames = {
		{ 0, STANCE },
		{ 0.18, with(STANCE, { UpperTorso = { 8, -26, 0 }, Head = { 0, 20, 0 }, RightUpperArm = { 165, 0, 30 }, RightLowerArm = { 60, 0, 0 }, LeftUpperArm = { 60, 0, -20 }, LeftLowerArm = { 40, 0, 0 } }), "Linear" },
		{ 0.3, with(STANCE, { LowerTorso = { -6, 10, 0, 0, -0.3, 0 }, UpperTorso = { -20, 30, 0 }, Head = { -6, -24, 0 }, RightUpperArm = { 50, 0, -40 }, RightLowerArm = { 10, 0, 0 }, RightHand = { -12, 0, 0 }, LeftUpperArm = { -10, 0, -20 }, LeftLowerArm = { 30, 0, 0 } }), markers = { "Hit" } },
		{ 0.42, with(STANCE, { LowerTorso = { -6, 10, 0, 0, -0.3, 0 }, UpperTorso = { -20, 32, 0 }, Head = { -6, -26, 0 }, RightUpperArm = { 40, 0, -44 }, RightLowerArm = { 14, 0, 0 }, RightHand = { -12, 0, 0 }, LeftUpperArm = { -10, 0, -20 }, LeftLowerArm = { 30, 0, 0 } }) },
		{ 0.75, STANCE },
	},
}

C.RaiderFlinch = {
	name = "KervanRaiderFlinch",
	priority = "Action",
	frames = {
		{ 0, { UpperTorso = { 0, 0, 0 }, Head = { 0, 0, 0 }, LeftUpperArm = { 0, 0, 0 } } },
		{ 0.07, { UpperTorso = { 16, -8, 6 }, Head = { 14, 6, 0 }, LeftUpperArm = { 70, 0, -30 } } },
		{ 0.36, { UpperTorso = { 0, 0, 0 }, Head = { 0, 0, 0 }, LeftUpperArm = { 0, 0, 0 } } },
	},
}

C.ORDER = { "BladeSlash1", "BladeSlash2", "BladeThrust", "ClubSmash", "GunFire", "GunReload", "RaiderIdle", "RaiderWalk", "RaiderRun", "RaiderSlash", "RaiderFlinch" }

return C
