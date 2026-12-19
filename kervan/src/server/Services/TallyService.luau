-- The caravan's tally (step 8d): what each traveller did on this road (how far, nights lived through, oases, finds,
-- sales and silver, revives, deaths, fires, km in sandstorms). When their road ends (the city, the caravan lost, or
-- leaving after death) it pays merit, adds the lifetime stats, checks achievements and sends the summary screen.
-- Achievements that can be earned on the way unlock the moment they are earned.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Journey = require(ReplicatedStorage.Shared.Journey)
local Items = require(ReplicatedStorage.Shared.Items)
local Progress = require(ReplicatedStorage.Shared.Progress)
local DataService = require(script.Parent.DataService)
local Metrics = require(script.Parent.Metrics)

local TallyService = {}

local tallies = {} -- player -> tally
local S = { t0 = os.clock(), party = 0, lastPos = {} }
TallyService.tallies = tallies
TallyService.state = S

local remotes, LifeService, ProgressService, JourneyService

function TallyService.of(player)
	local t = tallies[player]
	if not t then
		t = Progress.newTally()
		t.achieved = {}
		local d = DataService.get(player)
		t.meritBefore = d and d.Merit or (player:GetAttribute("Merit") or 0)
		tallies[player] = t
	end
	return t
end

local function roster()
	return if LifeService then LifeService.roster() else Players:GetPlayers()
end

local function isDead(player)
	return LifeService ~= nil and LifeService.isDead(player)
end

function TallyService.add(player, key: string, n: number?)
	local t = TallyService.of(player)
	t[key] = (t[key] or 0) + (n or 1)
end

-- a sale or a find: remember the most valuable thing
function TallyService.best(player, id: string?)
	if not id then
		return
	end
	local it = Items.BY_ID[id]
	local v = it and it.value or 0
	if type(v) == "table" then
		v = (v[1] + v[2]) / 2
	end
	local t = TallyService.of(player)
	if v > t.bestValue then
		t.best, t.bestValue = id, v
	end
end

-- lifetime stats as they would be with this tally added (for the achievement tests)
local function statsWith(d, t)
	local s = table.clone(d and d.Stats or {})
	s.Fires = (s.Fires or 0) + t.fires
	s.Delivered = (s.Delivered or 0) + t.sold
	s.Arrivals = (s.Arrivals or 0) + (if t.arrived then 1 else 0)
	return s
end

-- unlock what this tally has earned; returns the ids
function TallyService.checkAchievements(player)
	local t = TallyService.of(player)
	local d = DataService.get(player)
	local have = {}
	if d then
		for id in d.Achieved do
			have[id] = true
		end
	end
	for _, id in t.achieved do
		have[id] = true
	end
	local new = Progress.newAchievements(have, t, statsWith(d, t))
	for _, id in new do
		table.insert(t.achieved, id)
	end
	if #new > 0 and ProgressService then
		ProgressService.award(player, new)
	end
	return new
end

-- the road ended for this player: how = "arrived", "lost" (everyone fell), "fell" (left while dead)
function TallyService.finish(player, how: string)
	local t = TallyService.of(player)
	if t.done then
		return t.summary
	end
	t.done = true
	t.arrived = how == "arrived"
	t.party = math.max(S.party, #roster(), 1)
	local lost = 0
	for _, p in roster() do
		if isDead(p) then
			lost += 1
		end
	end
	t.lost = lost
	t.time = os.clock() - S.t0
	TallyService.checkAchievements(player)
	local d0 = DataService.get(player)
	local today = Progress.dayOf(os.time())
	local firstToday = d0 ~= nil and (d0.BonusDay or 0) < today
	local base, tags = Progress.withBonus(Progress.meritFor(t), t.party, firstToday)
	local achMerit = 0
	for _, id in t.achieved do
		achMerit += Progress.ACH_BY[id].merit
	end
	DataService.change(player, function(d)
		d.Merit += base
		if firstToday and base > 0 then
			d.BonusDay = today
		end
		local st = d.Stats
		st.Runs = (st.Runs or 0) + 1
		st.Arrivals = (st.Arrivals or 0) + (if t.arrived then 1 else 0)
		st.Nights = (st.Nights or 0) + t.nights
		st.Fires = (st.Fires or 0) + t.fires
		st.Revives = (st.Revives or 0) + t.revives
		st.Deaths = (st.Deaths or 0) + t.deaths
		st.Delivered = (st.Delivered or 0) + t.sold
		st.Earned = (st.Earned or 0) + t.silver
		st.BestKm = math.max(st.BestKm or 0, t.km)
	end)
	local d = DataService.get(player)
	local meritAfter = if d then d.Merit else t.meritBefore + base + achMerit
	local best = t.best and Items.BY_ID[t.best]
	local summary = {
		how = how,
		km = t.km,
		time = math.floor(t.time),
		nights = t.nights,
		oases = t.oases,
		found = t.found,
		sold = t.sold,
		silver = t.silver,
		best = best and best.name or nil,
		bestId = t.best,
		revives = t.revives,
		deaths = t.deaths,
		party = t.party,
		merit = base + achMerit,
		bonus = tags,
		meritBefore = t.meritBefore,
		meritAfter = meritAfter,
		achieved = table.clone(t.achieved),
	}
	t.summary = summary
	Metrics.finish(player, how, t.km)
	if remotes and typeof(player) == "Instance" and player.Parent then
		remotes.Progress:FireClient(player, "summary", summary)
	end
	return summary
end

function TallyService.finishAll(how: string)
	for _, p in roster() do
		TallyService.finish(p, if how == "arrived" and isDead(p) then "fell" else how)
	end
end

-- km down the road and km in sandstorms, for the living
function TallyService.step()
	local sp = JourneyService and JourneyService.state.sp
	if not sp then
		return
	end
	S.party = math.max(S.party, #roster())
	local storm = Workspace:GetAttribute("Weather") == "Sandstorm"
	for _, p in roster() do
		if not isDead(p) and typeof(p) == "Instance" then
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local t = TallyService.of(p)
				local s, _, dist = Journey.project(sp, root.Position)
				if dist < 400 then
					t.km = math.max(t.km, Journey.km(math.min(s, JourneyService.state.length)))
					Metrics.road(p, t.km)
				end
				local last = S.lastPos[p]
				if storm and last then
					local moved = Vector3.new(root.Position.X - last.X, 0, root.Position.Z - last.Z).Magnitude
					if moved < 80 then
						t.stormKm += moved / Journey.KM
					end
				end
				S.lastPos[p] = root.Position
				if not t.snowman then
					local plan = JourneyService.state.plan
					for i, m in JourneyService.state.sites do
						local place = plan and plan.places[i]
						if place and place.kind == "Snowman" and typeof(m) == "Instance" and m:IsA("Model") and (m:GetPivot().Position - root.Position).Magnitude < 34 then
							t.snowman = true
						end
					end
				end
			end
		end
	end
end

function TallyService.hook(services)
	local Road, Trade, Cargo, Camp, Life = services.Road, services.Trade, services.Cargo, services.Camp, services.Life
	LifeService = Life
	if Road then
		Road.isDead = isDead
		Road.onReach = function()
			for _, p in roster() do
				if not isDead(p) then
					TallyService.add(p, "oases")
				end
			end
		end
		Road.onDawn = function()
			for _, p in roster() do
				if not isDead(p) then
					TallyService.add(p, "nights")
				end
			end
		end
		Road.onPaid = function(p, silver)
			if silver > 0 then
				TallyService.add(p, "silver", silver)
			end
		end
		Road.onSold = function(p, n, best)
			TallyService.add(p, "sold", n)
			TallyService.best(p, best)
		end
		Road.onArrive = function()
			task.wait(Journey.SIEGE.party)
			if Life then
				Life.close()
			end
			TallyService.finishAll("arrived")
		end
	end
	if Trade then
		Trade.onWanderer = function(p)
			TallyService.add(p, "wanderer")
		end
		Trade.onSold = function(p, id, price)
			TallyService.add(p, "sold")
			TallyService.add(p, "silver", price)
			TallyService.best(p, id)
		end
	end
	if Cargo then
		Cargo.onPlay = function(p, id)
			TallyService.add(p, if id == "Darbuka" then "beats" else "cracks")
		end
		Cargo.onChest = function(p, kind)
			if kind == "SandKing" then
				TallyService.of(p).kingChest = true
			end
		end
		Cargo.onFound = function(p, id)
			TallyService.add(p, "found")
			TallyService.best(p, id)
		end
	end
	if Camp then
		Camp.onLit = function(p)
			TallyService.add(p, "fires")
		end
	end
	if services.Enemy then
		services.Enemy.onKill = function(p, kind)
			if kind == "Jackal" then
				TallyService.add(p, "jackals")
			end
		end
	end
	if Life then
		Life.onDeath = function(p)
			TallyService.add(p, "deaths")
		end
		Life.onRevive = function(by)
			TallyService.add(by, "revives")
		end
		Life.onWipe = function()
			task.wait(3)
			TallyService.finishAll("lost")
		end
		Life.onLeave = function(p)
			TallyService.finish(p, if Life.state.ended and not isDead(p) then "arrived" else "fell")
			if JourneyService then
				JourneyService.goHome(p)
			end
		end
	end
end

function TallyService.start()
	if not Config.isJourney() then
		return
	end
	remotes = Net.server()
	JourneyService = require(script.Parent.JourneyService)
	ProgressService = require(script.Parent.ProgressService)
	TallyService.hook({
		Road = require(script.Parent.RoadService),
		Trade = require(script.Parent.TradeService),
		Cargo = require(script.Parent.CargoService),
		Camp = require(script.Parent.CampService),
		Life = require(script.Parent.LifeService),
		Enemy = require(script.Parent.EnemyService),
	})
	JourneyService.canLeave = function(p)
		return isDead(p) or (LifeService ~= nil and LifeService.state.ended)
	end
	JourneyService.beforeHome = function(p)
		local t = tallies[p]
		if not (t and t.done) then
			TallyService.finish(p, if isDead(p) then "fell" elseif JourneyService.state.arrived then "arrived" else "lost")
		end
	end
	DataService.Loaded:Connect(function(p)
		local t = TallyService.of(p)
		local d = DataService.get(p)
		t.meritBefore = d and d.Merit or t.meritBefore
	end)
	Players.PlayerRemoving:Connect(function(p)
		S.lastPos[p] = nil
	end)
	task.spawn(function()
		local acc = 0
		while true do
			local dt = task.wait(0.5)
			local ok, err = pcall(TallyService.step)
			if not ok then
				warn("[Kervan] tally: " .. tostring(err))
			end
			acc += dt
			if acc >= 2 then
				acc = 0
				for _, p in roster() do
					local t = tallies[p]
					if t and not t.done and typeof(p) == "Instance" and DataService.isLoaded(p) then
						pcall(TallyService.checkAchievements, p)
					end
				end
			end
		end
	end)
end

return TallyService
