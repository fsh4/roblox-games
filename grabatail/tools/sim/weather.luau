local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local roblox = require("@lune/roblox")
local phone = process.args[2] == "phone"
local kind = tonumber(process.args[1]) or 4
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(6)
local ctx = World.client(p)
local bot = Bot.new(ctx, 0.9)
local Run = bot.Run
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 9, 42000, 3000
World.server("Runs").offer(p)
World.run(2)
local workspace = World.game:GetService("Workspace")
local lighting = World.game:GetService("Lighting")
local function look()
	local list = {}
	for _, key in { "Ambient", "OutdoorAmbient", "Brightness", "ExposureCompensation", "ClockTime" } do
		list[key] = lighting[key]
	end
	for _, key in { "Density", "Color", "Decay" } do
		list["Air" .. key] = lighting.Air[key]
	end
	for _, key in { "TintColor", "Saturation" } do
		list["Tone" .. key] = lighting.Tone[key]
	end
	for _, key in { "SkyboxLf", "SkyboxRt", "SkyboxBk", "SkyboxFt", "SkyboxUp", "SkyboxDn" } do
		list[key] = lighting.Dome[key]
	end
	return list
end
local function same(a, b)
	local bad = {}
	for key, value in a do
		local other = b[key]
		local gap = if type(value) == "number" then math.abs(value - other) elseif type(value) == "string" then (if value == other then 0 else 1) else math.abs(value.R - other.R) + math.abs(value.G - other.G) + math.abs(value.B - other.B)
		if gap > 0.01 then
			table.insert(bad, key)
		end
	end
	return if #bad == 0 then "same" else "DIFFERENT " .. table.concat(bad, " ")
end
local function call(which, time)
	local till, id = workspace:GetServerTimeNow() + time, math.floor(workspace:GetServerTimeNow())
	local line = string.format("0,0,%.2f,0,1", till)
	for one in string.gmatch(tostring(which), if which >= 10 and which <= 16 then "%d+" else "%d") do
		if one ~= "0" then
			line ..= string.format("|%s,0,%.2f,%d,0", one, till, id)
		end
	end
	workspace:SetAttribute("EventCalls", line)
end
call(0, 1000)
World.run(4)
local Weather = World.module(ctx, "Weather")
local before = look()
print("quiet", Weather.Kind)
World.Watch = workspace:FindFirstChild("Shower")
call(kind, 1000)
local seen = {}
local function shot(name, options)
	if not seen[name] then
		seen[name] = true
		World.snapshot(name .. kind, p, options)
	end
end
local function find(folder, test)
	local holder = workspace:FindFirstChild(folder)
	if holder then
		for _, item in holder:GetChildren() do
			if test(item) then
				return item
			end
		end
	end
	return nil
end
local function up(item)
	return item.CFrame.Position.Y > -900
end
local function watch(time, tag)
	local t = 0
	World.run(time, 30, function(dt)
		t += 1 / 30
		if tag == "r" then
			Bot.step(bot, 1 / 30)
			local sim = Run.now()
			if sim then
				sim.Grip = sim.Max
			end
		end
		local rock = find("Shower", function(item)
			return item.Name == "Meteor" and up(item)
		end)
		if rock and rock.CFrame.Position.Y < 120 and t > 4 then
			local at = rock.CFrame.Position
			shot(tag .. "fall", if tag == "l" then { cf = roblox.CFrame.lookAt(roblox.Vector3.new(at.X * 0.6, 12, at.Z * 0.6 + 30), at * roblox.Vector3.new(1, 0.6, 1)) } else nil)
		end
		local hole = t > 3 and find("Shower", function(item) return item.Name == "Crater" and up(item) and item.Size.X > 13 and item.CFrame.Position.Y < 6 end)
		if hole then
			local at = hole.CFrame.Position
			shot(tag .. "hit", { cf = roblox.CFrame.lookAt(at + roblox.Vector3.new(-math.sign(at.X) * 26, 14, -18), at + roblox.Vector3.new(0, 3, 0)) })
		end
		local bolt = find("Bolts", up)
		if bolt then
			local at = bolt.CFrame.Position * roblox.Vector3.new(1, 0, 1)
			shot(tag .. "bolt", if tag == "l" then { cf = roblox.CFrame.lookAt(roblox.Vector3.new(0, 9, 90), at + roblox.Vector3.new(0, 40, 0)) } else nil)
		end
		if t > 5 then
			shot(tag .. "mood")
			if tag == "l" then
				shot("lsky", { cf = roblox.CFrame.lookAt(roblox.Vector3.new(0, 30, 60), roblox.Vector3.new(0, 74, 160)) })
				shot("lwide", { cf = roblox.CFrame.lookAt(roblox.Vector3.new(0, 9, 40), roblox.Vector3.new(30, 26, 140)) })
			end
		end
	end)
end
if kind == 4 then
	World.run(3)
	World.within(ctx, function()
		World.module(ctx, "Skies.Shower").throw(roblox.Vector3.new(83, 0, 63), 0.8, 1.2, true, 0.8)
	end)
end
watch(14, "l")
print("lobby", Weather.Kind, World.problems())
do
	local Crate = World.module(ctx, "Crate")
	local mood = look()
	World.within(ctx, function()
		Run.State = "Result"
		World.module(ctx, "UI.Menu").show(false)
		Crate.play({ { Pet = { Id = 950, Name = "Phoenix", Variant = 1, Size = 1, Odds = 9000000 }, How = "Pen", Sold = 0, New = true } }, function() end)
	end)
	World.run(2)
	World.snapshot("crate" .. kind, p)
	World.run(20)
	World.within(ctx, function()
		Crate.clear()
		Run.home()
	end)
	World.run(3)
	print("crate", Run.State, same(mood, look()))
end
World.within(ctx, function()
	World.module(ctx, "Store").Profile.Runs = 9
	Run.begin(1)
end)
World.run(1.5)
watch(12, "r")
print("road", Run.State, World.problems())
World.within(ctx, function()
	Run.home()
end)
World.run(8)
call(0, 1000)
World.run(6)
print("after", Weather.Kind, Run.State, same(before, look()))
World.write(if phone then "build/mweather" .. kind .. ".json" else "build/weather" .. kind .. ".json")
print("problems", World.problems())
