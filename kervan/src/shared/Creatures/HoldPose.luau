-- arm and head poses for what a player holds or uses, layered on top of whatever the Animator plays
-- (joint.Transform = offset * Transform). Angles in degrees, in each joint's own frame (R15: +X swings the arm
-- forward and up, +Z on the right arm swings it out, so inward is -Z; +X on the neck tips the face up).
local HoldPose = {}

HoldPose.JOINTS = { "RightShoulder", "RightElbow", "LeftShoulder", "LeftElbow", "Neck" }
HoldPose.R6 = { RightShoulder = "Right Shoulder", LeftShoulder = "Left Shoulder", Neck = "Neck" }

HoldPose.POSES = {
	-- a weapon in the hand (the gear's own grip): a little out in front
	Hold = { RightShoulder = { 50, 0, -6 }, RightElbow = { 42, 0, 0 } },
	-- a flintlock held low and ready, the barrel pointing ahead at the ground
	HoldGun = { RightShoulder = { 35, 0, -6 }, RightElbow = { 30, 0, 0 } },
	-- v40: the rest are ABSOLUTE poses that replace the walk swing of the arm (see OVERRIDE), solved on the real R15
	-- joints: the upper arm down by the side, the forearm level and pointing ahead, so the fist is a stride in front of
	-- the chest and clear of the body. What is held is placed at the fist every frame (Controllers/HeldController).
	HoldItem = { RightShoulder = { 20, 0, -8 }, RightElbow = { 70, 0, 0 } },
	-- the whip handle low in front, the lash trailing
	HoldWhip = { RightShoulder = { 22, 0, -6 }, RightElbow = { 62, 0, 0 } },
	-- the lantern held out a little lower, hanging from the ring
	HoldLamp = { RightShoulder = { 25, 0, -6 }, RightElbow = { 55, 0, 0 } },
	-- the torch up in front at chest height
	HoldTorch = { RightShoulder = { 35, 0, -6 }, RightElbow = { 70, 0, 0 } },
	-- the darbuka tucked under the left arm on the left hip, its head facing ahead and to the right: the left forearm
	-- lies along the drum with the hand on the rim, the right hand hovers over the head ready to strike
	Drum = { LeftShoulder = { 10, -50, 2 }, LeftElbow = { 75, 0, 0 }, RightShoulder = { 42, 0, -42 }, RightElbow = { 20, 0, 0 }, Neck = { -8, 0, 0 } },
	-- something heavy in both arms against the chest
	Carry = { RightShoulder = { 72, 0, -20 }, LeftShoulder = { 72, 0, 20 }, RightElbow = { 38, 0, 0 }, LeftElbow = { 38, 0, 0 } },
	-- dragging something heavy: arms low and back
	Drag = { RightShoulder = { -22, 0, -8 }, LeftShoulder = { -22, 0, 8 }, RightElbow = { 10, 0, 0 }, LeftElbow = { 10, 0, 0 } },
	-- the waterskin up to the mouth, head back
	Drink = { RightShoulder = { 78, 0, -38 }, RightElbow = { 112, 0, 0 }, Neck = { 20, 0, 0 } },
	-- food to the mouth, chewing (the elbow bobs)
	Eat = { RightShoulder = { 70, 0, -36 }, RightElbow = { 118, 0, 0 }, Neck = { -4, 0, 0 } },
	-- wrapping a bandage round the left forearm
	-- hopping down off the camel: arms out for balance, eyes on the ground
	Hop = { RightShoulder = { 34, 0, -64 }, LeftShoulder = { 34, 0, 64 }, RightElbow = { 24, 0, 0 }, LeftElbow = { 24, 0, 0 }, Neck = { -16, 0, 0 } },
	Bandage = { LeftShoulder = { 55, 0, 14 }, LeftElbow = { 40, 0, 0 }, RightShoulder = { 58, 0, -42 }, RightElbow = { 62, 0, 0 }, Neck = { -18, 0, 0 } },
	-- laying wood down low in front and blowing on it, head bowed
	Burn = { RightShoulder = { 28, 0, -14 }, LeftShoulder = { 28, 0, 14 }, RightElbow = { 34, 0, 0 }, LeftElbow = { 34, 0, 0 }, Neck = { -34, 0, 0 } },
	-- throwing the tent cloth up over the poles
	Pitch = { RightShoulder = { 128, 0, -16 }, LeftShoulder = { 128, 0, 16 }, RightElbow = { 22, 0, 0 }, LeftElbow = { 22, 0, 0 }, Neck = { 18, 0, 0 } },
}

-- poses that set the arm outright instead of adding to the animation
HoldPose.OVERRIDE = { HoldItem = true, HoldWhip = true, HoldLamp = true, HoldTorch = true, Drum = true }
HoldPose.ARMS = { RightShoulder = true, RightElbow = true, LeftShoulder = true, LeftElbow = true }

-- the full joint rotation of an override pose (nil where the pose leaves the joint alone)
function HoldPose.absolute(pose: string, joint: string): CFrame?
	local p = HoldPose.POSES[pose]
	local a = HoldPose.OVERRIDE[pose] and HoldPose.ARMS[joint] and p and p[joint]
	if not a then
		return nil
	end
	return CFrame.Angles(math.rad(a[1]), math.rad(a[2]), math.rad(a[3]))
end

-- what pose a player is in: using beats carrying beats holding (hold: a special hold pose for what is in hand)
function HoldPose.pick(using: string?, carry: string?, held: number?, dragging: boolean?, hold: string?): string?
	if using and using ~= "" and HoldPose.POSES[using] then
		return using
	end
	if carry and carry ~= "" then
		return if dragging then "Drag" else "Carry"
	end
	if held and held > 0 then
		return if hold and HoldPose.POSES[hold] then hold else "Hold"
	end
	return nil
end

-- the offset for one joint at time t (seconds) and weight w (0..1): small motion keeps it alive
function HoldPose.offset(pose: string, joint: string, t: number, w: number): CFrame?
	local p = HoldPose.POSES[pose]
	local a = p and p[joint]
	if not a or (HoldPose.OVERRIDE[pose] and HoldPose.ARMS[joint]) then
		return nil
	end
	local x, y, z = a[1], a[2], a[3]
	if pose == "Eat" and joint == "RightElbow" then
		x += math.sin(t * 9) * 12
	elseif pose == "Drink" and joint == "Neck" then
		x += math.sin(t * 3) * 4
	elseif pose == "Bandage" and joint == "RightShoulder" then
		y += math.sin(t * 7) * 14
	elseif pose == "Burn" and (joint == "RightElbow" or joint == "LeftElbow") then
		x += math.sin(t * 8 + (if joint == "LeftElbow" then 1.6 else 0)) * 10
	elseif pose == "Drum" and joint == "Neck" then
		x += math.sin(t * 7) * 3
	elseif pose == "Pitch" and (joint == "RightShoulder" or joint == "LeftShoulder") then
		x += math.sin(t * 5) * 16
	end
	return CFrame.Angles(math.rad(x * w), math.rad(y * w), math.rad(z * w))
end

-- strikes on top of a hold pose: s = seconds since the hit. A darbuka doum is the right palm dropping onto the
-- middle of the head, a tek the left fingers flicking on the rim; a whip crack winds the arm up and back, then throws
-- it forward and down.
HoldPose.STRIKE_TIME = { doum = 0.22, tek = 0.16, crack = 0.62, dig = 0.6, tap = 0.7 }

local function bump(s: number, peak: number, len: number): number
	if s <= 0 or s >= len then
		return 0
	end
	if s < peak then
		return math.sin(s / peak * math.pi / 2)
	end
	return math.cos((s - peak) / (len - peak) * math.pi / 2)
end

local CRACK = {
	{ 0, 0, 0 },
	{ 0.16, 125, 50 },
	{ 0.3, 45, -24 },
	{ 0.62, 0, 0 },
}

local function crack(s: number): (number, number)
	for i = 1, #CRACK - 1 do
		local a, b = CRACK[i], CRACK[i + 1]
		if s >= a[1] and s <= b[1] then
			local k = (s - a[1]) / (b[1] - a[1])
			k = if i == 2 then k * k * (3 - 2 * k) else 1 - (1 - k) * (1 - k)
			return a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k
		end
	end
	return 0, 0
end

function HoldPose.strike(kind: string, joint: string, s: number): CFrame?
	local len = HoldPose.STRIKE_TIME[kind]
	if not len or s < 0 or s > len then
		return nil
	end
	if kind == "doum" then
		local b = bump(s, 0.07, len)
		if joint == "RightShoulder" then
			return CFrame.Angles(math.rad(-8 * b), math.rad(16 * b), 0)
		elseif joint == "RightElbow" then
			return CFrame.Angles(math.rad(14 * b), 0, 0)
		elseif joint == "Neck" then
			return CFrame.Angles(math.rad(-6 * b), 0, 0)
		end
	elseif kind == "tek" then
		local b = bump(s, 0.05, len)
		if joint == "LeftElbow" then
			return CFrame.Angles(math.rad(-22 * b), 0, 0)
		elseif joint == "LeftShoulder" then
			return CFrame.Angles(math.rad(6 * b), 0, 0)
		end
	elseif kind == "dig" then
		local lift = bump(s, 0.18, 0.3)
		local push = bump(s - 0.18, 0.14, 0.42)
		if joint == "RightShoulder" or joint == "LeftShoulder" then
			return CFrame.Angles(math.rad(62 * lift - 18 * push), 0, 0)
		elseif joint == "RightElbow" or joint == "LeftElbow" then
			return CFrame.Angles(math.rad(30 * lift + 10 * push), 0, 0)
		elseif joint == "Waist" then
			return CFrame.Angles(math.rad(8 * lift - 26 * push), 0, 0)
		elseif joint == "Neck" then
			return CFrame.Angles(math.rad(10 * push), 0, 0)
		end
	elseif kind == "tap" then
		local push = bump(s, 0.2, 0.45)
		local turn = bump(s - 0.3, 0.12, 0.4)
		if joint == "RightShoulder" then
			return CFrame.Angles(math.rad(34 * push), 0, 0)
		elseif joint == "RightElbow" then
			return CFrame.Angles(math.rad(-16 * push), math.rad(40 * turn), 0)
		elseif joint == "Neck" then
			return CFrame.Angles(math.rad(-8 * push), 0, 0)
		end
	elseif kind == "crack" then
		local sh, el = crack(s)
		if joint == "RightShoulder" then
			return CFrame.Angles(math.rad(sh), 0, math.rad(-sh * 0.12))
		elseif joint == "RightElbow" then
			return CFrame.Angles(math.rad(el), 0, 0)
		elseif joint == "Neck" then
			return CFrame.Angles(math.rad(sh * 0.05), 0, 0)
		end
	end
	return nil
end

return HoldPose
