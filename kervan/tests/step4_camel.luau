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
check("speeds 14 / 18 / 26", C.WALK == 14 and C.TROT == 18 and C.GALLOP == 26)
check("gait from speed", Camel.gaitFor(0) == "Idle" and Camel.gaitFor(14) == "Walk" and Camel.gaitFor(18) == "Trot" and Camel.gaitFor(26) == "Gallop")

-- E2 fatigue
local st = { fatigue = 0, tired = false }
local t = 0
while not st.tired and t < 60 do
	Camel.stepFatigue(st, 0.1, "Gallop")
	t += 0.1
end
check("gallop lasts ~20 s", math.abs(t - 20) < 0.3, string.format("%.1f s", t))
check("tired camel can only walk", Camel.maxSpeed(true) == C.WALK and Camel.followSpeed("whistle", 100, true) == C.WALK)
local r = 0
while st.tired and r < 120 do
	Camel.stepFatigue(st, 0.1, "Idle")
	r += 0.1
end
check("rest clears tiredness", not st.tired and r < 30, string.format("%.1f s", r))
st = { fatigue = 0, tired = false }
t = 0
while not st.tired and t < 400 do
	Camel.stepFatigue(st, 0.5, "Trot")
	t += 0.5
end
check("trot lasts 2-3 min", t >= 120 and t <= 180, string.format("%.0f s", t))
st = { fatigue = 50, tired = false }
Camel.stepFatigue(st, 10, "Walk")
check("walking recovers slowly", st.fatigue < 50 and st.fatigue > 30, st.fatigue)

-- follow rules
check("lead: stops at the gap", Camel.followSpeed("lead", C.LEAD_GAP - 1, false) == 0)
check("lead: walks near, trots far, gallops very far", Camel.followSpeed("lead", 15, false) == C.WALK and Camel.followSpeed("lead", 30, false) == C.TROT and Camel.followSpeed("lead", 60, false) == C.GALLOP)
check("whistle gallops", Camel.followSpeed("whistle", 50, false) == C.GALLOP)
check("turn wraps the short way", math.abs(Camel.turn(math.rad(170), math.rad(-170), 1) - math.rad(190)) < 1e-6)

-- model
for _, kind in { "Ride", "Pack" } do
	local m = Camel.build(kind)
	local parts, motors, massive = 0, 0, 0
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
			if not d.Massless and d.Name ~= "Root" then
				massive += 1
			end
		elseif d:IsA("Motor6D") then
			motors += 1
		end
	end
	check(kind .. " camel builds", parts > 90 and motors == 17, string.format("%d parts, %d joints", parts, motors))
	check(kind .. ": only the collider has mass", massive == 0, massive)
	check(kind .. ": halter ring", m:FindFirstChild("LeadRing", true) ~= nil)
	check(kind .. ": saddle seat " .. (kind == "Ride" and "present" or "absent"), (m:FindFirstChild("Saddle") ~= nil) == (kind == "Ride"))
	m:Destroy()
end

-- animator decodes every clip
local RigAnimator = require(Shared.Creatures.RigAnimator)
local m0 = Camel.build("Ride")
local anim = RigAnimator.new(m0, Camel.CLIPS)
local clipsOk = true
for _, name in { "Idle", "Walk", "Trot", "Gallop", "Kneel", "Rise", "Rest" } do
	if anim:Play(name, true, 0) <= 0 then
		clipsOk = false
	end
	anim:Step(0.3)
end
check("all 7 clips play", clipsOk)
anim:Play("Kneel", false, 0)
anim:Step(5)
local body = m0.Joints.root.Transform.Position.Y
check("kneel lowers the body", body < -2.5, string.format("%.2f studs", body))
m0:Destroy()

-- the live service (scripts do not run in cloud tasks: start it by hand)
local Services = ServerScriptService.Server.Services
local CS = require(Services.CamelService)
local okStart, e = pcall(CS.start)
check("CamelService starts", okStart, e)
local folder = Workspace:FindFirstChild("Camels")
local pack
for _, s in CS.camels do
	if s.kind == "Pack" then
		pack = s
	end
end
check("pack camel waits in the camel market pen", pack ~= nil and pack.model.Parent == folder and pack.gait == "Rest")
local slots = 0
for _, d in Workspace.Lobby:GetDescendants() do
	if d.Name == "CamelSlot" then
		slots += 1
	end
end
check("3 stable stalls for riding camels", slots == 3, slots)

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
check("rope appears", sc.model:FindFirstChild("LeadRope") ~= nil)
local maxSpeed = 0
simulate(sc.model, 6, function(sp)
	maxSpeed = math.max(maxSpeed, sp)
end)
local gap = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude
check("led camel follows and stops behind", gap < C.LEAD_GAP + 3 and gap > C.LEAD_GAP - 3, string.format("gap %.1f", gap))
check("led camel trots when far", maxSpeed > C.WALK + 1 and maxSpeed < C.TROT + 2, string.format("%.1f stud/s", maxSpeed))
check("faces the leader", root.CFrame.LookVector:Dot((hrp.Position - root.Position) * Vector3.new(1, 0, 1).Unit) > 0.8)
CS.release(sc)
check("rope removed on release", sc.model:FindFirstChild("LeadRope") == nil)

-- whistle: leader runs 120 studs away, camel gallops
hrp.CFrame = spot * CFrame.new(0, 3, -150)
sc.whistle = { player = fake, t = 0 }
maxSpeed = 0
local gaits = {}
simulate(sc.model, 8, function(sp)
	maxSpeed = math.max(maxSpeed, sp)
	gaits[sc.model:GetAttribute("Gait")] = true
end)
gap = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude
check("whistled camel gallops", maxSpeed > C.GALLOP - 2 and maxSpeed < C.GALLOP + 2, string.format("%.1f stud/s", maxSpeed))
check("gait reported as Gallop", gaits.Gallop == true)
check("whistled camel arrives", gap < C.WHISTLE_GAP + 4, string.format("gap %.1f", gap))
check("gallop builds fatigue (some already rested off)", (sc.model:GetAttribute("Fatigue") or 0) > 5, sc.model:GetAttribute("Fatigue"))

-- a resting (kneeling) camel never walks off, even on a halter
sc.gait = "Rest"
sc.model:SetAttribute("Gait", "Rest")
sc.speedWant = 0
hrp.CFrame = root.CFrame * CFrame.new(0, 0, -40)
CS.lead(sc, fake)
task.wait(1)
check("kneeling camel stays put on a halter", sc.speedWant < 0.5 and sc.model:GetAttribute("Gait") == "Rest")
CS.release(sc)
sc.gait = "Idle"

-- speed check: a rider pushing past gallop is pulled back
sc.rider = fake
root.AssemblyLinearVelocity = Vector3.new(0, 0, -60)
task.wait(1.5)
local v = root.AssemblyLinearVelocity
check("rider over-speed is clamped/flagged", (sc.model:GetAttribute("SpeedFlags") or 0) > 0, string.format("flags %s, %.1f", tostring(sc.model:GetAttribute("SpeedFlags")), Vector3.new(v.X, 0, v.Z).Magnitude))
sc.rider = nil
CS.despawn(sc.model)
dummy:Destroy()

local client = StarterPlayer.StarterPlayerScripts:FindFirstChild("Client")
for _, name in { "HudController", "InputController", "CamelController" } do
	local ok, err = pcall(require, client.Controllers[name])
	check("client module compiles: " .. name, ok, err)
end

for _, line in results do
	print(line)
end
print(string.format("SUMMARY %d checks, %d failed", #results, failed))
return failed
