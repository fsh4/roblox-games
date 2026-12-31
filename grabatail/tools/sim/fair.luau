local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("./world")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local phone, part = process.args[1] == "phone", process.args[2] or "race"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local list = {}
for index, name in { "Farx", "Ada" } do
	list[index] = World.join(index, name)
	World.run(1)
end
local p = list[1]
World.run(5)
local space = World.game:GetService("Workspace")
local Data = World.server("Data")
for index, player in list do
	local profile = Data.get(player)
	profile.Runs, profile.Best, profile.Trained, profile.Coins = 20, 42000, 30000, 10
	profile.Pets = {}
	for id, name in if index == 1 then { "Tiger", "Dragon", "Pig", "Zebra", "RubberShark", "Raptor", "Cat" } else { "Lion" } do
		profile.Pets[id] = { Id = id, Name = name, Variant = 1, Size = 1, Odds = 2 }
	end
end
for _, player in list do
	World.client(player)
end
World.run(4)
local at = space:GetServerTimeNow()
local kind = if part == "race" then 12 else 13
space:SetAttribute("EventCalls", string.format("0,0,%.2f,0,1|%d,0,%.2f,%d,0", at + 9000, kind, at + 400, math.floor(at) + 1))
World.run(4)
local tag = part .. (if phone then "_ph_" else "_pc_")
local function snap(name, extra)
	World.snapshot(tag .. name, p, extra or { keep = true })
end
local function within(player, fn)
	World.within(World.Clients[player], fn)
end
local function send(player, ...)
	local args = { ... }
	within(player, function()
		World.module(World.Clients[player], "Net").send(table.unpack(args))
	end)
end
if part == "race" then
	snap("invite")
	send(p, "RaceIn", space:GetAttribute("RaceId"), 2)
	send(list[2], "RaceIn", space:GetAttribute("RaceId"), 1)
	within(p, function()
		World.module(World.Clients[p], "UI.RacePick").open(2)
	end)
	World.run(1)
	snap("pick")
	while not p:GetAttribute("Racing") do
		World.run(0.2)
	end
	World.run(1.2)
	snap("count")
	local id, go = space:GetAttribute("RaceId"), space:GetAttribute("RaceGo")
	while space:GetServerTimeNow() < go + 1 do
		World.run(0.1)
	end
	local lane = 1
	for shot = 1, 6 do
		World.run(3.4)
		lane = lane % 5 + 1
		send(p, "RaceTurn", id, lane, math.floor((space:GetServerTimeNow() - go) * 30) + 1)
		World.run(0.5)
		snap("run" .. shot)
	end
	local spent = 0
	while p:GetAttribute("Racing") and spent < 45 do
		World.run(0.5)
		spent += 0.5
		if spent >= 26 and spent % 2 == 0 then
			snap("late" .. spent)
		end
	end
	World.run(1)
	snap("home")
	print("racing", p:GetAttribute("Racing"), "anchored", p.Character.HumanoidRootPart.Anchored)
else
	snap("invite")
	p.Character.HumanoidRootPart.CFrame = CFrame.lookAlong(Vector3.new(0, 3.2, 106), Vector3.zAxis)
	World.run(1)
	World.snapshot(tag .. "line", p, { cf = CFrame.lookAt(Vector3.new(0, 10, 90), Vector3.new(0, 5, 112)) })
	local Rules
	within(p, function()
		Rules = require("./engine").require(World.game:GetService("ReplicatedStorage").Shared.Heist)
	end)
	local id, from = space:GetAttribute("HeistId"), space:GetAttribute("HeistFrom")
	local z, shot = 106, {}
	for tick = 1, 400 do
		World.run(0.1)
		local state, since = Rules.at(id, space:GetServerTimeNow() - from)
		if state == "Sleep" and z < 170 then
			z += 1.4
			p.Character.HumanoidRootPart.CFrame = CFrame.lookAlong(Vector3.new(0, 3.2, z), Vector3.zAxis)
		end
		if z > 125 and since > 0.4 and not shot[state] then
			shot[state] = true
			World.snapshot(tag .. "state_" .. state, p, { cf = CFrame.lookAt(Vector3.new(0, 11, z - 17), Vector3.new(0, 5, z + 6)) })
		end
		if z >= 170 and shot.Look then
			break
		end
	end
	World.run(2)
	send(p, "HeistGrab", space:GetAttribute("HeistId"))
	World.run(0.4)
	World.snapshot(tag .. "egg", p, { cf = CFrame.lookAt(Vector3.new(0, 11, 153), Vector3.new(0, 5, 176)) })
	World.snapshot(tag .. "wide", p, { cf = CFrame.lookAt(Vector3.new(26, 20, 130), Vector3.new(0, 6, 180)) })
	print("egg", p:GetAttribute("HeistEgg"))
end
World.write("build/" .. tag .. ".json")
print("problems", World.problems())
