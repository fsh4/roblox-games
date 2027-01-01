local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local Engine = World.Engine
local what = process.args[1] or "zone"
local phone = process.args[2] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.8)
local function shared(name)
	return World.within(World.serverContext, function()
		local at = World.game:GetService("ReplicatedStorage").Shared
		for _, part in string.split(name, ".") do
			at = at[part]
		end
		return Engine.require(at)
	end)
end
local Data, Runs, Worlds, Rift = World.server("Data"), World.server("Runs"), shared("Worlds"), shared("Rift")
local space = World.game:GetService("Workspace")
local profile = Data.get(p)
profile.Runs, profile.Gift.Day = 9, Runs.day()
profile.Trained, profile.Glove, profile.Gloves.Rainbow = 9e13, "Rainbow", true
profile.Rebirths, profile.Best = 8, 101000
local ctx = World.client(p)
local bot = Bot.new(ctx, 0.9)
local bad = 0
local function check(name, ok, note)
	if not ok then
		bad += 1
	end
	print(if ok then "ok" else "FAIL", name, note or "")
end
space:SetAttribute("EventCalls", "0,0,9999999999,0,1")
World.run(1)
local shots = 0
local function snap()
	shots += 1
	World.snapshot((if phone then "m_" else "") .. "story_" .. what .. shots, p)
end
local function ride(time, stop)
	World.run(time, 30, function()
		local sim = bot.Run.now()
		if sim then
			sim.Grip = sim.Max
		end
		Bot.step(bot, 1 / 30)
		if stop and sim and stop(sim) then
			return false
		end
	end)
	return bot.Run.now()
end
local function begin(index)
	World.within(ctx, function()
		bot.Run.begin(index, true)
	end)
end

local Story = shared("Story")
if what == "hub" then
	World.run(4)
	local V, C = require("@lune/roblox").Vector3, require("@lune/roblox").CFrame
	local gate = shared("Data.World").Hub.gates.Story
	local mouth = V.new(gate.x, 0, gate.z)
	p.Character.HumanoidRootPart.CFrame = C.lookAt(mouth + V.new(0, 3, 30), mouth + V.new(0, 3, 0))
	World.run(1.5, 30, function()
		World.view(p).CFrame = C.lookAt(mouth + V.new(-36, 34, 74), mouth + V.new(-36, 8, 0))
	end)
	snap()
else
	begin(Story.Index)
	World.run(1)
	local sim = bot.Run.now()
	check("in the Storybook", sim and Worlds.at(sim.S + 60) == Story.Index)
	sim = ride(5)
	snap()
	local pages = 0
	for page = 1, 2 do
		ride(40, function(s) return s.S > Story.place(page) - 190 end)
		snap()
		ride(40, function(s) return s.S > Story.place(page) - 45 end)
		snap()
		sim = ride(20, function(s) return s.S > Story.place(page) + 6 end)
		World.run(0.1)
		snap()
		ride(1.6)
		snap()
	end
	check("two pages read", sim.Read == 2, sim.Read)
	check("both called an animal", sim.Called == 2, sim.Called)
end
print("bad", bad, "problems", World.problems())
World.write("build/" .. (if phone then "m" else "") .. "story" .. what .. ".json")
