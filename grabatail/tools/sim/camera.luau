local process = require("@lune/process")
local World = require("./world")
local Engine = World.Engine
local phone = process.args[1] == "phone"
local shots = {}
for _, name in string.split(process.args[2] or "", ",") do
	shots[name] = true
end
local size = tonumber(process.args[3]) or 1
World.load(process.env.RBXL or "build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local Run = World.module(ctx, "Run")
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 9, 42000, 9e9
local Animals = World.within(ctx, function()
	return Engine.require(World.game:GetService("ReplicatedStorage").Shared.Animals)
end)
World.run(1)
World.within(ctx, function()
	Run.begin(2)
end)
World.run(2)
local sim = Run.now()
local bad = {}
local part, parts = tonumber(process.args[4]) or 1, tonumber(process.args[5]) or 1
for index, info in Animals.List do
	if index % parts ~= part % parts then
		continue
	end
	if process.args[2] and next(shots) and not shots[info.Name] and process.args[2] ~= "" then
		continue
	end
	local mount
	World.within(ctx, function()
		sim.Luck.First = nil
		table.clear(sim.Herd)
		mount = getmetatable(sim).__index.mount(9000 + index, info.Name, 1, sim.S + 24, 0, 2)
		mount.V = 70
		table.insert(sim.Herd, mount)
		sim:grab(mount, "Grab", 0)
		if size > 1 then
			sim:grow(9000 + index, size, 1, false)
		end
	end)
	World.run(1.8, 30, function()
		sim.Grip, sim.Buck, sim.BuckWait, sim.Boost = sim.Max, 0, 5, 0
		mount.Age, mount.Mad = 0, false
		sim.Y, sim.VY = 0, 0
		return true
	end)
	if sim.Mount ~= mount then
		print("lost", info.Name)
		continue
	end
	local camera = Engine.camera(ctx)
	local cf, half = camera.CFrame, math.tan(math.rad(camera.FieldOfView / 2))
	local function y(s, up)
		local at = cf:PointToObjectSpace(sim.Road:point(s, mount.U, up))
		return if at.Z < -1 then 0.5 - at.Y / -at.Z / half / 2 else 9
	end
	local look, r = cf.LookVector, sim.Road
	local front = mount.S + mount.Front
	local top, near, far, rider = math.min(y(mount.S, mount.Tall), y(front, mount.Tall)), y(front + 40, 0), y(front + 140, 0), y(sim.S, 2)
	local flat = Vector3 and 0
	local line = string.format("%-13s tall %4.1f long %4.1f eye %4.1f pitch %4.1f top %.2f far %.2f near %.2f rider %.2f", info.Name, mount.Tall, mount.Front - mount.Rear, cf.Position.Y, math.deg(math.asin(-look.Y)), top, far, near, rider)
	table.insert(bad, { far - top, line })
	if shots[info.Name] then
		World.snapshot("Cam" .. info.Name .. size, p)
	end
end
table.sort(bad, function(a, b)
	return a[1] > b[1]
end)
for _, row in bad do
	print(string.format("%.2f ", row[1]) .. row[2])
end
if next(shots) then
	World.write(if phone then "build/mcamera.json" else "build/camera.json")
end
print("problems", World.problems())
