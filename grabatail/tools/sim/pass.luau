local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("./world")
World.load(process.args[1] or "build/game.rbxl", { 1280, 720 }, false)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 9, 42000, 90000
World.run(1)
local Run = World.module(ctx, "Run")
local Beast = World.module(ctx, "Beast")
local camera = World.view(p)
local seen = {}
local make = Beast.new
Beast.new = function(name, ...)
	local beast = make(name, ...)
	seen[beast] = true
	return beast
end
local worst, bad = 99, 0
for _, name in { "Giraffe", "Elephant", "Rhino", "Lion" } do
	World.within(ctx, function()
		Run.begin(2)
	end)
	World.run(2)
	local sim = Run.now()
	sim.Luck.First = nil
	local function put(id, kind)
		World.within(ctx, function()
			if sim.Mount then
				sim.Mount.Free, sim.Mount.Close = true, 16
				table.insert(sim.Herd, sim.Mount)
			end
			local mount = getmetatable(sim).__index.mount(id, kind, 1, sim.S + 24, 0, sim.World)
			mount.V = 60
			table.insert(sim.Herd, mount)
			sim:grab(mount, "Grab", 0)
		end)
	end
	put(901, name)
	World.run(1.5, 30)
	put(902, "Pig")
	local near, ghost = 999, 0
	for _ = 1, 60 do
		World.run(0.034, 30)
		local eye = camera.CFrame.Position
		for beast in seen do
			if beast.Folder.Parent and not beast.Resting and beast ~= nil then
				local gap = beast:gap(eye)
				if beast.Name == name and gap < near then
					near, ghost = gap, beast.Ghost
				end
				if gap < 3 then
					worst = math.min(worst, beast.Ghost)
					if beast.Ghost < 0.75 then
						bad += 1
						print(name, "in view", beast.Name, "gap", math.floor(gap * 10) / 10, "ghost", math.floor(beast.Ghost * 100) / 100)
					end
				end
			end
		end
	end
	print(name, "nearest", math.floor(near * 10) / 10, "ghost then", math.floor(ghost * 100) / 100)
	World.within(ctx, Run.reset)
	World.run(3, 10)
end
print("pass problems " .. bad)
