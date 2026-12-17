-- v32 cloud test: performance guards. A camel without Lead/Ride prompts (lobby herd, raider mounts) no longer throws in
-- the client prompt pass, the look LOD gives near camels every frame and far or hidden ones fewer, and server NPCs
-- run with their unused humanoid states switched off.
-- Run: python3 tools/cloud.py run tests/step24_perf.luau <version>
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

local Shared = ReplicatedStorage.Shared
local NpcTune = require(Shared.NpcTune)

local client = StarterPlayer.StarterPlayerScripts:FindFirstChild("Client")
local okReq, CC = pcall(require, client.Controllers.CamelController)
check("camel controller loads", okReq, not okReq and CC or nil)
if okReq then
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Parent = model
	local rec = {}
	local ok, err = pcall(CC.updatePrompts, model, root, rec)
	check("prompt pass safe without prompts", ok, err)
	check("prompt lookup cached", rec.prompts ~= nil and rec.prompts.lead == nil and rec.prompts.ride == nil)
	local again = rec.prompts
	pcall(CC.updatePrompts, model, root, rec)
	check("no lookup again before retry", rec.prompts == again)
	model:Destroy()

	local cam = Instance.new("Camera")
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 10, 0), Vector3.new(0, 10, -100))
	cam.Parent = Workspace
	local L = CC.LOD
	check("very near is every frame", CC.every(Vector3.new(0, 10, 10), cam) == 1)
	check("behind and far is throttled", CC.every(Vector3.new(0, 10, 100), cam) == 4)
	check("mid range in view is every 2nd", CC.every(Vector3.new(0, 10, -(L.near + L.mid) / 2), cam) == 2)
	check("far in view is every 4th", CC.every(Vector3.new(0, 10, -(L.mid + 30)), cam) == 4)
	cam:Destroy()
end

local model = Instance.new("Model")
local hum = Instance.new("Humanoid")
hum.Parent = model
NpcTune.lean(hum)
local allOff = true
for _, s in NpcTune.OFF do
	if hum:GetStateEnabled(s) then
		allOff = false
	end
end
check("npc states off", allOff)
check("npc can still run and jump", hum:GetStateEnabled(Enum.HumanoidStateType.Running) and hum:GetStateEnabled(Enum.HumanoidStateType.Jumping))
check("npc can still sit", hum:GetStateEnabled(Enum.HumanoidStateType.Seated))
model:Destroy()

Workspace:SetAttribute("Mode", "Journey")
local Services = ServerScriptService.Server.Services
local ES = require(Services.EnemyService)
ES.manual = true
for _, name in { "WorldService", "DataService", "JourneyService", "CamelService", "CargoService", "RoadService", "WeatherService", "EnemyService" } do
	pcall(require(Services[name]).start)
end
local floor = Instance.new("Part")
floor.Anchored = true
floor.Size = Vector3.new(400, 2, 400)
floor.CFrame = CFrame.new(5000, 50, 5000)
floor.Parent = Workspace
local okJ, pack = pcall(ES.spawnPack, Vector3.new(5000, 52, 5000), 2)
local leanJ = false
if okJ and pack and pack.members then
	for _, m in pack.members do
		local h = m.model and m.model:FindFirstChildOfClass("Humanoid")
		leanJ = h ~= nil and not h:GetStateEnabled(Enum.HumanoidStateType.Climbing)
		break
	end
end
check("spawned jackal is lean", leanJ, if not okJ then pack elseif not pack then "no spot" else nil)

print(table.concat(results, "\n"))
print(#results .. " checks, " .. failed .. " failed")
