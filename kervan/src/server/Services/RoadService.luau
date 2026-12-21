-- v9, what keeps you going down the road (Dusty Trip: the far end pays): every oasis pays the caravan a little
-- silver and has a well to drink from; at the Blue Dome City everything you brought is sold. Water and food run
-- down, and at zero they hurt (so does the cold, 8c). A day and a night pass on the way (6 + 4 minutes; sleepers
-- in tents make the night run faster: S.scale, set by CampService). Messages go out as notices.
-- Also keeps the tutorial flag in the profile.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Journey = require(ReplicatedStorage.Shared.Journey)
local Items = require(ReplicatedStorage.Shared.Items)
local Needs = require(ReplicatedStorage.Shared.Needs)
local Progress = require(ReplicatedStorage.Shared.Progress)
local DataService = require(script.Parent.DataService)
local JourneyService = require(script.Parent.JourneyService)
local CargoService = require(script.Parent.CargoService)
local Metrics = require(script.Parent.Metrics)
local WorldService = require(script.Parent.WorldService)

local RoadService = {}

RoadService.REWARD = { WellOasis = 20, MarketOasis = 30, MillOasis = 45 }
RoadService.ARRIVE_BONUS = 50
RoadService.DAY, RoadService.NIGHT = 240, 240 -- seconds: a 4 minute day and a 4 minute night (players found the 6 minute day too long)
RoadService.START_HOUR = 7.5
RoadService.HURT = 3 -- health a second while out of water (and again for food)

local remotes
local reached = {} -- landmark index -> true
local sold = {} -- player -> true
local warned = {} -- player -> { Thirst = level }
local S = { clock = 0, night = nil, hurtT = 0 }
RoadService.state = S
RoadService.reached = reached

local function notify(player, kind, title, text, icon)
	if not remotes then
		return
	end
	if player then
		if typeof(player) == "Instance" and player.Parent then
			remotes.Notify:FireClient(player, kind, title, text, icon)
		end
	else
		remotes.Notify:FireAllClients(kind, title, text, icon)
	end
end
RoadService.notify = notify

-- landmarks and the city ----------------------------------------------------------------------------------

local function pay(player, silver)
	DataService.change(player, function(d)
		d.Silver += silver
	end)
	local d = DataService.get(player)
	Metrics.silver(player, silver, d and d.Silver or 0, Enum.AnalyticsEconomyTransactionType.Gameplay.Name, "Landmark")
	if RoadService.onPaid then
		RoadService.onPaid(player, silver)
	end
end

function RoadService.reach(i, lm)
	if reached[i] then
		return false
	end
	reached[i] = true
	local silver = RoadService.REWARD[lm.kind] or 20
	for _, p in Players:GetPlayers() do
		if not (RoadService.isDead and RoadService.isDead(p)) then
			pay(p, silver)
		end
	end
	if RoadService.onReach then
		RoadService.onReach(i, lm)
	end
	notify(nil, "announce", lm.name, string.format('<font color="#FFCC40">+%d silver</font>  ·  drink at the well', silver))
	return true
end

function RoadService.arrive()
	if S.arrivedDone then
		return
	end
	S.arrivedDone = true
	local rng = Random.new(Workspace:GetAttribute("JourneySeed") or 1)
	for _, p in Players:GetPlayers() do
		if not (RoadService.isDead and RoadService.isDead(p)) then
			RoadService.sell(p, rng)
		end
	end
	notify(nil, "announce", "THE GATE IS OPEN", "Welcome to the Blue Dome City. Everything you brought is sold.")
	if RoadService.onArrive then
		task.spawn(RoadService.onArrive)
	end
end

-- sell what one player brought; returns silver
function RoadService.sell(player, rng)
	if sold[player] then
		return 0
	end
	sold[player] = true
	local silver, n, best = CargoService.sellAll(player, rng)
	silver += RoadService.ARRIVE_BONUS
	pay(player, silver)
	if RoadService.onSold then
		RoadService.onSold(player, n, best)
	end
	local bestName = best and Items.BY_ID[best] and Items.BY_ID[best].name
	task.delay(4, function()
		if typeof(player) == "Instance" and player.Parent then
			notify(player, "silver", string.format("Sold %d things for %d silver", n, silver - RoadService.ARRIVE_BONUS), if bestName then "best: " .. bestName else string.format("+%d arrival bonus", RoadService.ARRIVE_BONUS), "silver")
		end
	end)
	return silver
end

-- wells -----------------------------------------------------------------------------------------------------

function RoadService.drink(player)
	player:SetAttribute("Thirst", 100)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		hum.Health = math.min(hum.MaxHealth, hum.Health + 10)
	end
	warned[player] = warned[player] or {}
	warned[player].Thirst = nil
end

function RoadService.wells(_, model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "WellPoint" then
			game:GetService("CollectionService"):AddTag(d, "Well")
			local pr = Instance.new("ProximityPrompt")
			pr.Name = "Drink"
			pr.ActionText = "Drink"
			pr.ObjectText = "Well"
			pr:SetAttribute("Short", "Drink")
			pr.KeyboardKeyCode = Enum.KeyCode.E
			pr.GamepadKeyCode = Enum.KeyCode.ButtonX
			pr.HoldDuration = 0.6
			pr.MaxActivationDistance = 10
			pr.RequiresLineOfSight = false
			pr.Style = Enum.ProximityPromptStyle.Custom
			pr.Parent = d
			pr.Triggered:Connect(RoadService.drink)
		end
	end
end

-- day and night ---------------------------------------------------------------------------------------------

-- hour of the day after t seconds: the day runs 6 -> 18 in DAY seconds, the night 18 -> 6 in NIGHT
function RoadService.hourAt(t)
	local cycle = RoadService.DAY + RoadService.NIGHT
	local start = (RoadService.START_HOUR - 6) / 12 * RoadService.DAY
	local x = (t + start) % cycle
	if x < RoadService.DAY then
		return 6 + 12 * x / RoadService.DAY
	end
	return (18 + 12 * (x - RoadService.DAY) / RoadService.NIGHT) % 24
end

function RoadService.isNight(h)
	return h >= 19 or h < 5.5
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

-- light keys: day (noon), gold (the warm hours), night (blue moonlight)
local KEYS = {
	day = { b = 2.3, amb = Color3.fromRGB(120, 106, 96), out = Color3.fromRGB(150, 134, 118), tint = Color3.fromRGB(255, 246, 232), sat = 0.1, con = 0.08, bri = -0.02, atmo = Color3.fromRGB(226, 208, 182), decay = Color3.fromRGB(206, 164, 116), haze = 1.1, cloud = Color3.fromRGB(250, 244, 234) },
	gold = { b = 2.6, amb = Color3.fromRGB(124, 96, 80), out = Color3.fromRGB(166, 126, 98), tint = Color3.fromRGB(255, 232, 204), sat = 0.18, con = 0.12, bri = 0.0, atmo = Color3.fromRGB(246, 206, 160), decay = Color3.fromRGB(222, 140, 84), haze = 1.3, cloud = Color3.fromRGB(255, 216, 176) },
	dusk = { b = 1.9, amb = Color3.fromRGB(116, 82, 70), out = Color3.fromRGB(150, 100, 82), tint = Color3.fromRGB(255, 216, 176), sat = 0.2, con = 0.14, bri = -0.01, atmo = Color3.fromRGB(232, 164, 112), decay = Color3.fromRGB(168, 92, 62), haze = 1.6, cloud = Color3.fromRGB(242, 168, 120) },
	night = { b = 0.6, amb = Color3.fromRGB(52, 60, 92), out = Color3.fromRGB(66, 78, 118), tint = Color3.fromRGB(190, 204, 250), sat = -0.08, con = 0.16, bri = -0.04, atmo = Color3.fromRGB(58, 68, 104), decay = Color3.fromRGB(24, 30, 60), haze = 1.4, cloud = Color3.fromRGB(56, 64, 92), dens = 0.36 },
}

-- weather on top of the hour (WeatherService): k = brightness factor, the rest pulled toward these at full strength
local BASE_DENSITY = 0.3
local WEATHER_LOOK = {
	Heat = { cover = 0.12, b = 1.12, tint = Color3.fromRGB(255, 232, 196), sat = 0.26, con = 0.2, atmo = Color3.fromRGB(255, 226, 180), decay = Color3.fromRGB(240, 170, 100), haze = 1.8, density = 0.36 },
	Sandstorm = { cover = 0.7, b = 0.62, tint = Color3.fromRGB(255, 214, 160), sat = -0.12, con = 0.05, atmo = Color3.fromRGB(214, 168, 108), decay = Color3.fromRGB(178, 118, 66), haze = 4, density = 0.8 },
	Storm = { cover = 0.9, b = 0.45, tint = Color3.fromRGB(190, 200, 226), sat = -0.25, con = 0.18, atmo = Color3.fromRGB(112, 116, 134), decay = Color3.fromRGB(64, 66, 86), haze = 1.6, density = 0.46 },
	Rain = { cover = 0.88, b = 0.5, tint = Color3.fromRGB(200, 212, 232), sat = -0.2, con = 0.1, atmo = Color3.fromRGB(130, 138, 156), decay = Color3.fromRGB(80, 86, 104), haze = 2, density = 0.52 },
}

-- 0..1 weights for the hour: noon is day, morning/evening gold, the night night
function RoadService.mix(h)
	if RoadService.isNight(h) then
		return "night", "night", 0
	end
	if h < 6.3 then
		return "night", "dusk", (h - 5.5) / 0.8
	end
	if h < 7.5 then
		return "dusk", "gold", (h - 6.3) / 1.2
	end
	if h < 10 then
		return "gold", "day", (h - 7.5) / 2.5
	end
	if h < 15 then
		return "day", "day", 0
	end
	if h < 17 then
		return "day", "gold", (h - 15) / 2
	end
	if h < 18.3 then
		return "gold", "dusk", (h - 17) / 1.3
	end
	return "dusk", "night", math.clamp((h - 18.3) / 0.7, 0, 1)
end

function RoadService.light(h)
	local a, b, t = RoadService.mix(h)
	local A, B = KEYS[a], KEYS[b]
	Lighting.ClockTime = h
	Lighting.Brightness = lerp(A.b, B.b, t)
	Lighting.Ambient = A.amb:Lerp(B.amb, t)
	Lighting.OutdoorAmbient = A.out:Lerp(B.out, t)
	local cc = Lighting:FindFirstChild("ColorCorrection")
	if cc then
		cc.TintColor = A.tint:Lerp(B.tint, t)
		cc.Saturation = lerp(A.sat, B.sat, t)
		cc.Contrast = lerp(A.con, B.con, t)
		cc.Brightness = lerp(A.bri, B.bri, t)
	end
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo then
		atmo.Color = A.atmo:Lerp(B.atmo, t)
		atmo.Decay = A.decay:Lerp(B.decay, t)
		atmo.Haze = lerp(A.haze, B.haze, t)
	end
	local wk = WEATHER_LOOK[Workspace:GetAttribute("Weather") or "Clear"]
	local lv = Workspace:GetAttribute("WeatherLevel") or 0
	if wk and lv > 0 then
		Lighting.Brightness *= lerp(1, wk.b, lv)
		if cc then
			cc.TintColor = cc.TintColor:Lerp(wk.tint, lv)
			cc.Saturation = lerp(cc.Saturation, wk.sat, lv)
			cc.Contrast = lerp(cc.Contrast, wk.con, lv)
		end
		if atmo then
			atmo.Color = atmo.Color:Lerp(wk.atmo, lv)
			atmo.Decay = atmo.Decay:Lerp(wk.decay, lv)
			atmo.Haze = lerp(atmo.Haze, wk.haze, lv)
		end
	end
	if atmo then
		local base = lerp(A.dens or BASE_DENSITY, B.dens or BASE_DENSITY, t)
		atmo.Density = lerp(base, if wk then wk.density else base, lv)
		atmo.StartDistance = WorldService.CLEAR * (1 - (if wk then lv else 0))
	end
	local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		clouds.Color = A.cloud:Lerp(B.cloud, t)
		local cover = if wk and lv > 0 then lerp(0.42, wk.cover or 0.42, lv) else 0.42
		clouds.Cover = cover
		clouds.Density = if wk and lv > 0 then lerp(0.55, 0.95, lv * (if (wk.cover or 0) > 0.7 then 1 else 0.3)) else 0.55
	end
	Workspace:SetAttribute("Hour", math.floor(h * 10) / 10)
end

-- needs -----------------------------------------------------------------------------------------------------

local LEVELS = { 25, 0 }
local NEED_TEXT = {
	Thirst = { "Thirsty", "drink water", "water" },
}

local function needs(dt)
	S.hurtT += dt
	local hurt = S.hurtT >= 1
	if hurt then
		S.hurtT -= 1
	end
	for _, p in Players:GetPlayers() do
		local w = warned[p] or {}
		warned[p] = w
		for stat, t in NEED_TEXT do
			local v = p:GetAttribute(stat) or 100
			for _, lv in LEVELS do
				if v <= lv and (w[stat] == nil or w[stat] > lv) then
					w[stat] = lv
					notify(p, if lv == 0 then "bad" else "warn", if lv == 0 then t[1] .. ": losing health" else t[1], t[2], t[3])
					break
				end
			end
			if v > 35 then
				w[stat] = nil
			end
			if hurt and v <= 0 then
				local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then
					p:SetAttribute("HurtBy", stat)
					hum:TakeDamage(RoadService.HURT)
				end
			end
		end
	end
end

-- step ------------------------------------------------------------------------------------------------------

function RoadService.step(dt)
	S.clock += dt * (S.scale or 1) * (S.adminScale or 1)
	local h = RoadService.hourAt(S.clock)
	S.lightT = (S.lightT or 0) - dt
	if S.lightT <= 0 then
		S.lightT = 0.3
		RoadService.light(h)
	end
	local night = RoadService.isNight(h)
	if S.night ~= nil and night ~= S.night then
		if not night and RoadService.onDawn then
			RoadService.onDawn()
		end
		-- v22: dusk and dawn get the big banner, numbered like a count of what you lived through
		if night then
			S.nights = (S.nights or 0) + 1
			Workspace:SetAttribute("Night", S.nights)
			Metrics.night(Players:GetPlayers())
			notify(nil, "announce", "NIGHT " .. S.nights, if (Workspace:GetAttribute("Chill") or 1) < 0.6 then "Stay in the light. Something is out there." else "A cold night. Make a fire, stay in the light.", "night")
		else
			local js = JourneyService.state
			local left = if js.length and js.length > 0 then math.max(0, js.length - js.progress) / 600 else 0
			notify(nil, "announce", "DAY " .. ((S.nights or 0) + 1), string.format("You made it. %.1f km to Blue Dome City.", left), "day")
		end
	end
	S.night = night
	local js = JourneyService.state
	local chill = Needs.chill(if js.length and js.length > 0 then js.progress / js.length else 0)
	if math.abs((Workspace:GetAttribute("Chill") or 0) - chill) > 0.01 then
		Workspace:SetAttribute("Chill", math.floor(chill * 100) / 100)
	end
	if js.plan then
		for i, lm in js.plan.landmarks do
			if not reached[i] and js.progress >= lm.s - 40 then
				RoadService.reach(i, lm)
			end
		end
		if js.arrived then
			RoadService.arrive()
		end
	end
	needs(dt)
end

-- v49 night guide: a traveller with no firewood gets one bundle, once a run. On a camel it goes onto the camel,
-- on foot into the bag (or at the feet when the bag is full). Returns where it went.
local woodGiven = {}
function RoadService.nightWood(player)
	if woodGiven[player] or not Config.isJourney() or (RoadService.isDead and RoadService.isDead(player)) then
		return nil
	end
	local CargoService = require(script.Parent.CargoService)
	local CamelService = require(script.Parent.CamelService)
	for _, kind in { "Bag", "Carry" } do
		if table.find(CargoService.holderOf(player, kind) or {}, "Firewood") then
			return nil
		end
	end
	local camel = CamelService.ownedBy(player)
	if camel and table.find(string.split(camel:GetAttribute("Cargo") or "", ","), "Firewood") then
		return nil
	end
	woodGiven[player] = true
	if camel and camel:GetAttribute("RiderId") == player.UserId and CargoService.addToCamel(camel, "Firewood") then
		return "Camel"
	end
	return CargoService.give(player, "Firewood")
end
RoadService.woodGiven = woodGiven

function RoadService.start()
	remotes = Net.server()
	remotes.Tutorial.OnServerEvent:Connect(function(player, action)
		if action == "nightwood" then
			RoadService.nightWood(player)
			return
		elseif action == "nightdone" then
			if player:GetAttribute("NightGuideDone") ~= true then
				DataService.change(player, function(d)
					d.NightGuide = true
				end)
				player:SetAttribute("NightGuideDone", true)
			end
			return
		end
		if (action == "done" or action == "skip") and player:GetAttribute("TutorialDone") ~= true then
			DataService.change(player, function(d)
				d.Tutorial = true
			end)
			player:SetAttribute("TutorialDone", true)
			if action == "done" then
				require(script.Parent.ProgressService).award(player, { "Apprentice" })
			end
		end
	end)
	local function tut(player)
		local d = DataService.get(player)
		local done = d ~= nil and d.Tutorial == true
		player:SetAttribute("TutorialDone", done)
		player:SetAttribute("NightGuideDone", d ~= nil and d.NightGuide == true)
		player:SetAttribute("DailyBonus", d ~= nil and (d.BonusDay or 0) < Progress.dayOf(os.time()))
		if not done and Config.isJourney() then
			-- a first journey starts a little thirsty, so the tutorial can teach drinking
			player:SetAttribute("Thirst", 70)
		end
	end
	DataService.Loaded:Connect(tut)
	for _, p in Players:GetPlayers() do
		if DataService.isLoaded(p) then
			tut(p)
		end
	end
	Players.PlayerRemoving:Connect(function(p)
		woodGiven[p] = nil
		sold[p] = nil
		warned[p] = nil
	end)
	if not Config.isJourney() then
		return
	end
	local prev = JourneyService.onSiteLoaded
	JourneyService.onSiteLoaded = function(i, model, place)
		if prev then
			prev(i, model, place)
		end
		RoadService.wells(i, model)
	end
	for i, m in JourneyService.state.sites do
		RoadService.wells(i, m)
	end
	RoadService.light(RoadService.hourAt(0))
	RunService.Heartbeat:Connect(function(dt)
		local ok, err = pcall(RoadService.step, dt)
		if not ok then
			warn("[Kervan] road step: " .. tostring(err))
		end
	end)
end

RoadService.Journey = Journey
return RoadService
