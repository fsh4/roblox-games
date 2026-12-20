-- Step 4 cloud test: camel rules, model, physics (walk / lead / whistle), kneel/rise, lobby spawn.
-- Run: python3 tools/cloud.py run tests/step4_camel.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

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
local Config = require(Shared.Config)
local Camel = require(Shared.Creatures.Camel)
local C = Config.CAMEL

-- D2 speeds
check("speeds 16 / 24 / 34", C.WALK == 16 and C.TROT == 24 and C.GALLOP == 34)
check("gait from speed", Camel.gaitFor(0) == "Idle" and Camel.gaitFor(C.WALK) == "Walk" and Camel.gaitFor(C.TROT) == "Trot" and Camel.gaitFor(C.GALLOP) == "Gallop")

-- E2 fatigue
local st = { fatigue = 0, tired = false }
local t = 0
while not st.tired and t < 60 do
	Camel.stepFatigue(st, 0.1, "Gallop")
	t += 0.1
end
check("gallop lasts about a minute", math.abs(t - C.GALLOP_TIME) < 0.3 and C.GALLOP_TIME >= 55, string.format("%.1f s", t))
check("tired camel can only walk", Camel.maxSpeed(true) == C.WALK and Camel.followSpeed("whistle", 100, true) == C.WALK)
local r = 0
while st.tired and r < 120 do
	Camel.stepFatigue(st, 0.1, "Idle")
	r += 0.1
end
check("rest clears tiredness", not st.tired and r < 30, string.format("%.1f s", r))
st = { fatigue = 0, tired = false }
t = 0
while not st.tired and t < 900 do
	Camel.stepFatigue(st, 0.5, "Trot")
	t += 0.5
end
check("trot lasts about 10 min", t >= 540 and t <= 660, string.format("%.0f s", t))
st = { fatigue = 50, tired = false }
Camel.stepFatigue(st, 10, "Walk")
check("v49: walking recovers in seconds, not minutes", st.fatigue < 35 and st.fatigue > 15, st.fatigue)

-- follow rules
check("lead: stops at the gap", Camel.followSpeed("lead", C.LEAD_GAP - 1, false) == 0)
check("lead: walks near, trots far, gallops very far", Camel.followSpeed("lead", 15, false) == C.WALK and Camel.followSpeed("lead", 30, false) == C.TROT and Camel.followSpeed("lead", 60, false) == C.GALLOP)
check("whistle gallops", Camel.followSpeed("whistle", 50, false) == C.GALLOP)
check("turn wraps the short way", math.abs(Camel.turn(math.rad(170), math.rad(-170), 1) - math.rad(190)) < 1e-6)

-- server model: just the collider (+ saddle), so physics stays simple and nothing animated replicates
for _, kind in { "Ride", "Pack" } do
	local m = Camel.build(kind)
	local parts = 0
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	check(kind .. ": server model is light", parts == (kind == "Ride" and 2 or 1), parts)
	check(kind .. ": saddle seat " .. (kind == "Ride" and "present" or "absent"), (m:FindFirstChild("Saddle") ~= nil) == (kind == "Ride"))
	-- client look
	local ok, look = pcall(Camel.visual, kind)
	check(kind .. ": client look builds", ok and #look.Parts > 90, ok and #look.Parts or look)
	if ok then
		local anchored = true
		for _, p in look.Parts do
			if not p.Anchored or p.CanCollide then
				anchored = false
			end
		end
		check(kind .. ": look is anchored, no collisions", anchored)
		check(kind .. ": halter ring socket", look.Ring ~= nil)
		look:Destroy()
	end
	m:Destroy()
end

-- animator + forward kinematics
local RigAnimator = require(Shared.Creatures.RigAnimator)
local anim = RigAnimator.new(Camel.CLIPS)
local names = { "Idle", "Walk", "Trot", "Gallop", "Kneel", "Rise", "Rest", "Chew", "Eat", "Drink", "Look", "Roar", "Collapse" }
local clipsOk = true
for _, name in names do
	if anim:Play(name, true, 0) <= 0 then
		clipsOk = false
	end
	anim:Step(0.3)
end
check("all 13 clips play", clipsOk)
for name in Camel.LOOP do
	if not anim:Has(name) then
		clipsOk = false
	end
end
for _, v in Camel.IDLE_VARIANTS do
	if not anim:Has(v[1]) then
		clipsOk = false
	end
end
check("every gait / idle variant has a clip", clipsOk)
anim:Play("Kneel", false, 0)
local pose = anim:Step(5)
check("kneel lowers the body", pose.root.Position.Y < -2.5, string.format("%.2f studs", pose.root.Position.Y))
local look = Camel.visual("Ride")
look.Model.Parent = Workspace
local at = CFrame.new(500, 50, 500)
anim:Play("Idle", true, 0)
look:Update(at, anim:Step(0.1))
local top = -math.huge
for _, p in look.Parts do
	top = math.max(top, p.Position.Y)
end
check("look follows the collider (head ~9.5 studs over the feet)", math.abs(top - (at.Y - C.COLLIDER.Y / 2) - 9.8) < 1.2, string.format("%.2f", top - (at.Y - C.COLLIDER.Y / 2)))
anim:Play("Drink", true, 0)
look:Update(at, anim:Step(1.5))
local ringY = look.Ring.WorldPosition.Y - (at.Y - C.COLLIDER.Y / 2)
check("drinking lowers the head to trough height", ringY < 4, string.format("%.2f studs", ringY))
anim:Play("Idle", true, 0)
look:Update(at, anim:Step(0.1))
local rest = look:Delta("body", C.SEAT)
check("rider sync: standing camel leaves the rider in place", rest.Position.Magnitude < 0.35, string.format("%.2f", rest.Position.Magnitude))
anim:Play("Kneel", false, 0)
look:Update(at, anim:Step(5))
local kneel = look:Delta("body", C.SEAT)
check("rider sync: kneeling lowers the rider with the body", kneel.Position.Y < -2, string.format("%.2f studs", kneel.Position.Y))
anim:Play("Gallop", true, 0)
local lo, hi, pmin, pmax = math.huge, -math.huge, math.huge, -math.huge
for _ = 1, 40 do
	look:Update(at, anim:Step(1 / 60))
	local dlt = look:Delta("body", C.SEAT)
	local pitch = math.deg(select(1, dlt:ToEulerAnglesXYZ()))
	lo, hi = math.min(lo, dlt.Position.Y), math.max(hi, dlt.Position.Y)
	pmin, pmax = math.min(pmin, pitch), math.max(pmax, pitch)
end
check("rider sync: gallop rocks the rider (bob + pitch)", hi - lo > 0.3 and pmax - pmin > 6, string.format("bob %.2f studs, pitch %.1f deg", hi - lo, pmax - pmin))
look:Destroy()

-- the live service (scripts do not run in cloud tasks: start it by hand)
local Services = ServerScriptService.Server.Services
local CS = require(Services.CamelService)
Workspace:SetAttribute("Mode", "Lobby")
CS.start()
local amb, wanderer = {}, nil
for _, st in CS.camels do
	table.insert(amb, st)
	if st.ambient and st.ambient.wander then
		wanderer = st
	end
end
check("lobby has 3 ambient courtyard camels (2 resting, 1 wandering)", #amb == 3, #amb)
local quiet, why = true, ""
for _, st in amb do
	why ..= string.format("[%s lp=%s sd=%s amb=%s]", st.kind, tostring(st.model.Root:FindFirstChild("LeadPrompt", true) ~= nil), tostring(st.model:FindFirstChild("Saddle", true) and st.model:FindFirstChild("Saddle", true).Disabled), tostring(st.model:GetAttribute("Ambient")))
	local r = st.model.Root
	if r:FindFirstChild("LeadPrompt", true) or r:FindFirstChild("RidePrompt", true) or (st.model:FindFirstChild("Saddle", true) and not st.model:FindFirstChild("Saddle", true).Disabled) or st.model:GetAttribute("Ambient") ~= true then
		quiet = false
	end
end
check("lobby camels: no prompts, saddle off", quiet, why)
local resting = 0
for _, st in amb do
	if st.gait == "Rest" then
		resting += 1
	end
end
check("two lobby camels lie at the resting caravan", resting == 2, resting)
if wanderer then
	wanderer.ambient.goal = wanderer.home.Position + Vector3.new(5, 0, 0)
	wanderer.ambient.t = 99
	local moved = 0
	for _ = 1, 10 do
		CS.stepCamel(wanderer, 0.1)
		local pv = wanderer.model.Root.Move.PlaneVelocity
		moved = math.max(moved, pv.Magnitude)
	end
	check("a wandering lobby camel strolls to its goal", moved > 1, string.format("%.2f", moved))
end
for _, st in amb do
	st.model:Destroy()
end
table.clear(CS.camels)
Workspace:SetAttribute("Mode", "Journey")
local okStart, e = pcall(CS.start)
check("CamelService starts (journey)", okStart, e)
local folder = Workspace:FindFirstChild("Camels")
local pack
for _, s in CS.camels do
	if s.kind == "Pack" then
		pack = s
	end
end
check("one camel each: no pack camel at the journey start", pack == nil and folder ~= nil, pack and tostring(pack.model.Parent) or "none")

-- cloud tasks do not step physics: move the collider by the velocity the AI commands (kinematic stand-in)
local function simulate(model, seconds, onTick)
	local root = model.Root
	local t = 0
	while t < seconds do
		local dt = task.wait(0.05)
		t += dt
		local pv = root.Move.PlaneVelocity
		local v = Vector3.new(pv.X, 0, pv.Y)
		root.AssemblyLinearVelocity = v
		local yaw = select(2, root.Face.CFrame:ToEulerAnglesYXZ())
		model:PivotTo(CFrame.new(root.Position + v * dt) * CFrame.Angles(0, yaw, 0))
		if onTick then
			onTick(v.Magnitude)
		end
	end
end

-- a riding camel on open lobby ground
local spot = CFrame.new(0, 2, -20)
local ray = Workspace:Raycast(Vector3.new(0, 60, -20), Vector3.new(0, -120, 0))
if ray then
	spot = CFrame.new(ray.Position)
end
local sc = CS.spawn("Ride", spot, nil)
local root = sc.model.Root
task.wait(1)
local y0 = root.Position.Y
check("camel placed on the ground", math.abs((y0 - C.COLLIDER.Y / 2) - spot.Position.Y) < 0.6, string.format("%.2f", y0 - C.COLLIDER.Y / 2 - spot.Position.Y))

-- halter: a stand-in leader 40 studs ahead
local dummy = Instance.new("Model")
dummy.Name = "Leader"
local hrp = Instance.new("Part")
hrp.Name = "HumanoidRootPart"
hrp.Anchored = true
hrp.CanCollide = false
hrp.Size = Vector3.new(2, 2, 1)
hrp.CFrame = spot * CFrame.new(0, 3, -40)
hrp.Parent = dummy
local hand = Instance.new("Part")
hand.Name = "RightHand"
hand.Anchored = true
hand.CanCollide = false
hand.Parent = dummy
Instance.new("Humanoid").Parent = dummy
dummy.Parent = Workspace
local fake = { Character = dummy, UserId = -1 }
sc.gait = "Idle"
sc.model:SetAttribute("Gait", "Idle")
CS.lead(sc, fake)
check("halter taken (clients draw the rope)", sc.model:GetAttribute("LeaderId") == -1)
local maxSpeed = 0
simulate(sc.model, 6, function(sp)
	maxSpeed = math.max(maxSpeed, sp)
end)
local gap = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude
check("led camel follows and stops behind", gap < C.LEAD_GAP + 3 and gap > C.LEAD_GAP - 3, string.format("gap %.1f", gap))
check("led camel trots when far", maxSpeed > C.WALK + 1 and maxSpeed < C.TROT + 2, string.format("%.1f stud/s", maxSpeed))
check("faces the leader", root.CFrame.LookVector:Dot((hrp.Position - root.Position) * Vector3.new(1, 0, 1).Unit) > 0.8)
CS.release(sc)
check("halter released", sc.model:GetAttribute("LeaderId") == 0)

-- whistle: leader runs 120 studs away, camel gallops (journey servers only)
Workspace:SetAttribute("Mode", "Lobby")
check("no camel call in the lobby", CS.whistle(fake) == false)
Workspace:SetAttribute("Mode", "Journey")
hrp.CFrame = spot * CFrame.new(0, 3, -150)
sc.whistle = { player = fake, t = 0 }
maxSpeed = 0
local gaits = {}
local maxFat = 0
simulate(sc.model, 8, function(sp)
	maxSpeed = math.max(maxSpeed, sp)
	gaits[sc.model:GetAttribute("Gait")] = true
	maxFat = math.max(maxFat, sc.model:GetAttribute("Fatigue") or 0)
end)
gap = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude
check("whistled camel gallops", maxSpeed > C.GALLOP - 2 and maxSpeed < C.GALLOP + 2, string.format("%.1f stud/s", maxSpeed))
check("gait reported as Gallop", gaits.Gallop == true)
check("whistled camel arrives", gap < C.WHISTLE_GAP + 4, string.format("gap %.1f", gap))
check("gallop builds fatigue (a faster camel arrives sooner)", maxFat >= 4, maxFat)

-- a resting camel that is wanted gets up at once, and never walks while still getting up
sc.gait = "Rest"
sc.model:SetAttribute("Gait", "Rest")
sc.speedWant = 0
hrp.CFrame = root.CFrame * CFrame.new(0, 0, -40)
CS.lead(sc, fake)
task.wait(0.5)
check("resting camel on a halter gets up first", sc.speedWant < 0.5 and sc.model:GetAttribute("Gait") == "Rise", sc.model:GetAttribute("Gait"))
task.wait(C.RISE_TIME)
check("then it is up and can follow", sc.model:GetAttribute("Gait") ~= "Rest" and sc.model:GetAttribute("Gait") ~= "Rise", sc.model:GetAttribute("Gait"))
CS.release(sc)
CS.release(sc)
sc.gait = "Idle"

-- speed check: a rider pushing past gallop is pulled back
sc.rider = fake
root.AssemblyLinearVelocity = Vector3.new(0, 0, -60)
task.wait(1.5)
local v = root.AssemblyLinearVelocity
check("rider over-speed is clamped/flagged", (sc.model:GetAttribute("SpeedFlags") or 0) > 0, string.format("flags %s, %.1f", tostring(sc.model:GetAttribute("SpeedFlags")), Vector3.new(v.X, 0, v.Z).Magnitude))
sc.rider = nil
local rp = sc.model.Root:FindFirstChild("RidePrompt", true)
local lp = sc.model.Root:FindFirstChild("LeadPrompt", true)
check("prompts are custom and short-range", rp and lp and rp.Style == Enum.ProximityPromptStyle.Custom and lp.Style == Enum.ProximityPromptStyle.Custom and rp.MaxActivationDistance <= 10 and lp.MaxActivationDistance <= 7 and rp:GetAttribute("Short") == "RIDE")
check("Lead sits in front of the head, Ride at the saddle", lp and rp and lp.Parent:IsA("Attachment") and lp.Parent.Position.Z < -C.COLLIDER.Z / 2 and math.abs(rp.Parent.Position.Z) < 2)
CS.despawn(sc.model)
dummy:Destroy()

local client = StarterPlayer.StarterPlayerScripts:FindFirstChild("Client")
for _, name in { "HudController", "InputController", "PromptController", "RiderSync", "CamelController" } do
	local ok, err = pcall(require, client.Controllers[name])
	check("client module compiles: " .. name, ok, err)
end

for _, line in results do
	print(line)
end
print(string.format("SUMMARY %d checks, %d failed", #results, failed))
return failed
