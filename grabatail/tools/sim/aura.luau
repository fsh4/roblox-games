local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("./world")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.Watch = true
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local mode = process.args[2] or "line"
local name = process.args[3] or "Fox"
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 9, 42000, 90000
World.run(1)
local Run = World.module(ctx, "Run")
if mode == "check" then
	local Beast, Mover = World.module(ctx, "Beast"), World.module(ctx, "Mover")
	local auras = p.Character.Parent:FindFirstChild("Auras")
	local root = p.Character.HumanoidRootPart.CFrame.Position
	local function lit()
		local on, near, rate = 0, 0, 0
		for _, item in auras:GetDescendants() do
			if item.ClassName == "ParticleEmitter" and item.Enabled then
				on += 1
				rate += item.Rate
			elseif item:IsA("BasePart") and item.CFrame.Position.Y > -500 then
				near += 1
			end
		end
		return on, near, math.floor(rate), #auras:GetChildren()
	end
	local before = select(4, lit())
	for round = 1, 3 do
		local list = {}
		World.within(ctx, function()
			for index = 1, 42 do
				table.insert(list, Beast.new("Zebra", index % 10 + 2, p.Character.Parent, 1))
			end
		end)
		World.run(1.5, 30, function()
			World.within(ctx, function()
				for index, beast in list do
					beast:pose(CFrame.new(root + Vector3.new(index % 7 * 8, 0, index // 7 * 8)), 0, 0, 0, 1 / 30)
				end
				Mover.flush()
			end)
		end)
		print("round", round, "emitters, parts near, rate, parts", lit())
		World.within(ctx, function()
			for _, beast in list do
				beast:free()
			end
		end)
		World.run(1)
		print("freed", round, "emitters, parts near, rate, parts", lit())
	end
	print("aura parts at start", before, "problems", World.problems())
	return
end
if mode == "line" then
	local Beast, Mover = World.module(ctx, "Beast"), World.module(ctx, "Mover")
	local list = {}
	local root = p.Character.HumanoidRootPart.CFrame.Position + Vector3.new(0, 60, 0)
	World.within(ctx, function()
		for v = tonumber(process.args[4] or "2"), tonumber(process.args[5] or "7") do
			table.insert(list, Beast.new(name, v, p.Character.Parent, 1))
		end
	end)
	for n = 1, 3 do
		World.run(0.8, 30, function()
			World.within(ctx, function()
				for index, beast in list do
					beast:pose(CFrame.new(root + Vector3.new((index - (#list + 1) / 2) * 14, 0, 0)) * CFrame.Angles(0, math.pi + 0.5, 0), 0, 0, 0, 1 / 30)
				end
				Mover.flush()
			end)
		end)
		World.snapshot("aura_" .. name .. n, p, { cf = CFrame.lookAt(root + Vector3.new(0, 5 + #list * 1.8, 6 + #list * 9), root + Vector3.new(0, 2.6, 0)), bare = true })
	end
else
	for v = tonumber(process.args[4] or "2"), tonumber(process.args[5] or "7") do
		World.within(ctx, function()
			Run.begin(2)
		end)
		World.run(2)
		local sim = Run.now()
		sim.Luck.First = nil
		World.within(ctx, function()
			local mount = getmetatable(sim).__index.mount(900 + v, name, v, sim.S + 24, 0, sim.World)
			mount.V = 60
			if sim.Mount then
				sim.Mount.Free, sim.Mount.Close = true, 16
				table.insert(sim.Herd, sim.Mount)
			end
			table.insert(sim.Herd, mount)
			sim:grab(mount, "Grab", 0)
		end)
		World.run(0.16, 30)
		World.snapshot("road" .. v .. "a", p)
		World.run(0.24, 30)
		World.snapshot("road" .. v .. "b", p)
		World.run(1.4, 30)
		World.snapshot("road" .. v .. "c", p)
		World.within(ctx, Run.reset)
		World.run(3, 10)
	end
end
World.write("build/aura_" .. mode .. (process.args[4] or "") .. ".json")
print("aura", mode, "problems", World.problems())
