local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check = Suite.check
local Data, Pens = World.server("Data"), World.server("Pens")
local Animals = Suite.shared("Animals")
local a = Suite.arrive(31, "Ada")
local profile = Data.get(a)
local names = { "Pig", "Cow", "Sheep", "Chicken", "Goat", "Duck" }
World.within(World.serverContext, function()
	for i, name in names do
		Pens.add(a, { Id = 100 + i, Name = name, Variant = 1, Size = 1, Odds = 5 })
	end
	Pens.changed(a)
end)
World.run(1)
local ctx = World.client(a)
local Pen = World.module(ctx, "Pen")
local yard = Pen.List and Pen.List[a:GetAttribute("Pen")]
check("the pen exposes its guests", yard ~= nil)
if not yard then
	print("problems", World.problems())
	return
end
local slip, moved, jerk, count, bump, spin = 0, 0, 0, 0, 0, 0
local last = {}
World.run(40, 60, function()
	for _, guest in yard.Guests do
		local was = last[guest]
		if was then
			local step = (guest.At - was.At).Magnitude * 60
			local turn = math.abs((guest.Yaw - was.Yaw + math.pi) % (math.pi * 2) - math.pi) * 60
			slip += math.max(0, step - math.max(guest.Speed, 0))
			moved += step
			jerk = math.max(jerk, math.abs(step - was.Step))
			spin = math.max(spin, turn)
			count += 1
			last[guest] = { At = guest.At, Yaw = guest.Yaw, Step = step }
		else
			last[guest] = { At = guest.At, Yaw = guest.Yaw, Step = 0 }
		end
	end
	local list = {}
	for _, one in yard.Guests do
		for _, other in list do
			if (one.At - other.At).Magnitude < (one.Round + other.Round) * 0.7 then
				bump += 1
			end
		end
		table.insert(list, one)
	end
	return true
end)
print(string.format("samples %d slide share %.3f worst speed step %.2f fastest turn %.2f overlap frames %d", count, slip / math.max(moved, 1), jerk, spin, bump))
check("bodies slide very little", slip / math.max(moved, 1) < 0.12)
check("speed never jumps", jerk < 4)
check("turns stay calm", spin < 2.4)
print("problems", World.problems())
