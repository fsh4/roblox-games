local Engine = require("./engine")
local World = require("./world")
local Suite = require("./suite")
Suite.boot()
local check, send, state, row, act = Suite.check, Suite.send, Suite.state, Suite.row, Suite.act
local a, la, pa = Suite.arrive(61, "Ada")
World.run(6)
local function dash()
	la.Result, la.Toast = nil, nil
	act(a, "Start", 1)
	World.run(3.2)
	state(a, row(60))
	World.run(0.2)
	send(a, "End", 60, 0, "Fall", {})
	World.run(0.4)
	local list = la.Result and la.Result[1].List or {}
	act(a, "Home")
	World.run(1)
	return list
end
local first = dash()
check("the first ride gives a crate", #first == 1, #first)
check("the first crate is special", #first == 1 and first[1].Pet.Variant >= 2, #first == 1 and first[1].Pet.Variant)
local got = 1
for _ = 1, 5 do
	World.run(6)
	got += #dash()
end
check("six short rides give six crates", got == 6, got)
local dry, told = 0, 0
for _ = 1, 18 do
	local list = dash()
	if #list == 0 then
		dry += 1
		if la.Toast and string.find(tostring(la.Toast[1]), "crate") then
			told += 1
		end
	end
end
check("a farmer runs dry", dry > 0, dry)
check("and is told why", told == dry, told .. " of " .. dry)
World.run(12)
local seed = la.Offer[1][1].Seed
dash()
World.run(12)
la.Result = nil
act(a, "Start", 1, seed)
World.run(3.2)
state(a, row(60))
World.run(0.2)
send(a, "End", 60, 0, "Fall", {})
World.run(0.4)
check("a used herd never comes back", la.Result ~= nil and la.Result[1].Seed ~= seed)
act(a, "Home")
World.run(1)
local kid = Suite.arrive(62, "Kid")
local lobby = World.client(kid)
local Crate, Store = World.module(lobby, "Crate"), World.module(lobby, "Store")
World.run(8, 30, function()
	return Store.Profile == nil
end)
local Run, Runs = World.module(lobby, "Run"), World.server("Runs")
World.within(lobby, function()
	Run.begin(1, true)
end)
World.run(0.6)
World.within(World.serverContext, function()
	Runs.offer(kid)
end)
local arrived = false
World.run(3, 60, function()
	local sim = Run.now()
	return not (sim and sim.Phase == "Aim" and sim.T > 1.2 and math.abs(sim.Swing) < 0.3)
end)
World.key(lobby, "Space", true)
World.run(60, 30, function()
	local sim = Run.now()
	if sim and Run.State == "Run" and sim.Phase ~= "Over" then
		sim.Grip = if sim.S > 90 then 0 else sim.Max
	end
	arrived = arrived or Run.State == "Result"
	return not arrived
end)
check("new animals while aiming never lose the crate", arrived, Run.State)
World.run(30, 30, function()
	return not Crate.On
end)
check("and the crate opens", Crate.On)
World.run(90, 30, function()
	if Run.State == "Result" and not Crate.busy() then
		World.within(lobby, Run.home)
	end
	return Run.State ~= "Hub"
end)
check("the kid is home again", Run.State == "Hub", Run.State)
World.run(12)
World.within(World.serverContext, function()
	Runs.begin(kid, 1, nil)
end)
World.run(3.5)
Suite.state(kid, row(60))
World.run(0.2)
Suite.send(kid, "End", 60, 0, "Fall", {})
World.run(30, 30, function()
	return not Crate.On
end)
check("a crate that lands late still opens", Crate.On, Run.State)
World.within(lobby, Crate.clear)
local cheap = { Pet = { Id = 5, Name = "Pig", Variant = 1, Size = 1, Odds = 3 }, How = "Pen", Sold = 0 }
World.within(lobby, function()
	Store.patch({ Crates = 4, Income = 1e9, Max = 5e6 })
	check("a rookie sees every crate", #Crate.sift({ cheap, cheap }) == 2)
	Store.patch({ Crates = 400 })
	Store.Profile.Set.Show = 1
	check("a veteran skips the plain ones", #Crate.sift({ cheap, cheap }) == 0)
end)
Suite.finish()
