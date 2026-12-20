-- v36 the end of the road (after Dead Rails' fort and bridge): the caravan reaches the Blue Dome City and finds the
-- gate shut. v49: the guards open it while the caravan holds off counted waves (3 raiders and 2 jackals, one more of
-- each every wave, riders with the last). Each beaten wave the heavy doors give a little with a thud; after the last
-- they swing wide, the raiders give up, the city celebrates (fireworks are drawn by the clients), everything is
-- sold, the summary shows and everyone goes back to the Han. No staying on.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Journey = require(ReplicatedStorage.Shared.Journey)
local Net = require(ReplicatedStorage.Shared.Net)
local JourneyService = require(script.Parent.JourneyService)
local EnemyService = require(script.Parent.EnemyService)
local LifeService = require(script.Parent.LifeService)

local GateService = {}

local S = {
	phase = "road",
	wave = 0,
	recs = {} :: { any },
	waveT = 0,
	breakT = 0,
	total = 0,
	angle = 0,
	swing = nil :: { from: number, to: number, t: number, len: number }?,
	doors = nil :: { any }?,
	doorsOf = nil :: Instance?,
	openAt = 0,
}
GateService.state = S

local remotes

local function notify(kind, title, text, icon)
	if remotes then
		remotes.Notify:FireAllClients(kind, title, text, icon)
	end
end

-- the door parts of the city model (this run's, or the one given), each with its hinge
local function doors(model: Instance?)
	local city = model or JourneyService.city()
	if not city then
		return nil
	end
	if S.doors and S.doorsOf == city and S.doors[1].part.Parent then
		return S.doors
	end
	S.doors = nil
	local list = {}
	for _, p in city:GetChildren() do
		if p:IsA("BasePart") and p.Name == "GateDoor" then
			local side = p:GetAttribute("Side") or 1
			local off = p:GetAttribute("Hinge") or side * p.Size.X / 2
			table.insert(list, { part = p, side = side, off = off, cf = p.CFrame, hinge = p.CFrame * CFrame.new(off, 0, 0) })
		end
	end
	if #list == 0 then
		return nil
	end
	S.doors = list
	S.doorsOf = city
	return list
end

-- angle in degrees, 0 shut; leaves swing inward (the city's +Z)
function GateService.setDoors(angle: number, model: Instance?)
	local list = doors(model)
	if not list then
		return
	end
	for _, d in list do
		d.part.CFrame = d.hinge * CFrame.Angles(0, math.rad(angle * d.side), 0) * CFrame.new(-d.off, 0, 0)
	end
end

-- where the raiders come for: the middle of the gate
local function gatePos(): Vector3?
	local list = doors()
	if list then
		local sum = Vector3.zero
		for _, d in list do
			sum += d.cf.Position
		end
		return sum / #list
	end
	local city = JourneyService.city()
	return city and city:GetPivot().Position or nil
end

-- the doors move to an angle over a while, with a little overshoot (heavy wood settling on its hinges)
local function swingTo(angle: number, len: number)
	S.swing = { from = S.angle, to = angle, t = 0, len = len }
	Workspace:SetAttribute("GateCreak", (Workspace:GetAttribute("GateCreak") or 0) + 1)
end

local function outBack(k: number): number
	local c = 1.4
	return 1 + (c + 1) * (k - 1) ^ 3 + c * (k - 1) ^ 2
end

local function stepDoors(dt: number)
	local sw = S.swing
	if not sw then
		return
	end
	sw.t += dt
	local k = math.clamp(sw.t / sw.len, 0, 1)
	S.angle = sw.from + (sw.to - sw.from) * outBack(k)
	GateService.setDoors(S.angle)
	if k >= 1 then
		S.swing = nil
	end
end

-- how many of the wave are still up
function GateService.alive(): number
	local n = 0
	for _, rec in S.recs do
		if not rec.dead and rec.hum and rec.hum.Health > 0 and rec.root and rec.root.Parent then
			n += 1
		end
	end
	return n
end

local function publish()
	Workspace:SetAttribute("SiegeWave", S.wave)
	Workspace:SetAttribute("SiegeWaves", Journey.SIEGE.waves)
	Workspace:SetAttribute("SiegeLeft", GateService.alive())
end

local function rest(seconds: number)
	S.breakT = seconds
	Workspace:SetAttribute("SiegeNext", Workspace:GetServerTimeNow() + seconds)
end

function GateService.begin()
	if S.phase ~= "road" then
		return
	end
	local G = Journey.SIEGE
	S.phase = "siege"
	S.wave = 0
	S.recs = {}
	S.total = 0
	S.waveT = 0
	rest(6)
	S.angle = 0
	Workspace:SetAttribute("SiegeOn", true)
	publish()
	notify("warn", "The city gate is shut", string.format("Hold it through %d waves while the guards open it", G.waves), "warn")
end

local function wave()
	local at = gatePos()
	if not at then
		return
	end
	S.wave += 1
	S.waveT = 0
	Workspace:SetAttribute("SiegeNext", nil)
	local raiders, jackals, riders = Journey.siegeWave(S.wave)
	S.recs = EnemyService.siegeWave(at, raiders, jackals, riders)
	local G = Journey.SIEGE
	local last = S.wave >= G.waves
	notify("bad", if last then "Last wave!" else string.format("Wave %d of %d", S.wave, G.waves), if riders > 0 then "raiders, jackals and riders" else "raiders and jackals at the gate", "warn")
end

local function beaten()
	local G = Journey.SIEGE
	if S.wave >= G.waves then
		GateService.open()
		return
	end
	swingTo(G.creak * S.wave, 1.4)
	rest(G.breather)
	notify("good", "Wave beaten", "the gate gives a little - pick up what they dropped", "check")
end

function GateService.open()
	if S.phase ~= "siege" then
		return
	end
	local G = Journey.SIEGE
	S.phase = "open"
	S.openAt = os.clock()
	S.breakT = 0
	Workspace:SetAttribute("SiegeOn", nil)
	Workspace:SetAttribute("SiegeNext", nil)
	Workspace:SetAttribute("HomeAt", Workspace:GetServerTimeNow() + G.home)
	EnemyService.retreat()
	swingTo(100, G.swing)
	JourneyService.open()
	task.delay(G.home, function()
		for _, p in Players:GetPlayers() do
			task.spawn(JourneyService.goHome, p)
		end
	end)
end

function GateService.step(dt: number)
	stepDoors(dt)
	local js = JourneyService.state
	if S.phase == "road" then
		if js.atGate and not js.arrived then
			GateService.begin()
		end
		return
	end
	if S.phase ~= "siege" then
		return
	end
	if LifeService.state and LifeService.state.ended then
		S.phase = "lost"
		Workspace:SetAttribute("SiegeOn", nil)
		Workspace:SetAttribute("SiegeNext", nil)
		return
	end
	local G = Journey.SIEGE
	S.total += dt
	if S.breakT > 0 then
		S.breakT -= dt
		if S.breakT <= 0 then
			S.breakT = 0
			wave()
		end
	else
		S.waveT += dt
		-- spawning is spread over a moment: a wave counts as beaten once it is out and all of it is down
		if S.waveT > 3 and GateService.alive() == 0 then
			beaten()
		elseif S.waveT > G.waveMax then
			beaten()
		end
	end
	if S.phase == "siege" and S.total > G.time then
		GateService.open()
	end
	if S.phase == "siege" then
		publish()
	end
end

function GateService.start()
	if not Config.isJourney() then
		return
	end
	remotes = Net.server()
	JourneyService.siege = true
	RunService.Heartbeat:Connect(function(dt)
		local ok, err = pcall(GateService.step, dt)
		if not ok then
			warn("[Kervan] gate: " .. tostring(err))
		end
	end)
end

return GateService
