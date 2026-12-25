local process = require("@lune/process")
local Play = require("./play")
local Worlds, Sim, Grip, Config, Cart = Play.shared("Worlds"), Play.shared("Sim"), Play.shared("Grip"), Play.shared("Config"), Play.shared("Cart")
local world = tonumber(process.args[1] or 1)
local top = { rate = 0, gap = 9, gap3 = 99, ahead = 0, behind = 0, reach = 0, speed = 0, burst = 0, coins = 0, first = 99, early = 99, off = 0 }
local step, grab = Sim.step, Sim.grab
local log
Sim.grab = function(self, mount, how, miss)
	local t = self.Clock
	if how ~= "Grab" then
		local last = log.grabs[#log.grabs]
		if last then top.gap = math.min(top.gap, t - last) else top.first = math.min(top.first, t) end
		local third = log.grabs[#log.grabs - 2]
		if third then top.gap3 = math.min(top.gap3, t - third) end
		table.insert(log.grabs, t)
		if mount.K < 100000 then
			top.rate = math.max(top.rate, (mount.K - 8) / t)
			top.ahead = math.max(top.ahead, mount.K - log.k)
			top.behind = math.max(top.behind, log.k - mount.K)
			log.k = math.max(log.k, mount.K)
		end
	end
	grab(self, mount, how, miss)
end
Sim.step = function(self, dt, steer)
	step(self, dt, steer)
	table.insert(log.s, self.S)
	local n = #log.s
	local back = math.floor(1 / dt + 0.5)
	if n > back then top.burst = math.max(top.burst, self.S - log.s[n - back]) end
	if n > back * 5 then top.speed = math.max(top.speed, (self.S - log.s[n - back * 5]) / 5) end
end
local line = {}
for _, power in { 0.2, 1, 4, 20, 100 } do
	for _, skill in { 0.4, 0.8, 1 } do
		for seed = 1, 3 do
			log = { grabs = {}, s = {}, k = 0 }
			local start = if world == 1 then 0 else Worlds.List[world].From + 12
			local need = Grip.need(start) * power
			local sim = Play.run(seed + world * 100, skill, { trained = need, tails = {}, glove = if power > 3 then "Phoenix" else "Bare", quick = skill == 1, births = 99, best = 1e6 }, start, world == 1 and power < 0.5)
			local ratio = Grip.need(sim.Top) / sim.Max
			top.reach = math.max(top.reach, ratio)
			local span = math.max(sim.Top - start, 0)
			local cap = (span / 200 * 40 + sim.Leaps * 60 + 40) * 10 * Worlds.List[Worlds.at(sim.Top)].Coin
			top.coins = math.max(top.coins, sim.Coins / cap)
			top.early = math.min(top.early, sim.Clock)
			table.insert(line, string.format("%g/%g:%d,%ds,x%.1f", power, skill, span, sim.Clock, ratio))
		end
	end
end
for name, value in top do line[#line + 1] = string.format("%s=%.2f", name, value) end
print(world, table.concat(line, " ", #line - 11))
print(table.concat(line, " ", 1, #line - 12))
