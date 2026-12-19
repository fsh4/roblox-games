-- v44 sitting poses, set on the R15 joints (Motor6D or AnimationConstraint Transform) by clients: the travellers on a
-- caravan carpet in the lobby, one pose per spot, and the three best travellers riding the podium camels.
-- Angles are degrees { x, y, z } (CFrame.Angles order), x forward for hips and shoulders; drop is how far the body
-- is lowered, as a share of HipHeight (1 = hips on the floor)
local SitPose = {}

SitPose.JOINTS = { "Root", "Waist", "Neck", "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow", "RightHip", "LeftHip", "RightKnee", "LeftKnee" }

local CROSS = {
	drop = 0.93,
	Waist = { -6, 0, 0 },
	RightHip = { 78, -55, 22 },
	LeftHip = { 78, 55, -22 },
	RightKnee = { -128, 0, 0 },
	LeftKnee = { -128, 0, 0 },
	RightShoulder = { 34, 0, 12 },
	LeftShoulder = { 34, 0, -12 },
	RightElbow = { 26, 0, 0 },
	LeftElbow = { 26, 0, 0 },
}
local LOUNGE = {
	drop = 0.93,
	Waist = { 22, 0, 0 },
	Neck = { -12, 0, 0 },
	RightHip = { 86, 0, 8 },
	LeftHip = { 80, 0, -8 },
	RightKnee = { -12, 0, 0 },
	LeftKnee = { -34, 0, 0 },
	RightShoulder = { -46, 0, 16 },
	LeftShoulder = { -46, 0, -16 },
	RightElbow = { 4, 0, 0 },
	LeftElbow = { 4, 0, 0 },
}
local HUG = {
	drop = 0.93,
	Waist = { -16, 0, 0 },
	Neck = { 8, 0, 0 },
	RightHip = { 112, 0, 6 },
	LeftHip = { 112, 0, -6 },
	RightKnee = { -138, 0, 0 },
	LeftKnee = { -138, 0, 0 },
	RightShoulder = { 72, 0, -18 },
	LeftShoulder = { 72, 0, 18 },
	RightElbow = { 58, 0, 0 },
	LeftElbow = { 58, 0, 0 },
}
local ELBOW = {
	drop = 0.93,
	Waist = { -10, 14, 0 },
	Neck = { 6, -10, 0 },
	RightHip = { 78, -55, 22 },
	LeftHip = { 78, 55, -22 },
	RightKnee = { -128, 0, 0 },
	LeftKnee = { -128, 0, 0 },
	RightShoulder = { 70, 0, -6 },
	LeftShoulder = { 30, 0, -14 },
	RightElbow = { 120, 0, 0 },
	LeftElbow = { 30, 0, 0 },
}
-- front row side by side, back row behind them (LobbyService slots 1-4)
SitPose.CARPET = { CROSS, LOUNGE, HUG, ELBOW }

SitPose.RIDE = {
	drop = 0,
	Waist = { 4, 0, 0 },
	RightHip = { 72, 0, 30 },
	LeftHip = { 72, 0, -30 },
	RightKnee = { -72, 0, 0 },
	LeftKnee = { -72, 0, 0 },
	RightShoulder = { 30, 0, -4 },
	LeftShoulder = { 30, 0, 4 },
	RightElbow = { 52, 0, 0 },
	LeftElbow = { 52, 0, 0 },
}
-- the winner waves from the saddle
SitPose.WAVE = { RightShoulder = { 168, 0, 18 }, RightElbow = { 40, 0, 0 } }

function SitPose.carpet(seat: number)
	return SitPose.CARPET[(seat - 1) % #SitPose.CARPET + 1]
end

return SitPose
