--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Race = require(Shared.Race)
local Util = require(Shared.Util)
local Avatar = require(script.Parent.Avatar)
local Beast = require(script.Parent.Beast)
local Buddy = require(script.Parent.Buddy)
local Fit = require(script.Parent.Fit)
local Fx = require(script.Parent.Fx)
local Kart = require(script.Parent.Kart)
local Mover = require(script.Parent.Mover)
local Pose = require(script.Parent.Pose)
local RaceTrack = require(script.Parent.RaceTrack)
local Rope = require(script.Parent.Rope)

local RaceRun = {}
RaceRun.__index = RaceRun
local LONG, HIGH, WIDE = 12, 7.6, 7.4
local LEAD = 8.6
local SAFE = 45
local FAR = 260
local BLUE, FIRE = "5fd0ff", "ff9a2a"
local TONES: { [string]: string } = { Boost = "9beeff", Mini = BLUE, Turbo = FIRE, Star = "ffe27a", Trick = "ffe27a" }

function RaceRun.new(row: Race.Row, course: Race.Course, seed: number, folder: Instance)
	local beast = Beast.new(row.Name, row.Variant, folder)
	beast:resize(Fit.scale(row.Name, LONG, HIGH, WIDE))
	beast:face("Run")
	local rope = Rope.new(folder)
	rope:dress(row.Name, row.Variant)
	local player = if row.Id > 0 then Players:GetPlayerByUserId(row.Id) else nil
	local character = if player then player.Character else nil
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local buddy: Buddy.Buddy?
	if not character then
		buddy = Buddy.new(row.Seat * 5 + seed % 7, folder);
		(buddy :: Buddy.Buddy).Seated = true
	end
	return setmetatable({
		Row = row, Course = course, Turns = (if row.Id == 0 then Race.bot(seed, row.Seat, course, row.Trait, Race.skill(seed, row.Seat)) else {}) :: { Race.Turn },
		Racer = Race.start(row.Seat, row.Trait), Safe = Race.start(row.Seat, row.Trait), Beast = beast, Rope = rope, Kart = Kart.new(folder), Buddy = buddy :: Buddy.Buddy?, Character = character :: Model?,
		Home = if root then root.CFrame else CFrame.new(0, 3.2, 73), S = Race.From, U = (row.Seat - 3.5) * 5.8, Y = Race.height(Race.From), W = 0, Pitch = 0, Skid = 0, Lift = Race.height(Race.From), Tip = 0, Flip = 0,
		Seen = 0, Clock = row.Seat * 0.7, Puff = 0, At = CFrame.new(), Said = nil :: string?, Parked = false, Park = Vector2.zero, Settle = 0,
	}, RaceRun)
end

export type Run = typeof(RaceRun.new({ Id = 0, Name = "Pig", Variant = 1, Seat = 1, Trait = 1 }, Race.course(1), 1, workspace))

function RaceRun.free(self: Run)
	self.Beast:free()
	self.Beast.Folder.Parent = nil
	if self.Buddy then
		self.Buddy:free()
	end
	local character = self.Character
	if character and character.Parent then
		Avatar.rest(character, self.Home)
		Avatar.free(character)
	end
end

function RaceRun.gone(self: Run, folder: Instance)
	local character = self.Character
	if character and character.Parent then
		Avatar.rest(character, self.Home)
		Avatar.free(character)
	end
	self.Character = nil
	if not self.Buddy then
		local buddy = Buddy.new(self.Row.Seat * 5, folder)
		buddy.Seated = true
		self.Buddy = buddy
	end
end

function RaceRun.redo(self: Run, step: number)
	if step <= self.Safe.Step then
		self.Safe = Race.start(self.Row.Seat, self.Row.Trait)
	end
	self.Racer = table.clone(self.Safe)
end

function RaceRun.turn(self: Run, index: number, code: number, step: number)
	local old = self.Turns[index]
	if old and old.Code == code and old.Step == step then
		return
	end
	self.Turns[index] = { Code = code, Step = step }
	if old or step <= self.Racer.Step then
		self:redo(if old then math.min(old.Step, step) else step)
	end
end

function RaceRun.fix(self: Run, turns: { Race.Turn })
	self.Turns = turns
	self:redo(0)
end

local function climb(self: Run, s: number, u: number, long: number, high: number, kinds: { [string]: boolean }): number
	local lift = 0
	for index = math.max(1, self.Racer.Next - 5), math.min(#self.Course.Items, self.Racer.Next + 12) do
		local item = self.Course.Items[index]
		if kinds[item.Kind] and math.abs(u - item.U) < item.Half + 1 then
			if item.Kind == "Ramp" then
				local k = 1 - (item.At - s) / Race.Ramp.Long
				if k > 0 and k <= 1 then
					lift = math.max(lift, Race.Ramp.High * k)
				end
			else
				local k = math.abs(item.At - s) / long
				if k < 1 then
					lift = math.max(lift, high * (1 - k * k))
				end
			end
		end
	end
	return lift
end

local RAMP, LOW = { Ramp = true }, { Ramp = true, Block = true, Slime = false }

local function motion(self: Run, clock: number, dt: number)
	local racer = self.Racer
	local step = math.max(0, clock / Race.Step)
	local whole = math.floor(step)
	Race.run(self.Safe, self.Course, self.Turns, whole - SAFE)
	Race.run(racer, self.Course, self.Turns, whole)
	local part = if whole > 0 and racer.V > 0 then (step - whole) * Race.Step else 0
	if racer.Done then
		self.Settle = math.min(1, self.Settle + dt * 0.6)
	end
	local settle = self.Settle * self.Settle * (3 - 2 * self.Settle)
	local s = racer.S + racer.V * part + self.Park.Y * settle
	self.S = if math.abs(s - self.S) > 30 then s else self.S + racer.V * dt + (s - self.S - racer.V * dt) * math.min(1, dt * 14)
	self.U = Util.approach(self.U, (racer.U + racer.W * racer.V * part) * (1 - settle) + self.Park.X * settle, 38, dt)
	self.W = Util.approach(self.W, racer.W, 26, dt)
	self.Skid = Util.approach(self.Skid, if racer.Drift ~= 0 then racer.Drift * (0.3 + math.min(racer.Charge, 1.5) * 0.1) else 0, 9, dt)
	local floor = Race.height(self.S)
	local gap = Race.gap(self.S)
	local y = racer.Y + racer.VY * part
	if racer.Air == 0 and not gap then
		y = floor + climb(self, self.S, self.U, 1, 0, RAMP)
	end
	self.Y = Util.approach(self.Y, y, 26, dt)
	if not gap then
		self.Y = math.max(self.Y, floor)
	end
	local pitch = if racer.Air ~= 0 then math.clamp(racer.VY / math.max(racer.V, 30), -0.5, 0.5) * 0.7 else math.atan((Race.height(self.S + 4) - Race.height(self.S - 4)) / 8)
	if racer.Air == 0 and y > floor + 0.2 then
		pitch += 0.24
	end
	self.Pitch = Util.approach(self.Pitch, pitch, 11, dt)
end

local function lead(self: Run, dt: number, clock: number)
	local racer, beast = self.Racer, self.Beast
	local s = self.S + LEAD + beast.Long / 2
	local u = math.clamp(self.U + math.sin(self.W) * (LEAD + beast.Long / 2), -Race.Wall + 1, Race.Wall - 1)
	local gap = Race.gap(s)
	local floor = Race.height(s)
	local over = if racer.Air == 1 then math.max(0, self.Y - Race.height(self.S)) else 0
	local y = floor + math.max(over, climb(self, s, u, 9, 3.4, LOW))
	if gap then
		local slope = if racer.Air ~= 0 then math.clamp(racer.VY / math.max(racer.V, 30), -0.4, 0.4) else math.tan(self.Pitch)
		y = self.Y + slope * (s - self.S)
	elseif racer.Air == 2 then
		y = math.max(floor, self.Y + math.clamp(racer.VY / math.max(racer.V, 30), -0.4, 0.4) * (s - self.S))
	end
	self.Lift = if math.abs(y - self.Lift) > 40 then y else Util.approach(self.Lift, y, 18, dt)
	if not gap then
		self.Lift = math.max(self.Lift, floor)
	end
	local tip = if self.Lift > floor + 1.5 or gap then self.Pitch else math.atan((Race.height(s + 3) - Race.height(s - 3)) / 6)
	self.Tip = Util.approach(self.Tip, tip, 10, dt)
	local _, _, _, a = Race.place(s, u)
	local at = CFrame.new(RaceTrack.at(s, u, self.Lift)) * CFrame.Angles(0, -(a + self.W * 0.9), 0) * CFrame.Angles(self.Tip, 0, 0)
	beast:pose(at, if clock < 0 or self.Parked then 0 else racer.V * 0.72, self.W * 26, 0, dt)
	Mover.put(beast.Shade.Part, if gap then CFrame.new(0, -4000, 0) else (RaceTrack.frame(s, u) + RaceTrack.Base) * CFrame.new(0, 0.1, 0))
end

local function seat(self: Run, clock: number, dt: number)
	local at, t = self.Kart.At, self.Clock
	local way = math.clamp(self.Racer.Way / 2 + self.Skid * 1.2, -1, 1)
	local character = self.Character
	if character and character.Parent then
		if self.Parked then
			local pose = Pose.cheer(t)
			Avatar.set(character, at * CFrame.new(0, 0.95 - Pose.sole(pose), 0.6), pose)
		else
			local pose = Pose.drive(t, way)
			Avatar.set(character, at * Kart.Grip * CFrame.new(-Pose.grip(pose)), pose, true)
		end
	elseif self.Buddy then
		self.Buddy:step(at * Kart.Seat, if self.Parked then "Cheer" else "Drive", dt, way)
	end
end

local function smoke(self: Run, dt: number)
	local racer = self.Racer
	self.Puff -= dt
	if self.Puff > 0 or racer.V < 20 or self.Parked then
		return
	end
	self.Puff = 0.07
	local at = self.Kart.At
	if racer.Drift ~= 0 and racer.Air == 0 then
		local hot = racer.Charge >= Race.Charges[2]
		local tone = if hot then FIRE elseif racer.Charge >= Race.Charges[1] then BLUE else "fff0d2"
		for _, spot in Kart.Back do
			Fx.burst(if racer.Charge >= Race.Charges[1] then "Spark" else "Dust", (at * spot).Position, if hot then 4 else 2, tone, (at.LookVector * -1 + Vector3.new(0, 0.7, 0)).Unit)
		end
	elseif racer.Fast > 0 then
		Fx.burst("Spark", (at * Kart.Pipe).Position, 4, FIRE, (at.LookVector * -1 + Vector3.new(0, 0.15, 0)).Unit)
	end
end

function RaceRun.step(self: Run, clock: number, dt: number, eye: Vector3)
	self.Clock += dt
	local racer = self.Racer
	motion(self, clock, dt)
	racer = self.Racer
	self.Parked = racer.Done ~= nil and racer.V < 6
	if racer.Trick and racer.Air ~= 0 then
		self.Flip = math.min(1, self.Flip + dt * 2.1)
	else
		self.Flip = 0
	end
	local ease = self.Flip * self.Flip * (3 - 2 * self.Flip)
	local _, _, _, a = Race.place(self.S, self.U)
	local lean = -self.W * 0.12 - self.Skid * 0.18
	local at = CFrame.new(RaceTrack.at(self.S, self.U, self.Y)) * CFrame.Angles(0, -(a + self.W * 0.9 + self.Skid) - ease * math.pi * 2, 0) * CFrame.Angles(self.Pitch, 0, lean)
	self.At = at
	local floor = if Race.gap(self.S) then CFrame.new(0, -4000, 0) else (RaceTrack.frame(self.S, self.U) + RaceTrack.Base) * CFrame.Angles(0, -(self.W * 0.9 + self.Skid), 0)
	self.Kart:put(at, floor, if clock < 0 then 0 else racer.V, racer.Way / 2 - self.Skid * 1.4, dt)
	lead(self, dt, clock)
	seat(self, clock, dt)
	self.Rope:draw(self.Beast.Tail.Position, (at * Kart.Nose).Position, if self.Parked then 1.2 else 0.35, dt)
	local near = (at.Position - eye).Magnitude < FAR
	if clock > 0 and near then
		smoke(self, dt)
	end
	self.Said = nil
	if racer.LastAt > self.Seen and racer.Step - racer.LastAt < 8 then
		self.Seen = racer.LastAt
		self.Said = racer.Last
		if near then
			local spot = at.Position + Vector3.new(0, 1.4, 0)
			local tone = TONES[racer.Last]
			if tone then
				Fx.burst("Star", spot, 8, tone)
			elseif racer.Last == "Block" or racer.Last == "Wall" or racer.Last == "Land" or racer.Last == "Star" then
				Fx.burst("Dust", spot - Vector3.new(0, 1, 0), 8, "e9cf9a")
			elseif racer.Last == "Slime" then
				Fx.burst("Bubbles", spot, 6, "7dff5a")
			end
		end
	end
end

return RaceRun
