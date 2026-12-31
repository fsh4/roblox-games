local roblox = require("@lune/roblox")
local CFrame = roblox.CFrame
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, act, send = Suite.check, Suite.act, Suite.send
local Rules, Runs = Suite.shared("Race"), World.server("Runs")
local a, _, pa = Suite.arrive(11, "Ada")
local b, _, pb = Suite.arrive(12, "Bob")
for _, profile in { pa, pb } do
	profile.Runs, profile.Best = 20, 42000
end
World.run(12)
local space = Suite.Game:GetService("Workspace")
local serial = 80
local function now()
	return space:GetServerTimeNow()
end
local function call(span)
	serial += 1
	local id = math.floor(now()) + serial
	space:SetAttribute("EventCalls", string.format("0,0,9999999999,0,1|12,0,%.2f,%d,0", now() + span, id))
	World.run(2.5)
	return space:GetAttribute("RaceId")
end
local function step()
	return math.floor((now() - space:GetAttribute("RaceGo")) / Rules.Step)
end
pa.Pets = { { Id = 1, Name = "Dragon", Variant = 1, Size = 1, Odds = 2 } }
pb.Pets = {}
act(a, "RaceIn", "1.1", 1)
act(a, "RaceTurn", "1.1", 2, 5)
check("no race, no entry", a:GetAttribute("RaceIn") == nil and a:GetAttribute("Racing") == nil)
local id = call(600)
check("the event opens a race", id ~= nil and space:GetAttribute("RaceMany") == 0, id)
for _, bad in { 0 / 0, 1, {}, true, "", "0" } do
	act(a, "RaceIn", bad, 1)
end
World.run(3)
for _, bad in { 99, "1", {}, -1, 0 / 0 } do
	act(a, "RaceIn", id, bad)
end
check("only own pets and the right race", a:GetAttribute("RaceIn") == nil and space:GetAttribute("RaceMany") == 0)
World.run(3)
act(a, "RaceIn", id, 1)
act(b, "RaceIn", id, 0)
check("both are in, one with a loaned pet", space:GetAttribute("RaceMany") == 2, space:GetAttribute("RaceMany"))
act(b, "RaceOut")
check("leaving before the start works", space:GetAttribute("RaceMany") == 1 and b:GetAttribute("RaceIn") == nil)
World.run(1)
act(b, "RaceIn", id, 0)
act(a, "RaceTurn", id, 2, 5)
local root = a.Character.HumanoidRootPart
local home = root.CFrame
while not a:GetAttribute("Racing") and now() < space:GetAttribute("RaceGo") + 1 do
	World.run(0.1)
end
check("the race takes both", a:GetAttribute("Racing") and b:GetAttribute("Racing") and root.Anchored)
act(a, "Start", 1)
check("no ride during the race", Runs.Live[a] == nil)
local coins, luck, eggs = pa.Coins, pa.Luck, #(pa.Eggs or {})
for _ = 1, 30 do
	send(a, "RaceTurn", id, 5, 9999)
	send(a, "RaceTurn", id, 0 / 0, 0 / 0)
	send(a, "RaceTurn", "x", 2, 3)
	send(a, "RaceTurn", id, 3.5, step() + 1)
end
while now() < space:GetAttribute("RaceGo") + 0.5 do
	World.run(0.1)
end
for turn = 1, 4 do
	World.run(1.2)
	act(a, "RaceTurn", id, if turn % 2 == 0 then 0 else 4, step() + 1)
end
World.run(3)
act(b, "RaceOut")
World.run(0.2)
check("leaving during the race sets the player free", b:GetAttribute("Racing") == nil and not b.Character.HumanoidRootPart.Anchored)
local poor = pb.Race.Points
local limit = 0
while a:GetAttribute("Racing") and limit < 90 do
	World.run(0.5)
	limit += 0.5
end
check("the race ends by itself", a:GetAttribute("Racing") == nil and not root.Anchored, limit)
check("the player never left the lobby spot", (root.CFrame.Position - home.Position).Magnitude < 1)
check("a real try is paid", pa.Race.Points > 0 and pa.Race.Points <= 5 and pa.Race.Runs == 1, pa.Race.Points)
check("the one who left gets nothing", pb.Race.Points == poor)
check("the race never pays plain coins", pa.Coins - coins <= World.server("Money").rate(a) * 100, pa.Coins - coins)
World.run(8)
check("the next race opens", space:GetAttribute("RaceId") ~= nil and space:GetAttribute("RaceId") ~= id, space:GetAttribute("RaceId"))
id = space:GetAttribute("RaceId")
act(a, "RaceIn", id, 1)
limit = 0
while not a:GetAttribute("Racing") and limit < 40 do
	World.run(0.2)
	limit += 0.2
end
check("the next race takes the player", a:GetAttribute("Racing") ~= nil, limit)
local before = pa.Race.Points
limit = 0
while a:GetAttribute("Racing") and limit < 90 do
	World.run(0.5)
	limit += 0.5
end
check("who only stands there gets no prize", pa.Race.Points == before, pa.Race.Points - before)
World.run(3)
id = space:GetAttribute("RaceId")
if id then
	act(a, "RaceIn", id, 1)
end
space:SetAttribute("EventCalls", "0,0,9999999999,0,1")
World.run(3)
check("the end clears everything", space:GetAttribute("RaceId") == nil and a:GetAttribute("RaceIn") == nil and a:GetAttribute("Racing") == nil)
call(400)
act(a, "RaceIn", space:GetAttribute("RaceId"), 1)
check("a new event takes entries", space:GetAttribute("RaceMany") == 1)
World.leave(a)
World.run(1)
check("a player who left is not counted", space:GetAttribute("RaceMany") == 0, space:GetAttribute("RaceMany"))
do
	local course = Rules.course(77)
	local turns = Rules.bot(77, 2, course, 1, 0.7)
	local whole = Rules.start(2, 1)
	Rules.run(whole, course, turns, 1500)
	local seen, safe, live = {}, Rules.start(2, 1), Rules.start(2, 1)
	local at = 1
	for now = 1, 1500 do
		while turns[at] and turns[at].Step + (at * 7) % 13 <= now do
			local old = turns[at].Step <= live.Step
			seen[at] = turns[at]
			if old then
				if turns[at].Step <= safe.Step then
					safe = Rules.start(2, 1)
				end
				live = table.clone(safe)
			end
			at += 1
		end
		Rules.run(safe, course, seen, now - 45)
		Rules.run(live, course, seen, now)
	end
	check("late turns end on the same spot everywhere", live.S == whole.S and live.U == whole.U and live.Done == whole.Done, string.format("%.3f %.3f", live.S, whole.S))
	check("a rider at full skill still needs a fair time", (whole.Done or 0) * Rules.Step > 30, (whole.Done or 0) * Rules.Step)
end
Suite.finish()
