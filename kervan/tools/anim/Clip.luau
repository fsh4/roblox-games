-- Shared helpers for hand-keyed R15 clips: a clip is { name, loop, priority, frames = { { t, { Part = {x, y, z, px?, py?, pz?} }, style? } } }
-- with angles in degrees in each joint's own frame (+X swings a limb forward and up, +Z on the right arm swings it
-- out, -Z on the left arm swings it out, +Y on the torso turns it left) and an optional offset in studs.
-- build() turns one into a KeyframeSequence; sample() evaluates it at a time the way the Animator would (for previews).
local Clip = {}

Clip.CHAIN = {
	LowerTorso = "HumanoidRootPart",
	UpperTorso = "LowerTorso",
	Head = "UpperTorso",
	RightUpperArm = "UpperTorso",
	RightLowerArm = "RightUpperArm",
	RightHand = "RightLowerArm",
	LeftUpperArm = "UpperTorso",
	LeftLowerArm = "LeftUpperArm",
	LeftHand = "LeftLowerArm",
	RightUpperLeg = "LowerTorso",
	RightLowerLeg = "RightUpperLeg",
	RightFoot = "RightLowerLeg",
	LeftUpperLeg = "LowerTorso",
	LeftLowerLeg = "LeftUpperLeg",
	LeftFoot = "LeftLowerLeg",
}

function Clip.with(base, over)
	local t = {}
	for k, v in base do
		t[k] = v
	end
	for k, v in over or {} do
		t[k] = v
	end
	return t
end

-- the left side of a pose mirrored onto the right and back (Y and Z flip sign)
function Clip.mirror(pose)
	local t = {}
	for k, v in pose do
		local m = string.gsub(k, "^Right", "@")
		m = string.gsub(m, "^Left", "Right")
		m = string.gsub(m, "^@", "Left")
		t[m] = { v[1], -(v[2] or 0), -(v[3] or 0), -(v[4] or 0), v[5], v[6] }
	end
	return t
end

-- every joint any frame keys, so each keyframe holds all of them (no joint drops out mid-clip)
local function joints(clip)
	local set = {}
	for _, f in clip.frames do
		for k in f[2] do
			set[k] = true
		end
	end
	return set
end

local function value(clip, name, i)
	local v = clip.frames[i][2][name]
	if v then
		return v
	end
	for j = i - 1, 1, -1 do
		v = clip.frames[j][2][name]
		if v then
			return v
		end
	end
	return clip.rest and clip.rest[name] or { 0, 0, 0 }
end

function Clip.cframe(CFrame, v)
	local r = math.rad
	return CFrame.new(v[4] or 0, v[5] or 0, v[6] or 0) * CFrame.Angles(r(v[1] or 0), r(v[2] or 0), r(v[3] or 0))
end

function Clip.build(roblox, clip)
	local Instance, CFrame, Enum = roblox.Instance, roblox.CFrame, roblox.Enum
	local ks = Instance.new("KeyframeSequence")
	ks.Name = clip.name
	ks.Loop = clip.loop == true
	ks.Priority = Enum.AnimationPriority[clip.priority or "Action"]
	local used = joints(clip)
	for i, f in clip.frames do
		local kf = Instance.new("Keyframe")
		kf.Time = f[1]
		local made = {}
		local function pose(name)
			if made[name] then
				return made[name]
			end
			local p = Instance.new("Pose")
			p.Name = name
			if used[name] then
				p.Weight = 1
				p.CFrame = Clip.cframe(CFrame, value(clip, name, i))
			else
				p.Weight = 0
			end
			local style = f[3] or "Cubic"
			p.EasingStyle = Enum.PoseEasingStyle[style]
			p.EasingDirection = Enum.PoseEasingDirection.Out
			local parent = Clip.CHAIN[name]
			p.Parent = if parent then pose(parent) else kf
			made[name] = p
			return p
		end
		for name in used do
			pose(name)
		end
		for _, m in f.markers or {} do
			local mk = Instance.new("KeyframeMarker")
			mk.Name = m
			mk.Parent = kf
		end
		kf.Parent = ks
	end
	return ks
end

local function ease(style, a)
	if style == "Linear" then
		return a
	elseif style == "Constant" then
		return 0
	end
	-- Cubic Out, as the Animator does for PoseEasingStyle.Cubic with the Out direction
	local b = 1 - a
	return 1 - b * b * b
end

-- every keyed joint's angles at time t: { Part = {x, y, z, px, py, pz} }
function Clip.sample(clip, t)
	local frames = clip.frames
	local last = frames[#frames][1]
	if clip.loop and last > 0 then
		t = t % last
	end
	t = math.clamp(t, 0, last)
	local i = 1
	while i < #frames and frames[i + 1][1] <= t do
		i += 1
	end
	local j = math.min(i + 1, #frames)
	local span = frames[j][1] - frames[i][1]
	local a = if span > 0 then ease(frames[i][3] or "Cubic", (t - frames[i][1]) / span) else 0
	local out = {}
	for name in joints(clip) do
		local p, q = value(clip, name, i), value(clip, name, j)
		local v = {}
		for k = 1, 6 do
			local x, y = p[k] or 0, q[k] or 0
			v[k] = x + (y - x) * a
		end
		out[name] = v
	end
	return out
end

return Clip
