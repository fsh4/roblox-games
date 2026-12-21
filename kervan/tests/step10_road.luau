-- v9 cloud test, the road loop: loot pacing by distance (few cheap things near the camp, more and richer
-- further on, chests rare early), wells at the oases, silver for every oasis, the sale at the city, needs that
-- hurt at zero, the day and night light, the tutorial flag, and the new top bar / notice / USE button UI.
-- Run: python3 tools/cloud.py run tests/step10_road.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end
local function info(s)
	table.insert(results, "INFO " .. s)
end

local Shared = ReplicatedStorage.Shared
local Items = require(Shared.Items)
local Journey = require(Shared.Journey)
local C = require(Shared.Config).CAMEL
local Services = ServerScriptService.Server.Services
local JS = require(Services.JourneyService)
local CS = require(Services.CamelService)
local CG = require(Services.CargoService)
local RS = require(Services.RoadService)
local DS = require(Services.DataService)

Workspace:SetAttribute("Mode", "Journey")
for _, name in { "WorldService", "DataService", "JourneyService", "CamelService", "CargoService", "RoadService" } do
	local ok, err = pcall(require(Services[name]).start)
	check(name .. " starts", ok, err)
end
CS.manual = true

-- pacing ------------------------------------------------------------------------------------------------------
local function rich(t)
	local r, all = 0, 0
	for id, w in t do
		local g = Items.BY_ID[id].group
		all += w
		if g == "Trade" or g == "Relic" then
			r += w
		end
	end
	return r / all
end
local early, late = CG.paced(CG.LOOT.House, 0.02), CG.paced(CG.LOOT.House, 0.95)
check("near the camp houses hold mostly survival things, far off more goods (v51 more food: >0.33)", rich(early) < 0.25 and rich(late) > 0.33, string.format("%.2f -> %.2f", rich(early), rich(late)))
check("a house near the camp holds at most one thing, far off up to four", CG.maxThings(0) == 1 and CG.maxThings(1) == 4)
local cE, cL = 0, 0
for k = 1, 1000 do
	local r = (k - 0.5) / 1000
	if CG.hasChest("House", 0.05, r) then
		cE += 1
	end
	if CG.hasChest("House", 0.95, r) then
		cL += 1
	end
end
check("chests: rare near the camp, common far off, always at the oases", cE < 160 and cL > 600 and CG.hasChest("WellOasis", 0, 0.99), cE .. " / " .. cL)

-- count what lies in the first and last fifth of the road over several seeds (plan only, no streaming)
local firstN, lastN, firstB, lastB = 0, 0, 0, 0
for seed = 1, 6 do
	local sp = Journey.spine(seed * 977)
	local plan = Journey.plan(sp, seed * 977)
	for _, p in plan.places do
		if p.tier == 1 and not p.backdrop then
			local f = p.s / sp.length
			local rng = Random.new(seed * 31 + p.s)
			local cap = CG.maxThings(f)
			local empty = (CG.EMPTY[p.kind] or 0.15) + CG.PACE.emptyEarly * (1 - f)
			local n = 0
			for _ = 1, 3 do
				if rng:NextNumber() >= empty and n < cap then
					n += 1
				end
			end
			if f < 0.2 then
				firstN += n
				firstB += 1
			elseif f > 0.8 then
				lastN += n
				lastB += 1
			end
		end
	end
end
local perFirst, perLast = firstN / math.max(firstB, 1), lastN / math.max(lastB, 1)
check("a building far down the road holds more than one near the camp", perLast > perFirst * 1.5, string.format("%.2f vs %.2f", perFirst, perLast))

-- the camp has few things now
local campN = 0
for _, m in Workspace.Loose:GetChildren() do
	local site = m:GetAttribute("Site")
	local plc = site and JS.state.plan.places[site]
	if plc and plc.kind == "StartCamp" and m.Name ~= "Chest" then
		campN += 1
	end
end
check("the camp holds only its 3 first finds (with the carpet for the tutorial)", campN == 3 and table.find(CG.CAMP, "Carpet") ~= nil, campN)

-- prices ------------------------------------------------------------------------------------------------------
check("prices: fixed things their value, trade goods inside their range", CG.price("Waterskin") == 5 and CG.price("Silk") >= 40 and CG.price("Silk", Random.new(3)) <= 90 and CG.price("GoldCup") == 250)

-- a stand-in player ---------------------------------------------------------------------------------------------
local start = JS.startCF(1)
local char = Instance.new("Model")
char.Name = "Tester"
local hrp = Instance.new("Part")
hrp.Name = "HumanoidRootPart"
hrp.Size = Vector3.new(2, 2, 1)
hrp.Anchored = true
hrp.Parent = char
local hum = Instance.new("Humanoid")
hum.Parent = char
char.PrimaryPart = hrp
char.Parent = Workspace
local attrs = { Thirst = 100 }
local fake = {
	Name = "Tester",
	DisplayName = "Tester",
	UserId = 1,
	Character = char,
	Parent = Players,
	SetAttribute = function(_, k, v)
		attrs[k] = v
	end,
	GetAttribute = function(_, k)
		return attrs[k]
	end,
}
local ride = CS.spawn("Ride", start * CFrame.new(40, 0, 0), nil).model
CG.registerCamel(ride, "Camel")
local ownedBy = CS.ownedBy
CS.ownedBy = function(pl)
	if pl == fake then
		return ride
	end
	return ownedBy(pl)
end
for _, id in { "Silk", "Waterskin", "GoldCup" } do
	CG.addToCamel(ride, id)
end
CG.add(fake, "Bag", "Dates")
local silver, n, best = CG.sellAll(fake, Random.new(7))
check("the city buys everything: camel, bag and arms", n == 4 and silver >= 5 + 2 + 250 + 40 and best == "GoldCup" and ride:GetAttribute("Cargo") == "" and attrs.Bag == "", silver .. " for " .. n)

-- wells -------------------------------------------------------------------------------------------------------
local kit = game:GetService("ServerStorage").JourneyKit.Region1
local wellsIn = {}
for _, nm in { "WellOasis", "MarketOasis", "MillOasis", "City" } do
	local m = kit:FindFirstChild(nm)
	local found = false
	for _, d in (m and m:GetDescendants() or {}) do
		if d.Name == "WellPoint" then
			found = true
		end
	end
	wellsIn[nm] = found
end
check("every oasis and the city has a well to drink from", wellsIn.WellOasis and wellsIn.MarketOasis and wellsIn.MillOasis and wellsIn.City)
local probe = kit.WellOasis:Clone()
probe:PivotTo(CFrame.new(0, -400, 0))
probe.Parent = Workspace
RS.wells(1, probe)
local prompt
for _, d in probe:GetDescendants() do
	if d:IsA("ProximityPrompt") and d.Name == "Drink" then
		prompt = d
	end
end
check("a well gets a Drink prompt", prompt ~= nil and prompt.Style == Enum.ProximityPromptStyle.Custom)
probe:Destroy()
attrs.Thirst = 20
RS.drink(fake)
check("drinking at a well fills your water", attrs.Thirst == 100)

-- oasis rewards and arrival -------------------------------------------------------------------------------------
local lm = JS.state.plan.landmarks[1]
check("reaching an oasis pays once", RS.reach(1, lm) and not RS.reach(1, lm) and RS.REWARD[lm.kind] ~= nil)
check("oasis rewards grow down the road", RS.REWARD.WellOasis < RS.REWARD.MarketOasis and RS.REWARD.MarketOasis < RS.REWARD.MillOasis)

-- day and night ----------------------------------------------------------------------------------------------
check("the run starts in the morning", math.abs(RS.hourAt(0) - RS.START_HOUR) < 0.01, RS.hourAt(0))
local h1 = RS.hourAt(RS.DAY - (RS.START_HOUR - 6) / 12 * RS.DAY + 1)
check("after the day comes the night (4 + 4 minutes)", RS.isNight(RS.hourAt(RS.DAY - (RS.START_HOUR - 6) / 12 * RS.DAY + RS.NIGHT / 2)) and h1 >= 18 and h1 < 18.2, h1)
RS.light(0.5)
local nightB = Lighting.Brightness
RS.light(12)
local dayB = Lighting.Brightness
local daySat = Lighting:FindFirstChild("ColorCorrection").Saturation
check("the night is darker and bluer than the day", nightB < dayB * 0.5 and Lighting.ClockTime == 12, nightB .. " / " .. dayB)
RS.light(16.5)
check("the afternoon turns golden", Lighting:FindFirstChild("ColorCorrection").Saturation > daySat)
RS.light(18.4)
local cc = Lighting:FindFirstChild("ColorCorrection")
check("sunset is red-orange and still lit", cc.TintColor.R > cc.TintColor.B and Lighting.Brightness > 1.5, Lighting.Brightness)

-- needs ------------------------------------------------------------------------------------------------------
check("out of water hurts", RS.HURT > 1.2)

-- profile ----------------------------------------------------------------------------------------------------
local prof = DS.defaultProfile()
check("profile keeps the tutorial flag and run stats", prof.Tutorial == false and prof.Stats.Runs == 0 and prof.Stats.BestKm == 0)
local old = DS.reconcile({ Silver = 5, Merit = 0, Settings = {}, Stats = { Joins = 2, PlayTime = 9 }, Supplies = {} })
check("old profiles get the new keys", old.Tutorial == false and old.Stats.Runs == 0 and old.Stats.Joins == 2)

-- UI -----------------------------------------------------------------------------------------------------------
local TopBar = require(Shared.Ui.TopBar)
local Hud = require(Shared.Ui.Hud)
local ActionButton = require(Shared.Ui.ActionButton)
-- v11: a small glass pill centred in the TopbarSafeInsets row (Roblox buttons are outside it), gear at its right end
local f = TopBar.frame(1670, 58, false)
check("PC: the route pill fits the row and leaves room for the gear", f.w == 400 and f.h <= 40 and f.y >= 0 and f.y <= 6 and f.y + f.h <= 58 and f.cx + f.w / 2 <= 1670 - f.gear - 10, f)
local fp = TopBar.frame(560, 54, true, 241, 844)
check("phone: the pill fits the free part of the row, a little left of the middle", fp.cx + 241 < 844 / 2 and fp.cx - fp.w / 2 >= 0 and fp.cx + fp.w / 2 <= 560 - fp.gear - 10 and fp.w >= 280 and fp.h <= 32 and fp.y + fp.h <= 54, string.format("%.0f..%.0f h%d", fp.cx - fp.w / 2, fp.cx + fp.w / 2, fp.h))
local gui = Instance.new("ScreenGui")
local okG, gear = pcall(TopBar.gear, gui, f)
check("settings button sits in the top row", okG and gear.Name == "SettingsButton" and gear.Position.X.Scale == 1)
local okN, holder = pcall(TopBar.banner, gui, { title = "Hello there, a very long notice title that used to be cut", text = "camel 1/12", kind = "camel" }, 1, true)
local card = okN and holder.Card
check("v25: a notice is a fixed one-line pill: colour dot, title and detail", okN and card:FindFirstChild("Dot") ~= nil and card.Line.RichText and string.find(card.Line.Text, "camel 1/12", 1, true) ~= nil and holder.AutomaticSize == Enum.AutomaticSize.None and holder.Size.Y.Offset == TopBar.NOTICE_H.touch)
check("v25: a repeat counts up in the same pill", string.find(TopBar.noticeText("Thirsty", nil, 3), "x3", 1, true) ~= nil)
local okS, stackBox = pcall(TopBar.stack, gui, 6, TopBar.noticeWidth(false))
check("v22: notices stack at the top middle", okS and stackBox.AnchorPoint.X == 0.5 and stackBox.Position.X.Scale == 0.5 and stackBox.Size.X.Offset >= 360)
local okO, obj = pcall(TopBar.tracker, gui, true)
local stepText = ""
if okO then
	TopBar.setTracker(obj, 2, 5, "Load the Carpet", "Walk into its gold ring")
	stepText = obj.step.Text
	TopBar.trackerDone(obj)
end
check("v48: the tutorial tracker sits at the top middle and ticks", okO and obj.card.AnchorPoint.X == 0.5 and obj.card.Position.X.Scale == 0.5 and obj.card.Position.Y.Offset <= 10 and stepText == "2/5" and obj.check.Visible and obj.title.Text == "Load the Carpet")
local tw, th = TopBar.trackerSize(true)
check("v48: on a phone the tracker is slim and fits a small screen", tw <= 320 and th <= 60 and tw == obj.card.Size.X.Offset)
local hudOk, hud = pcall(Hud.build, gui, { touch = true, journey = true })
if hudOk then
	Hud.placeTouch(hud, -94, -86, 110)
end
local function centre(b)
	return Vector2.new(b.Position.X.Offset, b.Position.Y.Offset)
end
local jump = Vector2.new(-94, -86)
check("phone buttons ring the jump button: RUN left, USE up-left, CALL above", hudOk and centre(hud.run).X < jump.X - 100 and math.abs(centre(hud.run).Y - jump.Y) < 1 and centre(hud.call).Y < jump.Y - 100 and centre(hud.use.button).X < jump.X and centre(hud.use.button).Y < jump.Y, hud)
if hudOk then
	local gap = (centre(hud.run) - centre(hud.use.button)).Magnitude - (hud.run.Size.X.Offset + hud.use.button.Size.X.Offset) / 2
	local gap2 = (centre(hud.call) - centre(hud.use.button)).Magnitude - (hud.call.Size.X.Offset + hud.use.button.Size.X.Offset) / 2
	check("phone buttons do not overlap", gap > 0 and gap2 > 0, string.format("%.1f %.1f", gap, gap2))
	ActionButton.fill(hud.use, "Waterskin")
	local okDrink = hud.use.button.Visible and hud.use.word.Text == "DRINK" and hud.use.icon.Image == require(Shared.Ui.Theme).IMG.water
	ActionButton.fill(hud.use, "Dates")
	local okEat = hud.use.word.Text == "EAT"
	ActionButton.fill(hud.use, "Rope")
	check("USE shows DRINK / EAT and hides for a rope", okDrink and okEat and not hud.use.button.Visible)
end
local pc = Hud.build(gui, { touch = false, journey = true })
check("PC gets the USE button too (F)", pc.use ~= nil and pc.use.button:FindFirstChild("Key") ~= nil)
check("a LOAD button (R) for putting what you hold on the camel, hidden until you stand by it", pc.load ~= nil and pc.load.button:FindFirstChild("Key") ~= nil and not pc.load.button.Visible)
check("the camel's one bar sits just above it", pc.camelNeeds ~= nil and pc.camelBars.Feed ~= nil and pc.camelBars.Water == nil and pc.camelNeeds.Position.Y.Offset < pc.temp.Position.Y.Offset)
check("a small temperature pill in the bottom-left corner", pc.temp ~= nil and pc.temp.Position.X.Scale == 0 and pc.temp.Position.X.Offset <= 24 and pc.temp.Size.Y.Offset <= 40)
local hb = pc.hotbar.root
local vitalsUp = -pc.needs.Position.Y.Offset
local hotbarTop = -hb.Position.Y.Offset + hb.Size.Y.Offset
check("vitals: one slim row right above the hotbar, what you hold above them", pc.needs.Size.Y.Offset <= 32 and vitalsUp >= hotbarTop + 4 and vitalsUp <= hotbarTop + 20 and -pc.hotbar.action.Position.Y.Offset >= pc.needs.Size.Y.Offset + 10, string.format("%d %d", vitalsUp, hotbarTop))
local fonts = 0
for _, d in gui:GetDescendants() do
	if d:IsA("TextLabel") and not string.find(d.FontFace.Family, "BuilderSans", 1, true) then
		fonts += 1
	end
end
check("every HUD text is Builder Sans", fonts == 0, fonts)
local T = require(Shared.Ui.Theme)
local missing = {}
for _, k in { "check", "info", "warn", "camel", "pin", "arrow", "close", "bag", "water", "food", "health", "silver", "merit", "gear", "chev" } do
	if type(T.IMG[k]) ~= "string" or not string.find(T.IMG[k], "^rbxassetid://%d+$") then
		table.insert(missing, k)
	end
end
check("every HUD icon has an image id", #missing == 0, table.concat(missing, ","))
local diamonds = 0
for _, d in gui:GetDescendants() do
	if d:IsA("GuiObject") and d.Rotation == 45 then
		diamonds += 1
	end
end
check("no rotated-square (diamond) shapes left in the HUD", diamonds == 0, diamonds)
gui:Destroy()
local client = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("Client")
for _, name in { "HudController", "NotifyController", "TutorialController", "NightGuideController", "CamelGuide", "CargoController", "SettingsController", "PoseController", "BirdController", "ClassTagController", "TipsController", "SoundController", "BinocularsController" } do
	local ok, err = pcall(require, client.Controllers[name])
	check("client module compiles: " .. name, ok, err)
end
do
	local okN, NG = pcall(require, client.Controllers.NightGuideController)
	check("v49: the night guide has four steps and knows the night hours", okN and #NG.STEPS == 4 and NG.isNight(21) and NG.isNight(3) and not NG.isNight(12) and not NG.isNight(18))
	local TC = require(client.Controllers.TutorialController)
	check("v49: the tutorial has five steps", #TC.STEPS == 5)
end
do
	local BC = require(client.Controllers.BirdController)
	local f = Instance.new("Folder")
	local v = BC.makeBird("Vulture", f, 1.5)
	local s = BC.makeBird("Sparrow", f)
	local wings = 0
	for _, pc in v.pieces do
		if pc.seg ~= "body" then
			wings += 1
		end
	end
	local ext = v.model:GetExtentsSize()
	check("birds: a vulture with two jointed wings, wider than a sparrow", wings >= 8 and v.span > s.span * 4 and #s.pieces >= 6, string.format("%d wing parts, span %.1f", wings, v.span))
	local solid = 0
	for _, d in f:GetDescendants() do
		if d:IsA("BasePart") and (d.CanCollide or d.CanQuery or not d.Anchored) then
			solid += 1
		end
	end
	check("birds never collide or block rays", solid == 0, solid)
	f:Destroy()
	_ = ext
end
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
check("Notify and Tutorial remotes exist", remotes and remotes:FindFirstChild("Notify") ~= nil and remotes:FindFirstChild("Tutorial") ~= nil)

-- needs and the sun ------------------------------------------------------------------------------------------
local Needs = require(Shared.Needs)
local Cargo = require(Shared.Cargo)
check("the sun: freezing before dawn, hottest after noon", math.abs(Needs.sunTemp(2) + 1) < 0.5 and math.abs(Needs.sunTemp(14) - 44) < 0.5, string.format("%.0f / %.0f", Needs.sunTemp(2), Needs.sunTemp(14)))
check("heat dries you out faster, the night air slower", Needs.heatFactor(44) > 1.5 and Needs.heatFactor(10) < 0.6)
local wWalk = Needs.rates(25)
local wRun = Needs.rates(25, true)
local wRide = Needs.rates(25, false, true)
check("running doubles water, riding saves some", math.abs(wRun / wWalk - 2) < 0.01 and wRide < wWalk)
check("full water lasts about 14 min walking at 25 C", math.abs(100 / wWalk / 60 - Needs.WATER_MIN / Needs.heatFactor(25)) < 0.01)
check("the cold hurts only under 8 C, more the colder it gets", Needs.coldHurt(10) == 0 and Needs.coldHurt(4) > 0 and Needs.coldHurt(-6) > Needs.coldHurt(4))
check("v38 the cold bites harder: a freezing night kills in under a minute and a half", 100 / Needs.coldHurt(-6) < 90 and Needs.coldHurt(6) >= 0.8, Needs.coldHurt(-6))
local fz = 0
for _ = 1, 20 do
	fz = Needs.frost(fz, true, 1)
end
local half = fz
for _ = 1, 20 do
	fz = Needs.frost(fz, false, 1)
end
check("v38 freezing turns you blue slowly, warmth brings you back", half > 0.4 and half < 0.6 and fz == 0, string.format("%.2f -> %.2f", half, fz))
check("the first nights are mild, the last ones freeze", Needs.temperature(2, nil, 0, false, Needs.chill(0)) > 8 and Needs.temperature(2, nil, 0, false, Needs.chill(1)) < 0, string.format("%.1f / %.1f", Needs.temperature(2, nil, 0, false, Needs.chill(0)), Needs.temperature(2, nil, 0, false, Needs.chill(1))))
check("half way the night already bites", Needs.temperature(2, nil, 0, false, Needs.chill(0.5)) < 8)
check("chill does not touch the day", Needs.temperature(14, nil, 0, false, Needs.chill(0)) == Needs.temperature(14))
check("food heals now: no hunger bar", Cargo.USE.DriedMeat.stat == "Health" and Cargo.USE.Dates.stat == "Health")
check("shade cools the noon heat, a heat wave adds to it", Needs.temperature(14, nil, 0, true) < 36 and Needs.temperature(14, "Heat", 1, false) > 50)
check("rain cools the air", Needs.temperature(14, "Rain", 1) < Needs.temperature(14))

-- weather -----------------------------------------------------------------------------------------------------
local Weather = require(Shared.Weather)
local WS = require(Services.WeatherService)
check("WeatherService starts", pcall(WS.start))
check("Weather remote exists", remotes and remotes:FindFirstChild("Weather") ~= nil)
local seen, nightSeen, repeats = {}, {}, 0
for k = 1, 400 do
	local r = (k - 0.5) / 400
	seen[Weather.pick(13, r, "Clear")] = true
	nightSeen[Weather.pick(23, r, "Clear")] = true
	if Weather.pick(13, r, "Sandstorm") == "Sandstorm" then
		repeats += 1
	end
end
check("by day: heat and sandstorms, all kinds possible", seen.Heat and seen.Sandstorm and seen.Clear and seen.Storm and seen.Rain)
check("no scorching heat at night", not nightSeen.Heat and nightSeen.Storm)
check("never the same bad weather twice in a row", repeats == 0, repeats)
check("weather ramps in and out over 12 s", Weather.level(0, 100) == 0 and Weather.level(6, 100) == 0.5 and Weather.level(50, 100) == 1 and Weather.level(100, 100) == 0)
check("the road starts clear for a while", WS.state.cur == "Clear" and Weather.FIRST_CLEAR >= 120)
WS.set("Sandstorm", 100)
WS.state.t = 50
WS.publish()
check("a sandstorm slows the camel and hides the road", Workspace:GetAttribute("Weather") == "Sandstorm" and Workspace:GetAttribute("WeatherSpeed") < 0.8 and Workspace:GetAttribute("StormLevel") == 1)
WS.set("Heat", 100)
WS.state.t = 50
WS.publish()
check("heat makes you thirsty faster", Workspace:GetAttribute("WeatherThirst") > 1.5 and Workspace:GetAttribute("StormLevel") == 0, Workspace:GetAttribute("WeatherThirst"))
WS.set("Clear", 40)
WS.step(15)
check("a warning comes 30 s before the next spell", WS.state.next ~= nil and Workspace:GetAttribute("WeatherNext") ~= "", WS.state.next)
WS.state.next = "Storm"
WS.step(26)
check("the spell starts when the clear sky ends", WS.state.cur == "Storm" and Workspace:GetAttribute("Weather") == "Storm")
local roof = Instance.new("Part")
roof.Anchored = true
roof.Size = Vector3.new(20, 1, 20)
roof.CFrame = CFrame.new(0, 520, 0)
roof.Parent = Workspace
local probeChar = Instance.new("Model")
probeChar.Parent = Workspace
local probe = Instance.new("Part")
probe.Anchored = true
probe.CFrame = CFrame.new(0, 500, 0)
probe.Parent = probeChar
check("a roof over your head is shelter", WS.sheltered(probe))
probe.CFrame = CFrame.new(60, 500, 0)
check("the open sky is not", not WS.sheltered(probe))
roof:Destroy()
probeChar:Destroy()
WS.set("Clear", 400)
local torch = Items.build("Torch", {})
local flame = torch:FindFirstChild("Flame", true)
check("a torch burns: light, fire and crackle on its flame", flame and flame:FindFirstChildOfClass("PointLight") and flame:FindFirstChildOfClass("Fire") and flame:FindFirstChildOfClass("Sound"))
local icon = Items.build("Torch", { icon = true })
check("a torch icon has no light", icon:FindFirstChildWhichIsA("PointLight", true) == nil)
torch:Destroy()
icon:Destroy()

-- the camel runs on one bar: food or water (v19) ----------------------------------------------------------------------
check("v39 the road is 60 km with oases at 12, 24, 36 and 48", Journey.REGION_LEN == 60 * Journey.KM and Journey.KM == 600 and #Journey.LANDMARKS == 4 and Journey.LANDMARKS[4].km == 48)
local f8 = Needs.camelDrain(8 * Journey.KM, Journey.KM, 1, 25)
check("a full bar lasts 8 km at a trot at 25 C", math.abs(f8 - 100) < 0.5, string.format("%.1f", f8))
local fg = Needs.camelDrain(1000, Journey.KM, Needs.gaitCost(C.GALLOP, C.WALK, C.GALLOP), 25)
local fw = Needs.camelDrain(1000, Journey.KM, Needs.gaitCost(C.WALK, C.WALK, C.GALLOP), 25)
check("galloping eats more per km than walking", fg > fw * 2, string.format("%.1f vs %.1f", fg, fw))
local wHot = Needs.camelDrain(1000, Journey.KM, 1, 44)
local wMild = Needs.camelDrain(1000, Journey.KM, 1, 25)
check("midday heat drains the camel faster", wHot > wMild * 1.2, string.format("%.1f vs %.1f", wHot, wMild))
check("60 km cannot be done on one bar", Needs.camelDrain(60 * Journey.KM, Journey.KM, 0.7, 25) > 200)
CS.setNeeds(ride, 100)
check("full bar: it can gallop", ride:GetAttribute("NeedSpeed") == C.GALLOP)
CS.setNeeds(ride, 20)
check("low bar: no gallop", ride:GetAttribute("NeedSpeed") == C.TROT)
CS.setNeeds(ride, 5)
check("almost empty: it only crawls", ride:GetAttribute("NeedSpeed") < C.WALK and ride:GetAttribute("NeedSpeed") > 0, ride:GetAttribute("NeedSpeed"))
CS.setNeeds(ride, 0)
check("empty: it lies down", ride:GetAttribute("NeedSpeed") == 0 and ride:GetAttribute("Down") == true)
char:PivotTo(ride.Root.CFrame * CFrame.new(5, 0, 0))
CS.setNeeds(ride, 30)
attrs.Bag = ""
CG.add(fake, "Bag", "Waterskin")
check("a waterskin from the bag fills the camel's one bar", CG.feedCamel(fake, "Bag", 1) and ride:GetAttribute("Feed") == 60 and attrs.Bag == "", ride:GetAttribute("Feed"))
CS.setNeeds(ride, 30)
CG.addToCamel(ride, "FeedSack")
local idx = table.find(string.split(ride:GetAttribute("Cargo"), ","), "FeedSack")
check("a feed sack carried on the camel feeds it", idx ~= nil and CG.feedCamel(fake, "Camel", idx) and ride:GetAttribute("Feed") == 75 and not string.find(ride:GetAttribute("Cargo") or "", "FeedSack"), ride:GetAttribute("Feed"))
CS.setNeeds(ride, 100)
CG.add(fake, "Bag", "Dates")
check("a full camel refuses food", not CG.feedCamel(fake, "Bag", 1) and attrs.Bag == "Dates")
local feedLoot = 0
for _, w in { CG.LOOT.House, CG.LOOT.MillOasis or {} } do
	feedLoot += (w.FeedSack or 0) + (w.DryGrass or 0)
end
check("houses and the mill oasis hold camel feed", feedLoot > 0, feedLoot)

CS.ownedBy = ownedBy
CS.manual = false
for _, r in results do
	print(r)
end
print(string.format("STEP10 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
