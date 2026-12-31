local World = require("./world")
local Suite = {}
local passed, failed = 0, 0
function Suite.check(name, ok, extra)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL", name, extra)
	end
end
local check = Suite.check
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(6)
local ctx = World.client(p)
local space = World.game:GetService("Workspace")
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 20, 42000, 30000
local Runs = World.server("Runs")
local function call(kinds, time)
	local now = space:GetServerTimeNow()
	local line = string.format("0,0,%.2f,0,1", now + 9000)
	for _, kind in kinds do
		line ..= string.format("|%d,0,%.2f,%d,0", kind, now + time, math.floor(now) + 1)
	end
	space:SetAttribute("EventCalls", line)
end
call({}, 1)
World.run(3)
Runs.offer(p)
World.run(2)
local Run, Hud, Events = World.module(ctx, "Run"), World.module(ctx, "UI.Hud"), World.module(ctx, "UI.Events")
local said = {}
local old = Hud.word
Hud.word = function(text, ...)
	table.insert(said, text)
	return old(text, ...)
end
local function heard(part)
	for _, text in said do
		if string.find(text, part, 1, true) then
			return true
		end
	end
	return false
end
local function begin()
	World.within(ctx, function()
		Run.begin(1)
	end)
	World.run(4, 30, function()
		local sim = Run.now()
		if sim then
			sim.Grip = sim.Max
		end
	end)
end
local function finish()
	World.within(ctx, function()
		World.module(ctx, "Net").send("End", 100, 0, "Fall")
	end)
	World.run(1)
	World.within(ctx, function()
		Run.reset()
	end)
	World.run(12)
end
begin()
local sim = Run.now()
check("the ride runs", Run.State == "Run" and Runs.Live[p] ~= nil, Run.State)
check("no event at the start", sim.Luck.Wild == nil and Runs.Live[p].Luck.Wild == nil)
call({ 1 }, 200)
World.run(3, 30, function()
	sim.Grip = sim.Max
end)
check("the text speaks of the next ride", heard("Next ride: 3x rare looks"), table.concat(said, " / "))
check("the text does not promise it for now", not heard("Lucky Stampede!"), table.concat(said, " / "))
check("the luck of this ride stays locked for the player", Run.now().Luck.Wild == nil)
check("and on the server", Runs.Live[p] ~= nil and Runs.Live[p].Luck.Wild == nil)
finish()
check("the ride is over", Runs.Live[p] == nil and Run.State ~= "Run", Run.State)
said = {}
begin()
check("the next ride has it", Run.now().Luck.Wild == 1 and Runs.Live[p].Luck.Wild == 1, tostring(Run.now().Luck.Wild))
call({}, 1)
World.run(2, 30, function()
	Run.now().Grip = Run.now().Max
end)
check("an event that ends does not leave the ride", Run.now().Luck.Wild == 1 and Runs.Live[p].Luck.Wild == 1)
said = {}
call({ 2 }, 15)
World.run(2, 30, function()
	Run.now().Grip = Run.now().Max
end)
check("no promise when the event ends too soon", not heard("ride coins"), table.concat(said, " / "))
call({ 6 }, 200)
World.run(4, 30, function()
	Run.now().Grip = Run.now().Max
end)
local near, wet = 0, 0
local images = World.module(ctx, "Assets").Images
for _, item in space:GetDescendants() do
	if item.ClassName == "ParticleEmitter" and item.Parent and item.Enabled then
		wet += if item.Texture == images.Rain then 1 else 0
		near += if item.Parent.Name == "Weather" and item.Parent.Size.X > 64 then 1 else 0
	end
end
check("a storm puts nothing over the road", World.module(ctx, "Weather").Kind == 6 and near == 0, near)
check("and no rain at all", wet == 0, wet)
print(passed .. " passed, " .. failed .. " failed, problems " .. World.problems())
