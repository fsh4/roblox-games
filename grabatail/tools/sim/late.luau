local process = require("@lune/process")
local World = require("./world")
local Engine = World.Engine
local delay = tonumber(process.args[1]) or 2
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(1.2)
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained, profile.Spare, profile.SpareAt = 20, 4000, 6000, 0, os.time()
local ctx = World.client(p)
World.run(3)
local Run, Modal, Chance = World.module(ctx, "Run"), World.module(ctx, "UI.Modal"), World.module(ctx, "UI.Chance")
World.within(ctx, function() Run.begin(1) end)
World.run(60, 30, function()
	local sim = Run.now()
	if sim and Run.State == "Run" then
		if sim.Phase == "Aim" then sim:tap() end
		sim.Grip = sim.Max
		return sim.S < 1500
	end
	return nil
end)
local sim = Run.now()
sim.Grip = 0
World.run(12, 30, function()
	sim = Run.now()
	if sim.Phase ~= "Over" then sim.Grip = 0 end
	return Modal.Current == nil
end)
print("asked", Modal.Current and Modal.Current.Root.Name, "phase", sim.Phase, "Top", sim.Top)
World.run(0.5)
local id = 3750318979
World.within(ctx, function() end)
for _, item in p.PlayerGui:GetDescendants() do
	if item.Name == "Yes" and item.ClassName == "TextButton" then
		for _, row in table.clone(Engine.signal(item, "Activated").list) do
			if row.ctx == ctx then Engine.in_(ctx, row.fn) end
		end
	end
end
World.run(2)
local market = World.game:GetService("MarketplaceService")
World.within(ctx, function()
	for _, row in table.clone(Engine.signal(market, "PromptProductPurchaseFinished").list) do
		if row.ctx == ctx then row.fn(1, id, true) end
	end
end)
print("bought; modal", Modal.Current, "state", Run.State)
local t = 0
World.run(delay, 30, function() t += 1/30 return nil end)
print("receipt after", delay, "state", Run.State, "live run on server", World.server("Runs").Live[p] ~= nil)
local coins = profile.Coins
World.within(World.serverContext, function()
	local fn = market.ProcessReceipt
	Engine.in_(World.serverContext, function()
		print("receipt:", tostring(fn({ PlayerId = 1, ProductId = id, PurchaseId = "x1", CurrencySpent = 19 })))
	end)
end)
World.run(3)
sim = Run.now()
print("after: state", Run.State, "phase", sim and sim.Phase, "coins from receipt", profile.Coins - coins)
print("problems", World.problems())
