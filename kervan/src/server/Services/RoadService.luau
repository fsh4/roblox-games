-- v9, what keeps you going down the road (Dusty Trip: the far end pays): every oasis pays the caravan a little
-- silver and has a well to drink from; at the Blue Dome City everything you brought is sold. Water and food run
-- down, and at zero they hurt. A day and a night pass on the way (8 + 4 minutes). Messages go out as notices.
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
local DataService = require(script.Parent.DataService)
local JourneyService = require(script.Parent.JourneyService)
local CargoService = require(script.Parent.CargoService)

local RoadService = {}

RoadService.REWARD = { WellOasis = 20, MarketOasis = 30, MillOasis = 45 }
RoadService.ARRIVE_BONUS = 50
RoadService.DAY, RoadService.NIGHT = 480, 240 -- seconds
RoadService.START_HOUR = 7.5
RoadService.HURT = 3 -- health a second while out of water (and again for food)

local remotes
local reached = {} -- landmark index -> true
local sold = {} -- player -> true
local warned = {} -- player -> { Thirst = level, Hunger = level }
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

local function pay(player, silver, merit)
	DataService.change(player, function(d)
		d.Silver += silver
		d.Merit += merit or 0
	end)
end

function RoadService.reach(i, lm)
	if reached[i] then
		return false
	end
	reached[i] = true
	local silver = RoadService.REWARD[lm.kind] or 20
	for _, p in Players:GetPlayers() do
		pay(p, silver, 1)
	end
	notify(nil, "announce", lm.name, string.format('<font color="#F6D27A">+%d silver</font>  ·  drink at the well', silver))
	return true
end

function RoadService.arrive()
	if S.arrivedDone then
		return
	end
	S.arrivedDone = true
	local rng = Random.new(Workspace:GetAttribute("JourneySeed") or 1)
	for _, p in Players:GetPlayers() do
		RoadService.sell(p, rng)
	end
	notify(nil, "announce", "BLUE DOME CITY", "The caravan made it. Everything you brought is sold.")
end

-- sell what one player brought; returns silver
function RoadService.sell(player, rng)
	if sold[player] then
		return 0
	end
	sold[player] = true
	local silver, n, best = CargoService.sellAll(player, rng)
	silver += RoadService.ARRIVE_BONUS
	pay(player, silver, 5)
	DataService.change(player, function(d)
		d.Stats.Runs = (d.Stats.Runs or 0) + 1
		d.Stats.Delivered = (d.Stats.Delivered or 0) + n
		d.Stats.BestKm = math.max(d.Stats.BestKm or 0, 20)
	end)
	local bestName = best and Items.BY_ID[best] and Items.BY_ID[best].name
	task.delay(4, function()
		if typeof(player) == "Instance" and player.Parent then
			notify(player, "silver", string.format("Sold %d things for %d silver", n, silver - RoadService.ARRIVE_BONUS), string.format("+%d for getting here%s", RoadService.ARRIVE_BONUS, if bestName then "  ·  best: " .. bestName else ""), "silver")
		end
	end)
	return silver
end

-- wells -----------------------------------------------------------------------------------------------------

function RoadService.drink(player)
	local before = player:GetAttribute("Thirst") or 100
	player:SetAttribute("Thirst", 100)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		hum.Health = math.min(hum.MaxHealth, hum.Health + 10)
	end
	warned[player] = warned[player] or {}
	warned[player].Thirst = nil
	notify(player, "water", "Fresh water", if before < 100 then string.format("Water %d -> 100", before) else "You drink your fill", "water")
end

function RoadService.wells(_, model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "WellPoint" then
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
	day = { b = 2.6, amb = Color3.fromRGB(118, 100, 92), out = Color3.fromRGB(150, 132, 118), tint = Color3.fromRGB(255, 246, 234), sat = 0.12, con = 0.12, bri = 0.0, atmo = Color3.fromRGB(236, 224, 204), decay = Color3.fromRGB(214, 170, 120), haze = 0.4 },
	gold = { b = 3, amb = Color3.fromRGB(116, 88, 78), out = Color3.fromRGB(158, 120, 100), tint = Color3.fromRGB(255, 236, 214), sat = 0.24, con = 0.16, bri = 0.02, atmo = Color3.fromRGB(255, 214, 176), decay = Color3.fromRGB(232, 140, 92), haze = 0.6 },
	night = { b = 0.6, amb = Color3.fromRGB(70, 80, 118), out = Color3.fromRGB(92, 104, 150), tint = Color3.fromRGB(200, 214, 255), sat = 0.0, con = 0.1, bri = -0.03, atmo = Color3.fromRGB(86, 98, 140), decay = Color3.fromRGB(40, 48, 84), haze = 0.3 },
}

-- 0..1 weights for the hour: noon is day, morning/evening gold, the night night
function RoadService.mix(h)
	if RoadService.isNight(h) then
		return "night", "night", 0
	end
	if h < 7 then
		return "night", "gold", (h - 5.5) / 1.5
	end
	if h < 10 then
		return "gold", "day", (h - 7) / 3
	end
	if h < 15 then
		return "day", "day", 0
	end
	if h < 17.5 then
		return "day", "gold", (h - 15) / 2.5
	end
	return "gold", "night", (h - 17.5) / 1.5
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
	Workspace:SetAttribute("Hour", math.floor(h * 10) / 10)
end

-- needs -----------------------------------------------------------------------------------------------------

local LEVELS = { 30, 10, 0 }
local NEED_TEXT = {
	Thirst = { "Thirsty", "Drink from a waterskin or a well", "water" },
	Hunger = { "Hungry", "Eat dates, meat or cheese", "food" },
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
					notify(p, "warn", if lv == 0 then t[1] .. "! You are losing health" else string.format("%s (%d)", t[1], v), t[2], t[3])
					break
				end
			end
			if v > 35 then
				w[stat] = nil
			end
			if hurt and v <= 0 then
				local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then
					hum:TakeDamage(RoadService.HURT)
				end
			end
		end
	end
end

-- step ------------------------------------------------------------------------------------------------------

function RoadService.step(dt)
	S.clock += dt
	local h = RoadService.hourAt(S.clock)
	S.lightT = (S.lightT or 0) - dt
	if S.lightT <= 0 then
		S.lightT = 0.3
		RoadService.light(h)
	end
	local night = RoadService.isNight(h)
	if S.night ~= nil and night ~= S.night then
		if night then
			notify(nil, "info", "Night falls", "Cooler air - keep riding, the road is lit by the moon")
		else
			notify(nil, "good", "Dawn", "A new day on the Sand Road")
		end
	end
	S.night = night
	local js = JourneyService.state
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

function RoadService.start()
	remotes = Net.server()
	remotes.Tutorial.OnServerEvent:Connect(function(player, action)
		if action == "done" or action == "skip" then
			DataService.change(player, function(d)
				d.Tutorial = true
			end)
			player:SetAttribute("TutorialDone", true)
		end
	end)
	local function tut(player)
		local d = DataService.get(player)
		local done = d ~= nil and d.Tutorial == true
		player:SetAttribute("TutorialDone", done)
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
