local process = require("@lune/process")
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, act, send = Suite.check, Suite.act, Suite.send
local Config, Stampede, Herd = Suite.shared("Config"), Suite.shared("Stampede"), Suite.shared("Herd")
local a, _, pa = Suite.arrive(11, "Ada")
local b, _, pb = Suite.arrive(12, "Bo")
for _, profile in { pa, pb } do
	profile.Runs, profile.Best = 20, 42000
end
World.run(4)
local space = Suite.Game:GetService("Workspace")
local serial = 0
local function call(kind, span)
	serial += 1
	local now = space:GetServerTimeNow()
	space:SetAttribute("EventCalls", "0,0,9999999999,0,1" .. (if kind then string.format("|%d,0,%.2f,%d,0", kind, now + span, math.floor(now) + serial) else ""))
	World.run(1.5)
end
local gain = Config.Train.Gain[1]
local function rep(player, profile)
	local before = profile.Trained
	send(player, "Rep", true)
	World.run(1.6)
	return (profile.Trained - before) / gain
end
local function most(player, profile, count)
	local low, sum = 99, 0
	for _ = 1, count do
		local got = rep(player, profile)
		low, sum = math.min(low, got), sum + got
	end
	return low, sum / count
end
call(nil)
act(a, "Train", true)
act(b, "Train", true)
World.run(1.5)
check("a normal pull counts once", most(a, pa, 3) == 1)
call(Stampede.Power, 900)
check("the party doubles a pull", most(a, pa, 3) == Config.Party.Times)
check("one trainer has a small goal", space:GetAttribute("PartyGoal") == Config.Party.Reps, space:GetAttribute("PartyGoal"))
rep(b, pb)
check("a second trainer makes the goal bigger", space:GetAttribute("PartyGoal") == Config.Party.Reps * 2)
local before, reps = pa.Trained, space:GetAttribute("PartyReps")
for _ = 1, 60 do
	send(a, "Rep", true)
end
World.run(0.2)
check("sixty messages at once are one pull", space:GetAttribute("PartyReps") - reps <= 1 and pa.Trained - before <= gain * 4, space:GetAttribute("PartyReps") - reps)
for _, bad in { "PartyFull", 5, {}, 0 / 0 } do
	act(a, "Rep", bad)
end
check("strange values break nothing", World.problems() == 0)
local turns = 0
while not space:GetAttribute("PartyFull") and turns < 200 do
	turns += 1
	send(a, "Rep", true)
	send(b, "Rep", true)
	World.run(1.6)
end
check("the bar fills together", space:GetAttribute("PartyFull") == true and space:GetAttribute("PartyReps") == Config.Party.Reps * 2, space:GetAttribute("PartyReps"))
check("a full bar gives three", most(b, pb, 3) == Config.Party.Full)
call(nil)
World.run(1.5)
check("it is over with the event", space:GetAttribute("PartyFull") == false and space:GetAttribute("PartyReps") == 0 and most(a, pa, 3) == 1)
call(Stampede.Power, 900)
check("the next party starts from nothing", most(a, pa, 2) == Config.Party.Times and space:GetAttribute("PartyReps") == 2, space:GetAttribute("PartyReps"))
call(nil)

act(a, "Set", "Low", true)
check("low performance is saved", pa.Set.Low == true)
for _, row in { { "Low", "yes" }, { "Low", 1 }, { "Coins", true }, { "Scenes", true }, { "low", true } } do
	act(a, "Set", row[1], row[2])
end
check("other values are refused", pa.Set.Low == true and pa.Set.Coins == nil and pa.Set.low == nil and type(pa.Set.Scenes) ~= "boolean" and World.problems() == 0)

local Animals = Suite.shared("Animals")
local plain, party = { Boost = 1, Wild = 0 }, { Boost = 1, Wild = 2 ^ (Stampede.Slumber - 1) }
local up, same, asleep = { 0, 0 }, true, 0
for seed = 1, 4000 do
	for index, luck in { plain, party } do
		local name = Herd.pick(seed, 6, 6, luck)
		up[index] += Animals.ByName[name].Base or Animals.ByName[name].Chance or 0
		same = same and name == Herd.pick(seed, 6, 6, luck)
	end
	if Herd.pick(seed, 6, 6, plain) ~= Herd.pick(seed, 6, 6, party) then
		asleep += 1
	end
end
check("sleeping ones are rarer in the party", asleep > 400, asleep)
check("both sides roll the same animal", same)
check("only every third one sleeps", Herd.dozes(6, party) and Herd.dozes(9, party) and not Herd.dozes(7, party) and not Herd.dozes(3, party) and not Herd.dozes(6, plain))
Suite.finish()
