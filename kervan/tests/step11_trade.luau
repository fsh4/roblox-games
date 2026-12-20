-- v16 cloud test: oasis traders (prices, glut, selling from arms / bag / a camel that stands near, buying into
-- the right place, refusals), the camel call that never teleports, a camel that lies down when its bars run out
-- and gets up when fed, and the feed and water promised in the next houses.
-- Run: python3 tools/cloud.py run tests/step11_trade.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Shared = ReplicatedStorage.Shared
local Trade = require(Shared.Trade)
local Needs = require(Shared.Needs)
local Config = require(Shared.Config)
local C = Config.CAMEL
local Services = ServerScriptService.Server.Services
local JS = require(Services.JourneyService)
local CS = require(Services.CamelService)
local CG = require(Services.CargoService)
local TS = require(Services.TradeService)
local RS = require(Services.RoadService)

Workspace:SetAttribute("Mode", "Journey")
for _, name in { "WorldService", "DataService", "JourneyService", "CamelService", "CargoService", "TradeService", "RoadService" } do
	local ok, err = pcall(require(Services[name]).start)
	check(name .. " starts", ok, err)
end
CS.manual = true

-- prices -----------------------------------------------------------------------------------------------------
check("the bazaar pays 75% of the city price", Trade.sellPrice("Silk", "MarketOasis", 0) == math.floor(65 * 0.75 + 0.5), Trade.sellPrice("Silk", "MarketOasis", 0))
check("the well oasis pays least, the city most", Trade.sellPrice("Silk", "WellOasis", 0) < Trade.sellPrice("Silk", "MillOasis", 0) and Trade.sellPrice("Silk", "MarketOasis", 0) < CG.price("Silk"))
check("each one already sold makes the next cheaper", Trade.sellPrice("Lapis", "MarketOasis", 3) < Trade.sellPrice("Lapis", "MarketOasis", 0))
check("nothing sells for less than 1", Trade.sellPrice("DryGrass", "WellOasis", 30) == 1)
check("the mill sells feed cheapest", Trade.buyPrice("FeedSack", "MillOasis") < Trade.buyPrice("FeedSack", "MarketOasis"), Trade.buyPrice("FeedSack", "MillOasis"))
check("traders sell camel feed and water", Trade.buyPrice("FeedSack", "WellOasis") ~= nil and Trade.buyPrice("Waterskin", "WellOasis") ~= nil and Trade.buyPrice("Silk", "WellOasis") == nil)
check("goods are trade goods and relics only", Trade.isGoods("Silk") and Trade.isGoods("GoldCup") and not Trade.isGoods("FeedSack"))

-- the kit has a trader at every oasis ---------------------------------------------------------------------------
local kit = game:GetService("ServerStorage").JourneyKit.Region1
local points = {}
for _, nm in { "WellOasis", "MarketOasis", "MillOasis" } do
	local m = kit:FindFirstChild(nm)
	for _, d in (m and m:GetDescendants() or {}) do
		if d.Name == "TraderPoint" and d:GetAttribute("Trader") == nm then
			points[nm] = d
		end
	end
end
check("a trader point at the well, bazaar and mill oasis", points.WellOasis ~= nil and points.MarketOasis ~= nil and points.MillOasis ~= nil)

-- a trader in the world ----------------------------------------------------------------------------------------
local start = JS.startCF(1)
local spot = Instance.new("Part")
spot.Name = "TraderPoint"
spot.Anchored = true
spot.CanCollide = false
spot.Transparency = 1
spot.Size = Vector3.new(1, 1, 1)
spot.CFrame = start * CFrame.new(-60, 0, 0)
spot:SetAttribute("Trader", "MarketOasis")
spot.Parent = Workspace
local trader = TS.spawnTrader(spot)
check("a trader stands at the point with a Trade prompt", trader ~= nil and trader:FindFirstChild("Trade", true) ~= nil and TS.traders[trader] == "MarketOasis")

local char = Instance.new("Model")
char.Name = "Trader Tester"
local hrp = Instance.new("Part")
hrp.Name = "HumanoidRootPart"
hrp.Size = Vector3.new(2, 2, 1)
hrp.Anchored = true
hrp.Parent = char
Instance.new("Humanoid").Parent = char
char.PrimaryPart = hrp
char.Parent = Workspace
local attrs = { Silver = 0, Thirst = 100 }
local fake = {
	Name = "TradeTester",
	DisplayName = "TradeTester",
	UserId = 2,
	Character = char,
	Parent = Players,
	SetAttribute = function(_, k, v)
		attrs[k] = v
	end,
	GetAttribute = function(_, k)
		return attrs[k]
	end,
}
local ride = CS.spawn("Ride", start * CFrame.new(-40, 0, 30), fake).model
CG.registerCamel(ride, "Camel")
local ownedBy = CS.ownedBy
CS.ownedBy = function(pl)
	if pl == fake then
		return ride
	end
	return ownedBy(pl)
end
local tpos = trader and trader.HumanoidRootPart.Position or spot.Position
local function at(p)
	char:PivotTo(CFrame.new(p))
end

if trader then
	at(tpos + Vector3.new(60, 0, 0))
	CG.add(fake, "Bag", "Spice")
	check("too far from the trader: no sale", not TS.sell(fake, trader, "Bag", 1) and attrs.Bag == "Spice")
	at(tpos + Vector3.new(0, 0, -6))
	local p0 = Trade.sellPrice("Spice", "MarketOasis", TS.soldAt.MarketOasis and TS.soldAt.MarketOasis.Spice or 0)
	local ok, id, price = TS.sell(fake, trader, "Bag", 1)
	check("sell from the bag: silver in, the thing gone", ok and id == "Spice" and price == p0 and attrs.Silver == p0 and attrs.Bag == "", attrs.Silver)
	check("a second spice is cheaper here now", Trade.sellPrice("Spice", "MarketOasis", TS.soldAt.MarketOasis.Spice) < p0)
	-- v49: the camel's load counts wherever the camel is
	ride:PivotTo(CFrame.new(tpos + Vector3.new(200, 3, 0)))
	CG.addToCamel(ride, "Silk")
	CG.addToCamel(ride, "FeedSack")
	local st = TS.state(fake, "MarketOasis", trader)
	local camelRows = 0
	for _, e in st.sell do
		if e.from == "Camel" then
			camelRows += 1
		end
	end
	check("v49: a camel far away: its load is still for sale", camelRows == 2 and st.camel == true, camelRows)
	ride:PivotTo(CFrame.new(tpos + Vector3.new(10, 3, -10)))
	st = TS.state(fake, "MarketOasis", trader)
	camelRows = 0
	for _, e in st.sell do
		if e.from == "Camel" then
			camelRows += 1
		end
	end
	check("the camel beside you: its load is listed too", camelRows == 2 and st.camel and #st.buy == #Trade.BUY, camelRows)
	CG.add(fake, "Bag", "Dates")
	local before = attrs.Silver
	local okAll, total, n = TS.sellGoods(fake, trader)
	check("SELL ALL GOODS sells the silk, keeps the feed and dates", okAll and n == 1 and attrs.Silver == before + total and ride:GetAttribute("Cargo") == "FeedSack" and attrs.Bag == "Dates", ride:GetAttribute("Cargo"))
	-- buying
	attrs.Silver = 5
	attrs.Bag = ""
	CG.takeAt(fake, "Bag", 1)
	check("not enough silver: no sale, nothing given", not TS.buy(fake, trader, "FeedSack") and attrs.Silver == 5)
	attrs.Silver = 100
	local okB, where, cost = TS.buy(fake, trader, "Waterskin")
	check("a waterskin goes into the bag", okB and where == "Bag" and attrs.Silver == 100 - cost and string.find(attrs.Bag or "", "Waterskin") ~= nil, where)
	local okC, whereC = TS.buy(fake, trader, "WaterBarrel")
	check("a barrel goes into your arms", okC and whereC == "Carry" and attrs.Carry == "WaterBarrel", whereC)
	local okD, whereD = TS.buy(fake, trader, "WaterBarrel")
	check("arms full: the barrel goes onto the camel beside you", okD and whereD == "Camel" and string.find(ride:GetAttribute("Cargo") or "", "WaterBarrel") ~= nil, whereD)
	ride:PivotTo(CFrame.new(tpos + Vector3.new(300, 3, 0)))
	local okE, whereE = TS.buy(fake, trader, "WaterBarrel")
	check("v49: arms full, camel far away: what you buy still goes onto the camel", okE and whereE == "Camel", whereE)
	check("the trader does not sell silk", not TS.buy(fake, trader, "Silk"))
end

-- the camel call never teleports ---------------------------------------------------------------------------------
at(start.Position + Vector3.new(0, 3, 0))
ride:PivotTo(CFrame.new(start.Position + Vector3.new(300, 3, 0)))
local before = ride.Root.Position
CS.setNeeds(ride, 100)
local okW = CS.whistle(fake)
check("calling a camel 300 studs away: it comes, it does not jump", okW and (ride.Root.Position - before).Magnitude < 1)
task.wait(Config.WHISTLE_COOLDOWN + 0.1)
ride:PivotTo(CFrame.new(start.Position + Vector3.new(C.WHISTLE_RANGE + 80, 3, 0)))
check("too far to hear: the call is refused", not CS.whistle(fake))
check("no teleport setting is left", C.WHISTLE_TELEPORT == nil and C.WHISTLE_RANGE >= 300)

-- a camel lies down at zero and gets up when fed ------------------------------------------------------------------
ride:PivotTo(CFrame.new(start.Position + Vector3.new(8, 3, 0)))
CS.setNeeds(ride, 0)
check("empty bar: the camel lies down and will not move", ride:GetAttribute("Down") == true and ride:GetAttribute("NeedSpeed") == 0)
task.wait(Config.WHISTLE_COOLDOWN + 0.1)
check("a camel that is down does not answer the call", not CS.whistle(fake))
CS.setNeeds(ride, 8)
check("a little feed is not enough to get up", ride:GetAttribute("Down") == true, ride:GetAttribute("Feed"))
CS.setNeeds(ride, 53)
check("fed past 15: it gets up", ride:GetAttribute("Down") == false and ride:GetAttribute("NeedSpeed") == C.GALLOP)
check("nearly empty: it only crawls", Needs.camelCap(5) == "crawl" and Needs.camelCap(0) == "down" and Needs.camelCap(12, true) == "down" and Needs.camelCap(12, false) == "trot")

-- feed and water promised in the next houses ----------------------------------------------------------------------
local sites = CG.promise("Feed", start.Position, 2)
local okP = #sites == 2
for _, i in sites do
	local p = JS.state.plan.places[i]
	okP = okP and not p.backdrop
end
check("a camel running low: the next two houses down the road promise feed", okP, #sites)
local sites2 = CG.promise("Feed", start.Position, 2)
check("asking twice does not double it", sites2[1] == sites[1])

-- the trader window --------------------------------------------------------------------------------------------------
local TradePanel = require(Shared.Ui.TradePanel)
local gui = Instance.new("ScreenGui")
local okUi, refs = pcall(TradePanel.build, gui, false)
check("the trader window builds", okUi and refs.panel ~= nil and #refs.rows == TradePanel.ROWS, refs)
if okUi then
	local fakeState = { title = "Bazaar Trader", silver = 12, camel = true, sell = { { from = "Camel", index = 1, id = "Silk", price = 49 }, { from = "Bag", index = 1, id = "Dates", price = 2 } }, buy = { { id = "FeedSack", price = 11 }, { id = "WaterBarrel", price = 24 } } }
	local ok1, shown = pcall(TradePanel.fill, refs, fakeState, "sell", function(id)
		return id
	end, function() end, 49)
	check("SELL lists both things and the sell-all total", ok1 and #shown == 2 and refs.rows[1].frame.Visible and not refs.rows[3].frame.Visible and refs.allLabel.Text == "SELL ALL GOODS  49" and refs.rows[1].from.Text == "on your camel", shown)
	local ok2, shownB = pcall(TradePanel.fill, refs, fakeState, "buy", function(id)
		return id
	end, function() end, 0)
	check("BUY marks what you cannot afford", ok2 and #shownB == 2 and refs.rows[1].actLabel.Text == "BUY" and refs.rows[2].actLabel.Text == "NEED" and not refs.all.Visible, shownB)
	local ok3, _, pick = pcall(TradePanel.fill, refs, fakeState, "buy", function(id)
		return id
	end, function() end, 0, 2)
	local c = refs.card
	check("the card tells what the chosen thing does", ok3 and pick == 2 and c.frame.Visible and c.name.Text == "WaterBarrel" and c.tagText.Text == "WATER" and c.you.Text ~= "" and c.camel.Text ~= "" and c.actLabel.Text == "NOT ENOUGH", { ok3, pick, c.you.Text, c.camel.Text, c.actLabel.Text })
	local ok4, _, pick4 = pcall(TradePanel.fill, refs, fakeState, "sell", function(id)
		return id
	end, function() end, 49, 9)
	check("a chosen row past the end falls back in range", ok4 and pick4 == 2 and c.actLabel.Text == "SELL" and refs.rows[1].tagText.Text == "GOODS", pick4)
	TradePanel.receipt(refs, "Sold Silk  +49 silver", true)
	check("the receipt line shows what happened", c.receipt.Text == "Sold Silk  +49 silver")
end
gui:Destroy()

-- stamina and the day -------------------------------------------------------------------------------------------------
check("running lasts 7 s and takes 9 s to refill: you need the camel", Config.RUN_DRAIN_TIME == 7 and Config.REGEN_TIME == 9)
check("an 8 minute cycle: 4 of light, 4 of night", RS.DAY == 240 and RS.NIGHT == 240)

-- cleanup
CS.ownedBy = ownedBy
CS.manual = false
if trader then
	trader:Destroy()
end
spot:Destroy()
char:Destroy()
for _, r in results do
	print(r)
end
print(string.format("STEP11 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
