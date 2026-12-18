-- v36 the end of the road (after Dead Rails' fort and bridge): the caravan reaches the Blue Dome City and finds the
-- gate shut. A countdown runs while the guards open it, raiders come in waves from the dunes, the doors creak
-- open a little at a time. At zero they swing wide, the raiders give up, the city celebrates (fireworks are drawn by
-- the clients), everything is sold, the summary shows and everyone goes back to the Han. No staying on.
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

local S = { phase = "road", left = 0, nextWave = 0, waves = 0, doors = nil :: { any }?, doorsOf = nil :: Instance?, openAt = 0 }
GateService.state = S

local remotes

local function notify(kind, title, text, icon)
	if remotes then
		remotes.Notify:FireAllClients(kind, title, text, icon)
	end
end

local function standing()
	local n = 0
	for _, p in Players:GetPlayers() do
		if not LifeService.isDead(p) then
			n += 1
		end
	end
	return n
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

function GateService.begin()
	if S.phase ~= "road" then
		return
	end
	local G = Journey.SIEGE
	S.phase = "siege"
	S.left = G.time
	S.nextWave = 4
	S.waves = 0
	Workspace:SetAttribute("SiegeEnd", Workspace:GetServerTimeNow() + G.time)
	notify("announce", "THE GATE IS SHUT", string.format("Hold out %d seconds while the guards open it", G.time), "warn")
end

local function wave()
	local G = Journey.SIEGE
	local at = gatePos()
	if not at then
		return
	end
	S.waves += 1
	local foot = math.clamp(1 + standing(), G.foot[1], G.foot[2])
	local mounted = S.waves % G.riders == 0
	EnemyService.siegeWave(at, foot, mounted)
	notify("bad", if mounted then "Riders at the gate!" else "Raiders at the gate!", "hold them off", "warn")
end

function GateService.open()
	if S.phase ~= "siege" then
		return
	end
	local G = Journey.SIEGE
	S.phase = "open"
	S.openAt = os.clock()
	Workspace:SetAttribute("SiegeEnd", nil)
	Workspace:SetAttribute("HomeAt", Workspace:GetServerTimeNow() + G.home)
	EnemyService.retreat()
	task.spawn(function()
		local t = 0
		while t < G.swing do
			t += task.wait()
			local k = math.clamp(t / G.swing, 0, 1)
			GateService.setDoors(G.creak + (100 - G.creak) * (1 - (1 - k) ^ 3))
		end
	end)
	JourneyService.open()
	task.delay(G.home, function()
		for _, p in Players:GetPlayers() do
			task.spawn(JourneyService.goHome, p)
		end
	end)
end

function GateService.step(dt: number)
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
		Workspace:SetAttribute("SiegeEnd", nil)
		return
	end
	local G = Journey.SIEGE
	S.left -= dt
	S.nextWave -= dt
	if S.nextWave <= 0 and S.left > 12 then
		S.nextWave = G.wave[1] + math.random() * (G.wave[2] - G.wave[1])
		wave()
	end
	GateService.setDoors(G.creak * math.clamp(1 - S.left / G.time, 0, 1))
	if S.left <= 0 then
		GateService.open()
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
