--!strict
local Config = require(script.Parent.Config)
local Util = require(script.Parent.Util)

export type Drop = { S: number, U: number, Age: number }
export type Thief = { S: number, U: number, V: number, VU: number, Age: number, Lane: number, Turn: number, Spill: number, Mark: number }

local Thief = { Name = "Raccoon", Near = 1500, Far = 3200, First = 900, Ahead = 60, Slow = 9.5, Pay = 50, Heal = 0.15, Life = 15 }

function Thief.next(rng: Random, s: number, first: boolean?): number
	return s + (if first then Thief.First + rng:NextNumber(0, 900) else rng:NextNumber(Thief.Near, Thief.Far))
end

function Thief.new(rng: Random, s: number, u: number): Thief
	local lane = if u > 0 then -14 else 14
	return { S = s, U = lane, V = 60, VU = 0, Age = 0, Lane = -lane, Turn = 0.9, Spill = 0.4, Mark = rng:NextInteger(1, 1000) }
end

function Thief.run(self: Thief, rng: Random, flow: number, gap: number, dt: number): Drop?
	self.Age += dt
	self.V = Util.approach(self.V, math.max(flow - (if gap > 90 then 22 else Thief.Slow), 20), 6, dt)
	self.S += self.V * dt
	self.Turn -= dt
	if self.Turn <= 0 then
		self.Turn = rng:NextNumber(0.8, 1.5)
		local lane = rng:NextNumber(7, 18)
		self.Lane = if self.Lane > 0 then -lane else lane
	end
	local before = self.U
	self.U = Util.toward(self.U, self.Lane, 19 * dt)
	self.U = math.clamp(self.U, -Config.Half + 2, Config.Half - 2)
	self.VU = Util.approach(self.VU, (self.U - before) / math.max(dt, 1e-3), 10, dt)
	self.Spill -= dt
	if self.Spill <= 0 then
		self.Spill = 0.26
		return { S = self.S - 3, U = self.U, Age = 0 }
	end
	return nil
end

return Thief
