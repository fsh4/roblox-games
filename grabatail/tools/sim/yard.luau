local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local Data, Pens = World.server("Data"), World.server("Pens")
local a = Suite.arrive(31, "Ada")
World.within(World.serverContext, function()
	for i, name in { "Pig", "Cow", "Chicken", "Reindeer", "Lion", "Duck" } do
		Pens.add(a, { Id = 100 + i, Name = name, Variant = 1, Size = 1, Odds = 5 })
	end
	Pens.changed(a)
end)
Data.get(a).Runs = 4
World.run(1)
local ctx = World.client(a)
World.run(6)
local yard = World.module(ctx, "Pen").List[a:GetAttribute("Pen")]
local guest
for _, one in yard.Guests do
	if not guest or one.Speed > guest.Speed then
		guest = one
	end
end
for frame = 1, 6 do
	World.run(0.13, 60)
	local at = guest.At
	local side = CFrame.Angles(0, guest.Yaw, 0).RightVector
	local eye = at + side * 13 + Vector3.new(0, 6, 0)
	World.snapshot("yard" .. frame, a, { cf = CFrame.lookAt(eye, at + Vector3.new(0, 2, 0)), fov = 50 })
end
local pen = World.module(ctx, "Pen")
local failed = 0
local function check(name, ok, more)
	print(if ok then "ok  " else "FAIL", name, more or "")
	failed += if ok then 0 else 1
end
local Engine = require("./engine")
local camera = Engine.camera(ctx)
local acts = {}
for step, state in { "Look", "Nap", "Look", "Look", "Look", "Look" } do
	World.run(1, 60)
	guest.Act, guest.Goal, guest.Rest, guest.Calm = state, nil, 9, nil
	guest.Beast:face(if state == "Nap" then "Sleep" else "Idle")
	local at = guest.At
	camera.CFrame = CFrame.lookAt(at + CFrame.Angles(0, guest.Yaw, 0) * Vector3.new(4, 6, -13), at + Vector3.new(0, guest.Beast.High * 0.5, 0))
	local hit, again, sky
	World.within(ctx, function()
		hit = pen.pat(640, 360)
		again = pen.pat(640, 360)
	end)
	acts[guest.Act] = true
	check("pat " .. step .. " from " .. state, hit and not again, guest.Act .. " " .. guest.Beast.Mood)
	World.run(0.2, 60)
	World.snapshot("pat" .. step, a, { cf = CFrame.lookAt(at + CFrame.Angles(0, guest.Yaw, 0) * Vector3.new(4, 6, -13), at + Vector3.new(0, 2, 0)), fov = 60 })
end
World.within(ctx, function()
	camera.CFrame = CFrame.new(0, 200, 0) * CFrame.Angles(1.2, 0, 0)
	check("the sky is nobody", not pen.pat(640, 360))
end)
check("reactions differ", acts.Shake and (acts.Play or acts.Look))
print("failed", failed)
World.write("build/yard.json")
print("problems", World.problems())
