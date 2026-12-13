-- Samples generated <Name>Clips into a pose: self.Pose[bone] = CFrame (relative to the parent bone, root carries the
-- translation). RigVisual turns the pose into part positions. Pure maths: no instances are touched here.
local RigAnimator = {}
RigAnimator.__index = RigAnimator

local FPS = 30
RigAnimator.FPS = FPS

local cache = setmetatable({}, { __mode = "k" })

local function decode(clips)
	if cache[clips] then
		return cache[clips]
	end
	local order, n = clips.Bones, #clips.Bones
	local out = {}
	for name, clip in clips.Clips do
		local keys = {}
		for i, k in clip.Keys do
			local v, pose = k[2], {}
			for b, bone in order do
				local o = (b - 1) * 4
				pose[bone] = CFrame.new(0, 0, 0, v[o + 1], v[o + 2], v[o + 3], v[o + 4])
			end
			local r = n * 4
			pose[order[1]] = CFrame.new(v[r + 1], v[r + 2], v[r + 3]) * pose[order[1]]
			keys[i] = { k[1], pose }
		end
		out[name] = { Length = clip.Length, Keys = keys }
	end
	cache[clips] = out
	return out
end

function RigAnimator.new(clips)
	local self = setmetatable({}, RigAnimator)
	self.Order = clips.Bones
	self.Clips = decode(clips)
	self.Pose = {}
	for _, bone in self.Order do
		self.Pose[bone] = CFrame.identity
	end
	self.Time, self.Rate = 0, 1
	return self
end

function RigAnimator:Has(name)
	return self.Clips[name] ~= nil
end

local function sample(keys, frame)
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if frame <= b[1] then
			return a, b, math.clamp((frame - a[1]) / (b[1] - a[1]), 0, 1)
		end
	end
	local last = keys[#keys]
	return last, last, 0
end

-- start a clip, cross-fading from the current pose. Returns its length in seconds.
function RigAnimator:Play(name: string, loop: boolean, fade: number?)
	local clip = self.Clips[name]
	if not clip then
		return 0
	end
	self.From = table.clone(self.Pose)
	self.Fade, self.FadeT = fade or 0.25, 0
	self.Name, self.Clip, self.Loop, self.Time = name, clip, loop, 0
	return clip.Length / FPS
end

function RigAnimator:Done()
	return self.Clip ~= nil and not self.Loop and self.Time * FPS >= self.Clip.Length
end

function RigAnimator:Step(dt: number)
	local clip = self.Clip
	if not clip then
		return self.Pose
	end
	self.Time += dt * self.Rate
	local frame = self.Time * FPS
	if frame >= clip.Length then
		if self.Loop then
			frame %= clip.Length
			self.Time = frame / FPS
		else
			frame = clip.Length
		end
	end
	local a, b, u = sample(clip.Keys, frame)
	self.FadeT += dt
	local f = if self.Fade > 0 then math.min(self.FadeT / self.Fade, 1) else 1
	for _, bone in self.Order do
		local cf = a[2][bone]:Lerp(b[2][bone], u)
		self.Pose[bone] = if f < 1 then self.From[bone]:Lerp(cf, f) else cf
	end
	return self.Pose
end

return RigAnimator
