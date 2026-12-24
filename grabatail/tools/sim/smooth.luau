local process = require("@lune/process")
local World = require("./world")
World.load("build/game.rbxl", { 1280, 720 }, false)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local Run, Cutscene, Reveal, Fx = World.module(ctx, "Run"), World.module(ctx, "Cutscene"), World.module(ctx, "UI.Reveal"), World.module(ctx, "Fx")
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 9, 42000, 9e8
World.run(1)
Fx.shake = function() end
local wash, veil = Reveal.wash, 0
Reveal.wash = function(color, amount)
	veil = math.max(amount, 0)
	return wash(color, amount)
end
local WORLD = { TRex = 7, Dragon = 7, Unicorn = 1, Reindeer = 6, Mammoth = 6, MoonWolf = 9, Tiger = 4, Elephant = 3, StarWhale = 9, GoldenPoodle = 2, GarbageKing = 2, Mermaid = 5, Kraken = 5, Yeti = 6, Brachiosaurus = 7, ClawMachine = 8, CometFox = 9, Kitsune = 10, Phoenix = 10, Hydra = 10, WorldSerpent = 10 }
local name = process.args[1] or "TRex"
World.within(ctx, function()
	Run.begin(WORLD[name])
end)
World.run(2)
local sim = Run.now()
sim.Luck.First = nil
World.within(ctx, function()
	local mount = getmetatable(sim).__index.mount(901, name, 1, sim.S + 24, 0, sim.World)
	mount.V = 70
	table.insert(sim.Herd, mount)
	sim:grab(mount, "Grab", 0)
end)
World.run(1 / 60, 60)
local camera = World.Engine.camera(World.Clients[p])
local last, flow, turn
local cuts, time, steep, jump = 0, 0, 0, 0
while Cutscene.On and time < 20 do
	World.run(1 / 60, 60)
	time += 1 / 60
	local now = camera.CFrame
	if last then
		local move = now.Position - last.Position
		local angle = math.deg(math.acos(math.clamp(now.LookVector:Dot(last.LookVector), -1, 1)))
		if veil < 0.97 and flow then
			local change, twist = (move - flow).Magnitude, math.abs(angle - turn)
			steep, jump = math.max(steep, angle), math.max(jump, change)
			if angle > 7 or change > 5 or twist > 2 then
				cuts += 1
				print(string.format("  %s %.2f s: step %.1f studs, change %.1f, turn %.1f deg, twist %.1f, veil %.2f", name, time, move.Magnitude, change, angle, twist, veil))
			end
		end
		if veil < 0.97 then
			flow, turn = move, angle
		else
			flow = nil
		end
	end
	last = now
end
print(string.format("%s %s: %.1f s, visible cuts %d, most turn %.1f deg/frame, most change %.1f studs/frame, problems %d", if cuts == 0 then "ok  " else "FAIL", name, time, cuts, steep, jump, World.problems()))
