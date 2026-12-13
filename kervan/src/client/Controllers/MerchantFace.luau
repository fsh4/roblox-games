-- Procedural face for the merchant's dynamic head (FaceControls, FACS 0..1): an expression target eased in,
-- blinks every few seconds, and a talking jaw while his line types out. Does nothing on a classic head.
local MerchantFace = {}
MerchantFace.__index = MerchantFace

local SIDED = { "LipCornerPuller", "CheekRaiser", "EyeClosed", "InnerBrowRaiser", "OuterBrowRaiser", "BrowLowerer", "LipStretcher", "LowerLipDepressor", "UpperLipRaiser", "NoseWrinkler" }
local SINGLE = { "JawDrop", "Pucker", "LipsTogether" }

MerchantFace.EXPR = {
	smile = { LipCornerPuller = 0.55, CheekRaiser = 0.35, OuterBrowRaiser = 0.1 },
	happy = { LipCornerPuller = 0.9, CheekRaiser = 0.6, EyeClosed = 0.2, InnerBrowRaiser = 0.25, JawDrop = 0.15 },
	surprise = { InnerBrowRaiser = 0.9, OuterBrowRaiser = 0.85, JawDrop = 0.45, LipCornerPuller = 0.1 },
	sad = { InnerBrowRaiser = 0.7, BrowLowerer = 0.3, LowerLipDepressor = 0.45, LipStretcher = 0.25 },
	wink = { LipCornerPuller = 0.7, CheekRaiser = 0.5 },
	sly = { LipCornerPuller = 0.45, BrowLowerer = 0.35, OuterBrowRaiser = 0.4 },
}

function MerchantFace.new(head: Instance?)
	local fc = head and head:FindFirstChildWhichIsA("FaceControls", true)
	local self = setmetatable({ fc = fc, cur = {}, target = MerchantFace.EXPR.smile, blinkT = 2, blink = 0, talk = 0, talkT = 0, wink = 0 }, MerchantFace)
	return self
end

function MerchantFace:Set(name: string)
	self.target = MerchantFace.EXPR[name] or MerchantFace.EXPR.smile
	if name == "wink" then
		self.wink = 0.6
	end
end

function MerchantFace:Talk(on: boolean)
	self.talking = on
end

local function write(fc, prop, v)
	pcall(function()
		(fc :: any)[prop] = v
	end)
end

function MerchantFace:Step(dt: number)
	local fc = self.fc
	if not fc then
		return
	end
	-- blink: close in ~0.08 s, open in ~0.12 s, every 2-6 s
	self.blinkT -= dt
	if self.blinkT <= 0 then
		self.blinkT = 2 + math.random() * 4
		self.blink = 0.2
	end
	local closed = 0
	if self.blink > 0 then
		self.blink -= dt
		local t = 0.2 - self.blink
		closed = if t < 0.08 then t / 0.08 else math.max(0, 1 - (t - 0.08) / 0.12)
	end
	-- jaw while talking: two sines so it does not look like a metronome
	if self.talking then
		self.talkT += dt
		local t = self.talkT
		self.talk = math.clamp(0.25 + 0.22 * math.sin(t * 17) + 0.12 * math.sin(t * 7.3), 0, 0.6)
	else
		self.talk = math.max(0, self.talk - dt * 3)
	end
	if self.wink > 0 then
		self.wink -= dt
	end
	local k = math.min(1, dt * 10)
	local tgt = self.target
	for _, n in SIDED do
		local want = tgt[n] or 0
		local c = self.cur[n] or 0
		c += (want - c) * k
		self.cur[n] = c
		local l, r = c, c
		if n == "EyeClosed" then
			l = math.max(c, closed, if self.wink > 0 then 1 else 0)
			r = math.max(c, closed)
		end
		write(fc, "Left" .. n, l)
		write(fc, "Right" .. n, r)
	end
	for _, n in SINGLE do
		local want = tgt[n] or 0
		local c = self.cur[n] or 0
		c += (want - c) * k
		self.cur[n] = c
		write(fc, n, if n == "JawDrop" then math.min(1, c + self.talk) else c)
	end
end

return MerchantFace
