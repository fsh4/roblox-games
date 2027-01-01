local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, send, state, row, act = Suite.check, Suite.send, Suite.state, Suite.row, Suite.act
local Runs = World.server("Runs")
local Worlds, Rift = Suite.shared("Worlds"), Suite.shared("Rift")
local moon, myth = Worlds.Index.Moon, Worlds.Index.Myth

local function ready(id, name, best, rebirths)
	local player, log, profile = Suite.arrive(id, name)
	profile.Best, profile.Rebirths, profile.Trained, profile.Runs = best, rebirths, 9e10, 20
	return player, log, profile
end

local a, la, pa = ready(21, "Ada", Worlds.List[moon].From - 900, 0)
act(a, "Start", moon)
check("moon refused without rebirth", Runs.Live[a] == nil)
act(a, "Start", myth)
check("myth refused", Runs.Live[a] == nil)
act(a, "Start", Rift.Index)
check("rift refused", Runs.Live[a] == nil)
act(a, "Start", moon - 1)
local run = Runs.Live[a]
check("zone before the gate opens", run ~= nil and run.Gate == Worlds.List[moon].From, run and run.Gate)
for _ = 1, 130 do
	state(a, row(1e9))
	World.run(1)
end
check("road ends at the gate", run.S < run.Gate and run.S > run.Gate - 40, run.S)
send(a, "Grab", 700001, run.S, "Land", 1, true)
World.run(0.6)
check("forged call refused", run.Held.Name ~= Rift.Pet and not run.Seen[700001], run.Held.Name)
send(a, "Over")
World.run(0.3)
send(a, "End", 1e9, 1e9, "Home")
World.run(0.6)
check("best stays under the gate", pa.Best < Worlds.List[moon].From, pa.Best)
check("nothing from the rift", next(pa.Tails) == nil or not pa.Tails[Rift.Pet])

local c = ready(23, "Cy", Rift.From + 5, 0)
act(c, "Start", Rift.Index)
check("rift always asks for its rebirth", Runs.Live[c] == nil)
act(c, "Start", moon)
check("reached moon stays open", Runs.Live[c] ~= nil and Runs.Live[c].Gate == Rift.From, Runs.Live[c] and Runs.Live[c].Gate)

local b, lb, pb = ready(22, "Bo", Rift.From + 5, 6)
act(b, "Start", Rift.Index)
local far = Runs.Live[b]
check("rift opens at rebirth 6", far ~= nil and far.Gate == Worlds.List[Rift.Index + 1].From)
local before = pb.Calls
for k = 1, 30 do
	state(b, row(far.S + 60))
	World.run(0.05)
	send(b, "Grab", k, far.S + 30, "Land", 1, true)
	World.run(0.05)
end
World.run(1)
check("a flood of leaps calls nothing", pb.Calls - before <= 1 and far.Grabs <= 12, far.Grabs .. " grabs " .. pb.Calls - before)
check("calls are only known numbers", far.Echo - 700000 == pb.Calls - before)

local seen, stag = {}, 0
local rng = require("./engine").Random.new(5)
local calls = 0
for _ = 1, 20000 do
	calls += 1
	local name, variant = Rift.call(rng, rng:NextNumber() * 1e6, Rift.From + 5000, calls, 1)
	seen[name] = (seen[name] or 0) + 1
	if name == Rift.Pet then
		calls = 0
		stag += 1
	end
end
check("stag about one in forty", stag / 20000 > 0.02 and stag / 20000 < 0.045, stag / 20000)
local shallow = 0
for _ = 1, 4000 do
	shallow += if Rift.call(rng, 5, Rift.From + 100, 3, 1) == Rift.Pet then 1 else 0
end
check("no stag near the entrance", shallow == 0, shallow)
Suite.finish()
