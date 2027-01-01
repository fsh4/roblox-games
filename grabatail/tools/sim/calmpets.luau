local process = require("@lune/process")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local World = require("./world")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
World.game:GetService("Workspace"):SetAttribute("EventCalls", "0,0,9999999999,0,1")
local p = World.join(1, "Farx")
World.run(3)
local ctx = World.client(p)
local space = World.game:GetService("Workspace")
local fails = 0
local function check(name, good, extra)
	print((if good then "ok   " else "FAIL ") .. name, extra or "")
	fails += if good then 0 else 1
end
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 20, 42000, 9e6
for index, name in { "Cow", "Pig", "Lion", "Goat", "Penguin" } do
	World.server("Pens").add(p, { Id = profile.NextId, Name = name, Variant = index + 1, Size = 1, Odds = 5 })
	profile.NextId += 1
end
p:SetAttribute("Worn", "Dragon:3")
World.run(6)
local Low, Audio, Takes, Speech = World.module(ctx, "Low"), World.module(ctx, "Sound"), World.module(ctx, "Recordings"), World.module(ctx, "UI.Speech")
local Config = World.server("Data") and World.within(ctx, function()
	return World.Engine.require(World.game:GetService("ReplicatedStorage").Shared.Config)
end)
local names = {}
local function lively()
	local count = 0
	table.clear(names)
	for _, item in space:GetDescendants() do
		local kind = item.ClassName
		if (kind == "ParticleEmitter" or kind == "Trail") and item.Enabled and item.Rate ~= 0 and not item:FindFirstAncestor("Lobby") and not item:FindFirstAncestor("Map") and not item:FindFirstAncestor("Weather") then
			count += 1
			table.insert(names, item:GetFullName())
		end
	end
	return count
end
local human = p.Character:FindFirstChildOfClass("Humanoid")
check("lobby speed is 25", human.WalkSpeed == 25, human.WalkSpeed)
local before = lively()
World.within(ctx, function()
	Low.set(true)
end)
World.run(2)
local after = lively()
check("pets had effects", before > 0, before)
check("low performance clears them", after == 0, table.concat(names, " "))
World.within(ctx, function()
	Low.set(false)
end)
World.run(2)
check("and they come back", lively() > 0, lively())

local songs = #Takes.Songs.Fair
check("six lobby songs", songs == 6, songs)
local function current()
	local loud = nil
	for _, sound in Audio.songs("Fair") do
		if sound.Volume > 0.01 and (not loud or sound.Volume > loud.Volume) then
			loud = sound
		end
	end
	if loud then
		return loud
	end
	return nil
end
local change = Audio.song
Audio.song = function() end
local seen, count, last = {}, 0, nil
for _ = 1, songs do
	local now = World.within(ctx, current)
	if now and not seen[now.Name] then
		seen[now.Name] = true
		count += 1
	end
	check("not the same song twice", now ~= nil and now ~= last, now and now.Name)
	last = now
	now.TimePosition += 60
	World.within(ctx, function()
	change("Meadow", 0.1)
end)
	World.run(1)
	World.within(ctx, function()
	change("Fair", 0.1)
end)
	World.run(1)
end
Audio.song = change
check("every song had its turn", count == songs, count)

World.snapshot("none", p, { cf = CFrame.lookAt(Vector3.new(20, 9, 70), Vector3.new(0, 4, 20)), fov = 60 })
for index, text in { "Hi everyone!", "Double luck for everyone tonight, bring your friends!", "Admin party starts in 5 minutes, get ready to ride with your friends, we will drop rare animals and free potions for all of you, thank you for playing with us!!!" } do
	World.within(ctx, function()
	Speech.say(text, 1, "4Farx")
end)
	World.run(5)
	World.snapshot("say" .. index, p, { keep = true })
end
World.write(if phone then "build/mcalmpets.json" else "build/calmpets.json")
print("fails", fails, "problems", World.problems())
