--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Road = require(Shared.Road)
local Util = require(Shared.Util)
local Beast = require(script.Parent.Beast)
local Buddy = require(script.Parent.Buddy)
local Carts = require(script.Parent.Carts)
local Pose = require(script.Parent.Pose)
local Rope = require(script.Parent.Rope)

export type View = {
	S: number,
	U: number,
	Y: number,
	VS: number,
	VU: number,
	Phase: string,
	T: number,
	LeapT: number,
	Mount: { S: number, U: number, Y: number, V: number, VU: number, Mad: boolean, Name: string, Variant: number, Hot: number }?,
	Hitch: { number },
	Cart: { Carts.Load },
	Swing: number?,
	Level: number?,
	Share: number?,
}

local Rider = {}
Rider.__index = Rider

local HOLD = Pose.grip(Pose.hang(0, 0))
local STAND = -Pose.sole(Pose.brace(0))
local GRIP = Pose.grip(Pose.brace(0))
local BLEND = 0.16
local REACH, AHEAD = 3.7, 3.1

function Rider.new(parent: Instance)
	return setmetatable({
		Parent = parent,
		Rope = Rope.new(parent),
		Beast = nil :: Beast.Beast?,
		Buddies = {} :: { Buddy.Buddy },
		Carts = Carts.new(parent),
		Loose = {} :: { { Buddy: Buddy.Buddy, At: Vector3, V: Vector3, T: number } },
		Speed = 0,
		Trail = {} :: { Vector3 },
		Lay = 0,
		Spin = 0,
		Clock = math.random() * 5,
		Root = CFrame.new(),
		Pose = Pose.brace(0),
		Guests = {} :: { { Set: (CFrame, Pose.Pose) -> () } },
		Hold = false,
		Last = "",
		From = nil :: Pose.Pose?,
		Since = 0,
		Hands = Vector3.zero,
		Feet = CFrame.new(),
		Tip = Vector3.zero,
		Catch = Vector3.zero,
		Perch = nil :: Vector3?,
		High = 0,
		Ease = 0,
	}, Rider)
end

export type Rider = typeof(Rider.new(workspace))

function Rider.mount(self: Rider, beast: Beast.Beast?)
	local old = self.Beast
	if old and old ~= beast then
		old:hold(false)
	end
	self.Beast = beast
	if beast then
		beast:hold(true)
		self.Rope:dress(beast.Name, beast.Variant)
	end
end

function Rider.crew(self: Rider, list: { number }, throw: boolean)
	while #self.Buddies < #list do
		table.insert(self.Buddies, Buddy.new(list[#self.Buddies + 1], self.Parent))
	end
	while #self.Buddies > #list do
		local buddy = table.remove(self.Buddies) :: Buddy.Buddy
		if throw then
			table.insert(self.Loose, { Buddy = buddy, At = buddy.Core.Position, V = Vector3.new(math.random(-20, 20), math.random(34, 50), -self.Speed * 0.55), T = 0 })
		else
			buddy:free()
		end
	end
end

local FLAT, SNAP = Vector3.new(1, 0, 1), 1.6

local function trailAt(trail: { Vector3 }, far: number): (Vector3, Vector3)
	local left = far
	for index = 1, #trail - 1 do
		local a, b = trail[index], trail[index + 1]
		local gap = ((a - b) * FLAT).Magnitude
		if gap >= left and gap > 0.01 then
			return a:Lerp(b, left / gap), (a - b).Unit
		end
		left -= gap
	end
	local last = trail[#trail] or Vector3.zero
	return last + Vector3.new(0, 0, left), Vector3.new(0, 0, -1)
end

local STEP, POINTS, LONG = 1.2, 140, 4.4

local function record(trail: { Vector3 }, foot: Vector3)
	local first, second = trail[1], trail[2]
	if first and (first - foot).Magnitude > 60 then
		table.clear(trail)
		first, second = nil :: any, nil :: any
	end
	if first and second and ((second - foot) * FLAT).Magnitude < STEP then
		trail[1] = foot
		return
	end
	table.insert(trail, 1, foot)
	if #trail > POINTS then
		trail[#trail] = nil
	end
end

function Rider.step(self: Rider, road: Road.Road, view: View, dt: number)
	self.Clock += dt
	local t = self.Clock
	local phase = view.Phase
	local mount = view.Mount
	local beast = self.Beast
	if mount and beast then
		local ground = road:frame(mount.S, mount.U, mount.Y)
		beast:face(if phase == "Aim" then "Sleep" elseif phase == "Wake" then (if view.T < 0.05 then "Sleep" else "Wake") elseif mount.Mad then "Mad" else "Run")
		if phase == "Wake" then
			local k = view.T
			beast.Jump = if k > 0.05 and k < 0.38 then math.sin((k - 0.05) / 0.33 * math.pi) * 2.6 else 0
			beast.Pitch = if k > 0.38 and mount.V == 0 then -0.16 else 0
		else
			local stir = if phase == "Aim" then (view.Level or 1) - 1 else 0
			local jolt = math.max(0, math.sin(t * (5 + stir * 4)))
			beast.Jump, beast.Pitch = stir * jolt * 0.16, -stir * jolt * 0.03
		end
		beast:pose(ground, mount.V, mount.VU, mount.Y, dt)
		self.Perch = beast.Core.Position
	end
	self.Since += dt
	if self.Last ~= phase then
		if phase == "Leap" then
			self.Spin = 0
		end
		self.From = if self.Last == "" then nil else self.Pose
		self.Since = 0
		self.Last = phase
	end
	local still = phase == "Aim" or phase == "Wake"
	self.Lay = Util.approach(self.Lay, if still then 0 else 1, 11, dt)
	if math.abs(view.Y - self.High) > SNAP then
		self.Ease += self.High - view.Y
	end
	self.High = view.Y
	self.Ease = Util.approach(self.Ease, 0, 9, dt)
	local base = road:point(view.S, view.U, view.Y + math.max(self.Ease, -view.Y))
	local x = view.Swing or math.sin(t * 4)
	local root: CFrame
	local pose: Pose.Pose
	if phase == "Aim" then
		root = CFrame.lookAlong(base + Vector3.new(0, STAND - 0.12, 2.1), Vector3.new(0, 0, -1)) * CFrame.Angles(0.1, 0, 0)
		pose = Pose.ready(t, x)
	elseif phase == "Wake" and self.Lay < 0.2 then
		local shake = if view.T > 0.15 then math.sin(t * 60) * 0.05 else 0
		root = CFrame.lookAlong(base + Vector3.new(shake, STAND, 2.1), Vector3.new(0, 0, -1)) * CFrame.Angles(0.12 + view.T * 0.1, 0, 0)
		pose = Pose.brace(t)
	elseif (phase == "Drag" or phase == "Wake") and mount and beast then
		local force = math.clamp(view.VS / 70, 0, 1)
		local tail = beast.Tail.Position
		local lift = math.clamp((tail.Y - base.Y) * 0.2, 0, 2.6)
		local flap = if mount.Mad then 1.6 + math.sin(t * 13) * 1.5 else math.abs(math.sin(t * 10.5)) * 0.35 * force
		local hands = base + Vector3.new(0, 0.62 + lift + flap, 0)
		local goal = Vector3.new(tail.X, hands.Y, tail.Z)
		local ahead = goal - hands
		if ahead.Magnitude < 0.5 then
			ahead = Vector3.new(0, 0, -1)
		end
		local facing = CFrame.lookAlong(hands, ahead.Unit)
		local climb = math.asin(math.clamp((lift + flap * (if mount.Mad then -0.5 else 0.4)) / 4.4, -0.5, 0.8))
		local lay = -math.pi / 2 + climb
		root = facing * CFrame.Angles(lay * self.Lay, 0, 0) * CFrame.Angles(0, math.sin(t * 8) * 0.16 * force - view.VU * 0.012, 0) * CFrame.new(-HOLD)
		pose = Pose.hang(t, force)
	elseif phase == "Leap" then
		local k = math.clamp(view.LeapT, 0, 1)
		local ease = k * k * (3 - 2 * k)
		root = CFrame.lookAlong(base + Vector3.new(0, 1.4, 0), Vector3.new(math.clamp(view.VU / 60, -0.5, 0.5), 0, -1)) * CFrame.Angles(-math.pi / 2 - ease * math.pi * 2, 0, 0)
		pose = Pose.leap(k)
	elseif phase == "Tumble" then
		self.Spin += dt * math.clamp(view.VS / 4.2, 5, 16)
		root = CFrame.new(base + Vector3.new(0, 1.5, 0)) * CFrame.Angles(-self.Spin, math.sin(t * 3) * 0.4, 0)
		pose = Pose.flail(t)
	else
		if view.T < 0.75 or view.VS > 14 then
			self.Spin += dt * math.clamp(view.VS / 6, 0, 10)
			root = CFrame.new(base + Vector3.new(0, 0.58, 0)) * CFrame.Angles(0, self.Spin * 0.4, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
			pose = Pose.splat()
		else
			root = CFrame.new(base + Vector3.new(0, 1.46, 0)) * CFrame.Angles(0, math.pi + 0.3, 0) * CFrame.Angles(math.sin(t * 2.4) * 0.05, 0, math.sin(t * 1.9) * 0.09)
			pose = Pose.sit(t)
		end
	end
	local from = self.From
	if from then
		if self.Since < BLEND then
			pose = Pose.mix(from, pose, self.Since / BLEND)
		else
			self.From = nil
		end
	end
	self.Root, self.Pose, self.Hold = root, pose, phase == "Drag" or (phase == "Wake" and self.Lay >= 0.2)
	local hands = root * Pose.grip(pose)
	self.Hands = hands
	if mount and beast and phase == "Aim" then
		self.Catch = base + Vector3.new(0, STAND - 0.5, 2.1 - AHEAD) + GRIP
		self.Tip = self.Catch + Vector3.new(x * REACH, x * x * 1.5, 0)
		self.Rope:hide()
	elseif mount and beast and phase == "Wake" then
		self.Tip = self.Tip:Lerp(hands, if (self.Tip - hands).Magnitude > 9 then 1 else 1 - math.exp(-24 * dt))
		self.Rope:draw(beast.Tail.Position, self.Tip, 0.4, dt)
	elseif mount and beast and phase == "Drag" then
		local far = (beast.Tail.Position - hands).Magnitude
		self.Rope:draw(beast.Tail.Position, hands, math.clamp(1.6 - far * 0.09 + (if mount.Mad then 0.8 else 0), 0.15, 1.6), dt)
	else
		self.Rope:hide()
	end
	local trail = self.Trail
	self.Speed = view.VS
	record(trail, base)
	self.Carts:set(view.Cart, self.Perch or hands)
	local far = LONG + self.Carts:step(road, function(gap)
		return trailAt(trail, LONG + gap)
	end, (root * CFrame.new(0, -2.6, 0)).Position, view.VS, dt)
	for index, guest in self.Guests do
		far += 2.4
		local at, dir = trailAt(trail, far)
		far += 2.6
		local cf = CFrame.lookAlong(Vector3.new(at.X, math.max(at.Y, road:point(-at.Z, 0).Y) + 1 + math.sin(t * 5 - index * 0.8) * 0.14, at.Z), Vector3.new(dir.X, 0, math.min(dir.Z, -0.2)).Unit)
		if phase == "Tumble" then
			guest.Set(cf * CFrame.new(0, 1, 0) * CFrame.Angles(-t * 9 - index, 0, 0), Pose.flail(t + index))
		elseif phase == "Over" then
			guest.Set(cf * CFrame.new(0, 0.46, 0) * CFrame.Angles(0, math.pi + index, 0), Pose.sit(t + index))
		else
			guest.Set(cf * CFrame.Angles(-math.pi / 2 + 0.06, 0, math.sin(t * 5 - index * 0.8) * 0.08), Pose.hang(t + index * 0.37, 0.8))
		end
	end
	for index, buddy in self.Buddies do
		far += Buddy.Gap
		buddy.Far = Util.approach(buddy.Far, far, if buddy.Age < 1 then 4.5 else 7, dt)
		local at, dir = trailAt(trail, buddy.Far)
		local ground = road:point(-at.Z, 0).Y
		local air = math.max(at.Y - ground, 0)
		local join = math.clamp(buddy.Age / 0.55, 0, 1)
		local arc = math.sin(join * math.pi) * 4.2
		local beat = t * 5.2 - index * 0.75
		local lean = math.clamp(dir.X, -0.5, 0.5)
		local cf = CFrame.lookAlong(Vector3.new(at.X + math.sin(beat * 0.6) * 0.22, ground + air + arc + math.abs(math.sin(beat)) * 0.22, at.Z), Vector3.new(dir.X, 0, math.min(dir.Z, -0.2)).Unit)
		if phase == "Over" then
			buddy:step(cf * CFrame.Angles(0, math.pi + math.sin(index * 2.4) * 0.6, 0), "Sit", dt, 0)
		elseif join < 1 then
			buddy:step(cf * CFrame.Angles(0, join * math.pi * 2, 0), "Fly", dt, view.VS)
		else
			buddy:step(cf * CFrame.Angles(0, 0, -lean * 0.7), if air > 1.2 or phase == "Tumble" then "Fly" else "Ski", dt, view.VS)
		end
	end
	for i = #self.Loose, 1, -1 do
		local loose = self.Loose[i]
		loose.T += dt
		loose.V -= Vector3.new(0, 95 * dt, 0)
		loose.At += loose.V * dt
		local ground = road:point(-loose.At.Z, 0).Y
		if loose.At.Y < ground then
			loose.At = Vector3.new(loose.At.X, ground, loose.At.Z)
			loose.V = if loose.V.Y < -14 then Vector3.new(loose.V.X * 0.6, -loose.V.Y * 0.42, loose.V.Z * 0.6) else Vector3.zero
		end
		local down = loose.V.Magnitude < 1
		loose.Buddy:step(CFrame.new(loose.At) * CFrame.Angles(0, i, 0), if down then "Sit" else "Roll", dt, 0)
		if loose.T > 2.6 then
			loose.Buddy:free()
			table.remove(self.Loose, i)
		end
	end
end

function Rider.free(self: Rider, keep: boolean?)
	if self.Beast and not keep then
		self.Beast:free()
	end
	self.Beast = nil
	for _, part in self.Rope.Parts do
		part:Destroy()
	end
	for _, buddy in self.Buddies do
		buddy:free()
	end
	for _, loose in self.Loose do
		loose.Buddy:free()
	end
	self.Carts:free()
	table.clear(self.Buddies)
	table.clear(self.Loose)
end

return Rider
