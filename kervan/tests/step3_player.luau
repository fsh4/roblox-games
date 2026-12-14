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
local Config = require(Shared.Config)
local Services = ServerScriptService.Server.Services

-- settings validation
check("toggle accepts bool", Config.validateSetting("Hints", false) == false)
check("toggle rejects string", Config.validateSetting("Hints", "yes") == nil)
check("slider clamps", Config.validateSetting("VolumeMusic", 5) == 1)
check("slider rejects NaN", Config.validateSetting("VolumeMusic", 0 / 0) == nil)
check("choice accepts", Config.validateSetting("TouchSize", "Large") == "Large")
check("choice rejects", Config.validateSetting("TouchSize", "Huge") == nil)
check("unknown key rejected", Config.validateSetting("Silver", 1e9) == nil)

-- stamina model
local PS = require(Services.PlayerService)
local st = PS.newState()
local t = 0
local run = { wantRun = true, moving = true, canRun = true, hungry = false }
while not st.exhausted and t < 20 do
	PS.stepStamina(st, 0.1, run)
	t += 0.1
end
check("full sprint lasts ~10 s", math.abs(t - Config.RUN_DRAIN_TIME) < 0.25, string.format("%.1f", t))
local rest = { wantRun = true, moving = true, canRun = true, hungry = false }
local r = 0
while st.exhausted and r < 20 do
	PS.stepStamina(st, 0.1, rest)
	r += 0.1
end
check("exhausted: no run until 5 s rest, then full", math.abs(r - Config.EXHAUST_REST) < 0.25 and st.stamina == st.max, string.format("%.1f s, %d", r, st.stamina))
st = PS.newState()
for _ = 1, 20 do
	PS.stepStamina(st, 0.1, run)
end
local mid = st.stamina
PS.stepStamina(st, 0.5, { wantRun = false, moving = true, canRun = true })
check("no regen before delay", st.stamina == mid)
for _ = 1, 30 do
	PS.stepStamina(st, 0.1, { wantRun = false, moving = true, canRun = true })
end
check("regen after delay", st.stamina > mid, st.stamina)
st = PS.newState()
PS.stepStamina(st, 0.1, { wantRun = true, moving = true, canRun = false })
check("thirsty cannot run", not st.running)
st = PS.newState()
PS.stepStamina(st, 0.1, { wantRun = true, moving = false, canRun = true })
check("standing still does not drain", st.stamina == Config.STAMINA_MAX and not st.running)
PS.stepStamina(st, 0.1, { wantRun = false, moving = false, canRun = true, hungry = true })
check("hunger halves max stamina", st.max == Config.STAMINA_MAX / 2 and st.stamina <= st.max)

-- data: session lock with an in-memory store
local DS = require(Services.DataService)
local mem = {}
local mock = {}
function mock:UpdateAsync(k, fn)
	local copy = mem[k] and game:GetService("HttpService"):JSONDecode(game:GetService("HttpService"):JSONEncode(mem[k])) or nil
	local out = fn(copy)
	if out ~= nil then
		mem[k] = out
	end
	return mem[k]
end
DS.setStore(mock)
DS.setJobId("server-A")
local data = DS.tryAcquire(1, 1000)
check("new profile has 100 silver", data and data.Silver == Config.START_SILVER, data and data.Silver)
check("new profile has settings", data and data.Settings.TouchSize == "Medium")
DS.setJobId("server-B")
local d2, why = DS.tryAcquire(1, 1010)
check("second server is blocked by lock", d2 == nil and why == "locked", why)
check("second server cannot write", DS.write(1, { Silver = 999 }, true, 1011) == false)
DS.setJobId("server-A")
data.Silver = 250
check("owner can write", DS.write(1, data, true, 1020) == true)
DS.setJobId("server-B")
local d3 = DS.tryAcquire(1, 1030)
check("after release other server loads saved data", d3 and d3.Silver == 250, d3 and d3.Silver)
DS.setJobId("server-C")
local d4 = DS.tryAcquire(1, 1030 + Config.LOCK_TIMEOUT + 1)
check("stale lock is taken over", d4 ~= nil)
local fixed = DS.reconcile({ Silver = 5, Settings = { Hints = "bad", VolumeMusic = 0.3, Fake = 1 } })
check("reconcile drops bad settings", fixed.Settings.Hints == true and fixed.Settings.VolumeMusic == 0.3 and fixed.Settings.Fake == nil)
check("reconcile keeps silver, adds merit", fixed.Silver == 5 and fixed.Merit == 0)

local okStore, err = pcall(function()
	local s = game:GetService("DataStoreService"):GetDataStore("KervanTest_step3")
	s:UpdateAsync("probe", function(old)
		return (old or 0) + 1
	end)
end)
table.insert(results, "INFO real DataStore reachable: " .. tostring(okStore) .. (okStore and "" or (" " .. tostring(err))))

-- remotes + UI builders in the real engine
DS.setStore(nil)
local okStart, e2 = pcall(PS.start)
check("PlayerService starts", okStart, e2)
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
check("remotes created", remotes and remotes:FindFirstChild("RunIntent") and remotes:FindFirstChild("SetSetting") and remotes:FindFirstChild("Settings"))

local Hud = require(Shared.Ui.Hud)
local Panel = require(Shared.Ui.SettingsPanel)
for _, mode in { { touch = false, journey = false }, { touch = true, journey = false }, { touch = true, journey = true } } do
	local g = Instance.new("ScreenGui")
	local ok, refs = pcall(Hud.build, g, mode)
	check("HUD builds (touch=" .. tostring(mode.touch) .. ")", ok, not ok and refs or nil)
	if ok and mode.journey then
		check("journey HUD: vitals, RUN and CALL", refs.bars.Health ~= nil and refs.bars.Stamina ~= nil and (not mode.touch or (refs.run ~= nil and refs.call ~= nil)))
	elseif ok then
		check("lobby HUD: no vitals, RUN or CALL", refs.bars.Health == nil and refs.bars.Stamina == nil and refs.run == nil and refs.call == nil and refs.needs == nil)
	end
	local ok2, p = pcall(Panel.build, g, Config, Config.defaultSettings(), "Sound")
	check("Settings panel builds", ok2 and p.controls.VolumeMusic ~= nil, not ok2 and p or nil)
	local count = 0
	for _, d in g:GetDescendants() do
		if d:IsA("TextLabel") and string.find((string.gsub(d.Text, "\194\176", "")), "[\128-\255]") then
			count += 1
		end
	end
	check("UI text is plain English", count == 0, count)
	g:Destroy()
end

local client = StarterPlayer.StarterPlayerScripts:FindFirstChild("Client")
for _, name in { "HudController", "InputController", "SettingsController" } do
	local ok, e = pcall(require, client.Controllers[name])
	check("client module compiles: " .. name, ok, e)
end
check("walk speed default", StarterPlayer.CharacterWalkSpeed == Config.WALK_SPEED)

for _, line in results do
	print(line)
end
print(string.format("SUMMARY %d checks, %d failed", #results, failed))
return failed
