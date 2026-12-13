-- Plays generated <Name>Clips on a Rig-built model by writing Motor6D.Transform (client side, every frame).
-- Clip key = { frame, { qx,qy,qz,qw per bone (relative to its parent) ..., rootX, rootY, rootZ } } at 30 fps.
local RigAnimator = {}
RigAnimator.__index = RigAnimator

local FPS = 30

local cache = setmetatable({}, { __mode = "k" }) -- decoded clips per Clips module table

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

function RigAnimator.new(model: Model, clips)
	local self = setmetatable({}, RigAnimator)
	self.Motors = {}
	for _, m in model:WaitForChild("Joints"):GetChildren() do
		if m:IsA("Motor6D") then
			self.Motors[m.Name] = m
		end
	end
	self.Clips = decode(clips)
	self.Time, self.Rate = 0, 1
	self.Name = nil
	return self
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

-- start a clip; fade = cross-fade seconds from the current pose. Returns the clip length in seconds.
function RigAnimator:Play(name: string, loop: boolean, fade: number?)
	local clip = self.Clips[name]
	if not clip then
		return 0
	end
	local snap = {}
	for bone, m in self.Motors do
		snap[bone] = m.Transform
	end
	self.From, self.Fade, self.FadeT = snap, fade or 0.25, 0
	self.Name, self.Clip, self.Loop, self.Time = name, clip, loop, 0
	return clip.Length / FPS
end

function RigAnimator:Done()
	return self.Clip ~= nil and not self.Loop and self.Time * FPS >= self.Clip.Length
end

function RigAnimator:Step(dt: number)
	local clip = self.Clip
	if not clip then
		return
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
	for bone, m in self.Motors do
		local pa, pb = a[2][bone], b[2][bone]
		if pa then
			local cf = pa:Lerp(pb, u)
			m.Transform = if f < 1 then self.From[bone]:Lerp(cf, f) else cf
		end
	end
end

return RigAnimator
