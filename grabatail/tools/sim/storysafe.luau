local World = require("./world")
local Suite = require("./suite")
local Random = require("./engine").Random
Suite.boot()
local check, send, state, row, act = Suite.check, Suite.send, Suite.state, Suite.row, Suite.act
local Runs = World.server("Runs")
local Worlds, Story, Rift, Animals, Herd = Suite.shared("Worlds"), Suite.shared("Story"), Suite.shared("Rift"), Suite.shared("Animals"), Suite.shared("Herd")

local function ready(id, name, best, rebirths)
	local player, log, profile = Suite.arrive(id, name)
	profile.Best, profile.Rebirths, profile.Trained, profile.Runs = best, rebirths, 9e13, 20
	return player, log, profile
end

local a, _, pa = ready(31, "Ada", Story.From + 5, 6)
act(a, "Start", Story.Index)
check("storybook always asks for its rebirth", Runs.Live[a] == nil)
act(a, "Start", Rift.Index)
local near = Runs.Live[a]
check("the rift ends at its gate", near ~= nil and near.Gate == Story.From, near and near.Gate)
send(a, "Page", 1, 2)
World.run(0.3)
check("no page before the zone", near.Read == 0 and next(near.Extra) == nil)

local b, lb, pb = ready(32, "Bo", Story.From + 5, 8)
act(b, "Start", Story.Index)
local run = Runs.Live[b]
check("storybook opens at rebirth 8", run ~= nil and run.Gate == nil)
send(b, "Page", 1, 1)
World.run(0.1)
check("a page far ahead is refused", run.Read == 0)
for _, bad in { { 0, 1 }, { -3, 1 }, { 1.5, 1 }, { 0 / 0, 1 }, { math.huge, 1 }, { "1", 1 }, { {}, 1 }, { 1, 3 }, { 1, "Gold" }, { 1 }, {} } do
	send(b, "Page", bad[1], bad[2])
end
World.run(0.2)
check("broken pages are refused", run.Read == 0 and lb.Call == nil)
local function go(to)
	for _ = 1, 400 do
		if run.S >= to then
			break
		end
		state(b, row(run.S + 20))
		World.run(0.1)
	end
end
go(Story.place(1) + 10)
send(b, "Page", 1, 2)
send(b, "Page", 1, 2)
send(b, "Page", 1, 1)
World.run(0.3)
check("one page pays once", run.Read == 1 and lb.n.Call == 1, run.Read)
local id, name = lb.Call[1], lb.Call[2]
check("star page calls a rare animal", Animals.ByName[name].Called ~= nil and Animals.ByName[name].World == "Story", name)
send(b, "Page", 9, 1)
World.run(0.2)
check("no jump to a later page", run.Read == 1)
World.run(1.5)
send(b, "Grab", id, run.S + 20, "Land", Story.Index, true)
World.run(0.3)
check("the called animal counts", run.Held.Name == name and run.Held.World == Story.Index, run.Held.Name)
send(b, "Grab", id + 1, run.S + 20, "Land", Story.Index, true)
World.run(0.3)
check("an animal nobody called is refused", run.Held.Name == name)
go(Story.place(2) + 10)
send(b, "Page", 2, 1)
World.run(0.2)
check("gold page is golden or better", lb.Call[3] > 1, lb.Call[3])
pb.Ends = Story.Sure
for page = 3, 5 do
	go(Story.place(page) + 10)
	send(b, "Page", page, 1)
	World.run(0.2)
end
check("the last page keeps its promise", lb.Call[2] == Story.Pet and pb.Ends == 0, lb.Call[2])
send(b, "Over")
World.run(0.2)
send(b, "Page", 6, 1)
World.run(0.2)
check("nothing after the fall", run.Read == 5)

act(b, "Home")
local rng = Random.new(7)
local count, all, looks = {}, 120000, { 0, 0 }
for index = 1, all do
	local side = index % 2 + 1
	local pet, variant = Story.call(rng, side, 1, 0, 1)
	count[pet] = (count[pet] or 0) + 1
	looks[side] += Animals.ByName[pet].Income * Animals.Variants[variant].Pay
end
for _, star in Story.Stars do
	check("share of " .. star.Pet, math.abs(count[star.Pet] / (all / 2) / star.Odds - 1) < 0.1, count[star.Pet])
end
check("the legend only on the last page", count[Story.Pet] == nil)
print("a gold page is worth", math.floor(looks[1] / all * 2), "a star page", math.floor(looks[2] / all * 2), "coins a second")
local last = 0
for _ = 1, 20000 do
	last += if Story.call(rng, 1, 5, 0, 1) == Story.Pet then 1 else 0
end
check("legend share on the last page", math.abs(last / 20000 / Story.Rare - 1) < 0.15, last)
local wild = {}
for k = 1, 3000 do
	local pet = Herd.pick(5, k, Story.Index, { Boost = 1 })
	wild[Animals.ByName[pet].World] = (wild[Animals.ByName[pet].World] or 0) + 1
	wild[pet] = (wild[pet] or 0) + 1
end
check("only storybook animals on its road", wild.Story == 3000)
check("called ones never roam", wild.MoonJester == nil and wild.Clockoo == nil and wild.Unwritten == nil)
Suite.finish()
