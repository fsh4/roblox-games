local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("./world")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local list = {}
for index, name in if process.args[2] == "solo" then { "Farx" } else { "Farx", "Ada" } do
	list[index] = World.join(index, name)
	World.run(1)
end
local p = list[1]
World.run(5)
local space = World.game:GetService("Workspace")
local Data = World.server("Data")
for _, player in list do
	local profile = Data.get(player)
	profile.Runs, profile.Best, profile.Trained, profile.Coins = 20, 42000, 30000, 10
	profile.Pets = { { Id = 1, Name = "Tiger", Variant = 1, Size = 1, Odds = 2 } }
end
for _, player in list do
	World.client(player)
end
World.run(4)
local ctx = World.Clients[p]
local at = space:GetServerTimeNow()
local id = math.floor(at) + 1
space:SetAttribute("EventCalls", string.format("0,0,%.2f,0,1|10,0,%.2f,%d,0", at + 9000, at + 400, id))
World.run(2)
local Tug
World.within(ctx, function()
	Tug = World.module(ctx, "TailTug")
end)
local starts = { Vector3.new(31, 3, 77), Vector3.new(29, 3, 63), Vector3.new(33, 3, 78) }
for index, player in list do
	player.Character.HumanoidRootPart.CFrame = CFrame.lookAt(starts[index], Vector3.new(46, 3, 70))
end
World.run(2)
local function side(name)
	World.snapshot(name, p, { cf = CFrame.lookAt(Vector3.new(24, 9, 87), Vector3.new(38, 4, 67)) })
end
World.snapshot("tug_near", p)
print("near", Tug.near())
for index, player in list do
	World.within(World.Clients[player], function()
		World.module(World.Clients[player], "Net").send("TugIn", tostring(space:GetAttribute("TugId")))
	end)
end
World.run(0.6)
local shots, last = {}, -1
local function play(seconds, bots)
	World.run(seconds, 30, function()
		local start, now = space:GetAttribute("TugStart"), space:GetServerTimeNow()
		if not start then
			return
		end
		local beat = math.floor((now - start) / 1.2 + 0.5)
		local gap = (now - start) - beat * 1.2
		if gap > 0 and gap < 0.1 and beat ~= last and beat >= 0 then
			last = beat
			if not bots then
				World.within(ctx, Tug.tap)
			end
			for index = 2, #list do
				local other = World.Clients[list[index]]
				World.within(other, function()
					World.module(other, "Net").send("TugPull", tostring(space:GetAttribute("TugId")))
				end)
			end
		end
	end)
end
play(3.4)
for index = 1, 3 do
	play(0.27)
	World.snapshot("tug_ring" .. index, p, { keep = true })
end
play(0.6)
World.snapshot("tug_pull", p, { keep = true })
side("tug_side")
local began = os.clock()
for round = 1, tonumber(process.args[3]) or 3 do
	local limit = 0
	while space:GetAttribute("TugWin") == nil and limit < 60 do
		play(0.1)
		limit += 0.1
		if round == 1 and limit > 5 and not shots.beat then
			shots.beat = true
			World.snapshot("tug_heave", p, { keep = true })
		end
	end
	print(string.format("%.0f s", os.clock() - began), "round", space:GetAttribute("TugRound"), "took", limit)
	for index, wait in { 0.35, 0.45, 0.9, 1.6 } do
		World.run(wait)
		print("  shot", index, string.format("%.0f s", os.clock() - began))
		World.snapshot("tug_win" .. round .. index, p, { keep = true })
		if index == 3 then
			side("tug_out" .. round)
		end
	end
	World.run(1.6)
	World.snapshot("tug_run" .. round, p, { cf = CFrame.lookAt(Vector3.new(10, 14, 100), Vector3.new(26, 3, 40)) })
	World.run(2)
end
World.run(2)
World.snapshot("tug_end", p)
print("free", p:GetAttribute("Tugging"), p.Character.HumanoidRootPart.Anchored)
World.write(if phone then "build/mheave.json" else "build/heave.json")
print("problems", World.problems())
