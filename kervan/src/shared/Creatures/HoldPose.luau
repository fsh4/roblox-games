-- arm and head poses for what a player holds or uses, layered on top of whatever the Animator plays
-- (joint.Transform = offset * Transform). Angles in degrees, in each joint's own frame (R15: +X swings the arm
-- forward and up, +Z on the right arm swings it out, so inward is -Z; +X on the neck tips the face up).
local HoldPose = {}

HoldPose.JOINTS = { "RightShoulder", "RightElbow", "LeftShoulder", "LeftElbow", "Neck" }
HoldPose.R6 = { RightShoulder = "Right Shoulder", LeftShoulder = "Left Shoulder", Neck = "Neck" }

HoldPose.POSES = {
	-- a small thing in the right hand, held a little out in front
	Hold = { RightShoulder = { 50, 0, -6 }, RightElbow = { 42, 0, 0 } },
	-- a flintlock held low and ready, the barrel pointing ahead at the ground
	HoldGun = { RightShoulder = { 35, 0, -6 }, RightElbow = { 30, 0, 0 } },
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

-- what pose a player is in: using beats carrying beats holding
function HoldPose.pick(using: string?, carry: string?, held: number?, dragging: boolean?, gun: boolean?): string?
	if using and using ~= "" and HoldPose.POSES[using] then
		return using
	end
	if carry and carry ~= "" then
		return if dragging then "Drag" else "Carry"
	end
	if held and held > 0 then
		return if gun then "HoldGun" else "Hold"
	end
	return nil
end

-- the offset for one joint at time t (seconds) and weight w (0..1): small motion keeps it alive
function HoldPose.offset(pose: string, joint: string, t: number, w: number): CFrame?
	local p = HoldPose.POSES[pose]
	local a = p and p[joint]
	if not a then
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
	elseif pose == "Pitch" and (joint == "RightShoulder" or joint == "LeftShoulder") then
		x += math.sin(t * 5) * 16
	end
	return CFrame.Angles(math.rad(x * w), math.rad(y * w), math.rad(z * w))
end

return HoldPose
