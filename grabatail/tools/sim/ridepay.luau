local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, send, state, row, act = Suite.check, Suite.send, Suite.state, Suite.row, Suite.act
local Runs, Money, Social = World.server("Runs"), World.server("Money"), World.server("Social")
local a, la, pa = Suite.arrive(11, "Ada")
local function ride(rich, wait)
	pa.Pets = if rich then { { Id = 1, Name = "Dragon", Variant = 1, Size = 1, Odds = 2 } } else {}
	act(a, "Start", 1)
	World.run(wait or 1)
	local s = 0
	for k = 1, 4 do
		World.run(6)
		s += 260
		state(a, row(s))
		World.run(0.1)
		send(a, "Grab", k, s, "Land", 1)
		World.run(0.1)
	end
	local rate = Money.rate(a)
	send(a, "End", 1300, 100, "Home", {})
	World.run(0.5)
	local coins = la.Result[1].Coins
	act(a, "Home")
	World.run(9)
	return coins, rate
end
local poor = ride(false)
local rich, rate = ride(true)
check("a ride pays part of what the pen makes", rich - poor > rate * 8 and rich - poor < rate * 16, (rich - poor) / rate)
local slow = ride(true, 200)
check("waiting on the road pays nothing extra", math.abs(slow - rich) < rate * 4, (slow - rich) / rate)
local space = Suite.Game:GetService("Workspace")
pa.Runs = 20
local till = space:GetServerTimeNow()
space:SetAttribute("EventCalls", string.format("0,0,%.2f,0,1|2,0,%.2f,%d,0", till + 9000, till + 9000, math.floor(till) + 1))
World.run(4)
local bare = ride(false)
local gold = ride(true)
check("a Golden Stampede doubles the ride pay", math.abs((gold - bare) / (rich - poor) - 2) < 0.15, (gold - bare) / (rich - poor))
check("but never pays more than the pen itself", gold - bare < rate * 27, (gold - bare) / rate)
Suite.finish()
