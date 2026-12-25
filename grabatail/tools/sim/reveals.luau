local process = require("@lune/process")
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.4)
local p = World.join(1, "Farx")
World.run(0.8)
local ctx = World.client(p)
World.run(1.2)
local Crate, Run = World.module(ctx, "Crate"), World.module(ctx, "Run")
local Catch = World.module(ctx, "CrateScript")
local function pet(id, name, variant, size, odds)
	return { Pet = { Id = 900 + id, Name = name, Variant = variant, Size = size, Odds = odds }, How = "Pen" }
end
local shows = {
	a = { list = { pet(1, "Chicken", 1, 1, 5) }, at = { 0.75, 1.2, 2.6 } },
	b = { list = { pet(2, "Sheep", 2, 2, 700) }, at = { 1.05, 1.8, 2.3, 3.8 } },
	c = { list = { pet(3, "Lion", 3, 3, 84000) }, at = { 1.5, 2.3, 3.1, 3.9, 4.8, 6.6 } },
	d = { list = { pet(4, "TRex", 7, 5, 940000000) }, at = { 2.5, 3.3, 4.1, 5, 5.9, 6.8, 7.4, 9.5 } },
	e = { list = { pet(5, "Duck", 1, 1, 8), pet(6, "Cow", 1, 2, 60), pet(7, "Goat", 2, 1, 260), pet(8, "Lion", 2, 2, 2700) }, at = { 0.3, 0.72, 0.95, 1.4, 2.3, 4.4 } },
	h = { list = { pet(8, "Lion", 2, 2, 2700) }, more = { pet(5, "Duck", 1, 1, 8), pet(6, "Cow", 1, 2, 60), pet(7, "Goat", 2, 1, 260), pet(21, "Duck", 1, 1, 8), pet(22, "Pig", 1, 1, 8), pet(23, "Sheep", 1, 1, 8), pet(24, "Horse", 1, 1, 40), pet(25, "Cow", 3, 1, 900) }, at = { 0.5, 1.3, 2.6, 4.4 } },
	g = { list = { pet(11, "Pigeon", 1, 1, 8), pet(12, "GoldenPoodle", 1, 1, 90) }, at = { 1.3, 2.6 } },
	f = { list = { pet(9, "Unicorn", 4, 4, 9000000) }, gold = true, at = { 0.7, 2.2, 8.5 } },
}
if process.args[2] and #process.args[2] == 1 then
	shows = { [process.args[2]] = shows[process.args[2]] }
elseif process.args[2] == "skins" then
	shows = {}
	for v = tonumber(process.args[3] or "2"), tonumber(process.args[4] or "7") do
		shows["v" .. v] = { list = { pet(10 + v, "Lion", v, 2, 3000) }, at = { 3.15, 3.3, 3.6, 5 } }
	end
end
for key, case in shows do
	if case.gold then
		case.list[1].Count = { Tenth = true }
	end
	local done
	World.within(ctx, function()
		Run.State = "Result"
		World.module(ctx, "UI.Menu").show(false)
		Crate.play(case.list, function()
			done = World.Engine.Time
		end, case.more)
	end)
	local from, now = World.Engine.Time, 0
	for index, at in case.at do
		World.run(at - now, 60)
		now = at
		World.snapshot(key .. index, p)
	end
	World.run(4)
	print(key, "done after", done and math.floor((done - from) * 100) / 100, "on", Crate.On)
	World.within(ctx, Crate.clear)
	World.run(0.2)
end
World.write(if process.args[2] then "build/skins" .. (process.args[3] or "") .. ".json" elseif phone then "build/mreveals.json" else "build/reveals.json")
print("problems", World.problems())
