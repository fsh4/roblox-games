-- v35 cloud test: the katar. Camels tie nose to tail, the line keeps its order, the first camel is held to the
-- slowest one behind it, the line shares one feed, a camel that lies down drops out and the camels behind it
-- close up, a camel stuck far behind slips the rope, and the houses hold more food for a bigger caravan.
-- Run: python3 tools/cloud.py run tests/step27_katar.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Config = require(ReplicatedStorage.Shared.Config)
local Camel = require(ReplicatedStorage.Shared.Creatures.Camel)
local C = Config.CAMEL

-- the slot and the follow rule
local front = CFrame.lookAt(Vector3.new(0, 3, 0), Vector3.new(0, 3, -10))
local slot = Camel.lineSlot(front)
check("slot is behind the front camel", math.abs(slot.Z - (C.COLLIDER.Z + C.LINE_GAP)) < 0.01 and math.abs(slot.X) < 0.01, slot)
local fwd = Vector3.new(0, 0, -1)
local w1 = Camel.lineDrive(Vector3.new(0, 3, 30), fwd, slot, 16, false)
check("far behind catches up faster than the front", w1 > 16, w1)
local w2 = Camel.lineDrive(slot + Vector3.new(0, 0, 0.4), fwd, slot, 16, false)
check("in its place matches the front", math.abs(w2 - 16) < 0.01, w2)
local w3 = Camel.lineDrive(slot + Vector3.new(0, 0, -3), fwd, slot, 0, false)
check("past its place stands", w3 == 0, w3)
local w4 = Camel.lineDrive(Vector3.new(0, 3, 60), fwd, slot, 30, true)
check("tired camel walks", w4 <= C.WALK, w4)

local Services = ServerScriptService.Server.Services
local CamelService = require(Services.CamelService)
local Katar = require(Services.KatarService)
if not Workspace:FindFirstChild("Camels") then
	pcall(CamelService.start)
end
pcall(Katar.start)
check("hooks in place", CamelService.lineOut ~= nil and CamelService.untie ~= nil)
local was = CamelService.manual
CamelService.manual = true

local function spawnAt(z, name)
	local st = CamelService.spawn("Ride", CFrame.lookAt(Vector3.new(900, 4, z), Vector3.new(900, 4, z - 10)), { DisplayName = name }, { name = name .. "'s test camel" })
	Katar.idOf(st)
	return st
end
local a = spawnAt(900, "A")
local b = spawnAt(911, "B")
local c = spawnAt(922, "D")
Katar.link(b, a)
Katar.link(c, b)
local line = Katar.members(c)
check("line of three in order", #line == 3 and line[1] == a and line[2] == b and line[3] == c, #line)
check("tied attribute points at the front", b.model:GetAttribute("TiedTo") == a.model:GetAttribute("CamelId"))
check("behind finds the next camel", Katar.behind(a) == b and Katar.behind(c) == nil)

Katar.refresh()
check("line size on every camel", a.model:GetAttribute("LineSize") == 3 and c.model:GetAttribute("LineSize") == 3)
c.model:SetAttribute("Tired", true)
Katar.refresh()
local cap = a.model:GetAttribute("LineCap")
check("first camel held under the slowest", cap ~= nil and cap <= C.WALK * C.LINE_HEAD + 0.05, cap)
c.model:SetAttribute("Tired", false)
check("followers get no cap", b.model:GetAttribute("LineCap") == nil)

CamelService.setNeeds(a.model, 90)
CamelService.setNeeds(b.model, 50)
CamelService.setNeeds(c.model, 30)
for _ = 1, 10 do
	Katar.share(1)
end
local fa, fc = a.model:GetAttribute("Feed"), c.model:GetAttribute("Feed")
local total = fa + b.model:GetAttribute("Feed") + fc
check("feed flows from the fullest to the hungriest", fa < 90 and fc > 30, string.format("%.1f %.1f", fa, fc))
check("sharing keeps the total", math.abs(total - 170) < 0.5, total)

Katar.dropOut(b, "test")
check("down camel leaves the line", b.tiedTo == nil and Katar.behind(b) == nil)
check("the camel behind closes up", c.tiedTo == a, c.tiedTo and c.tiedTo.model.Name)

c.model:PivotTo(CFrame.new(900, 4, 900 + C.LINE_BREAK + 40))
for _ = 1, 10 do
	Katar.watch(0.5)
end
check("far behind slips the rope", c.tiedTo == nil)
Katar.refresh()
check("a lone camel has no cap", a.model:GetAttribute("LineCap") == nil and a.model:GetAttribute("LineSize") == 0)

Katar.link(b, a)
Katar.link(c, b)
CamelService.despawn(b.model)
check("a despawned camel's follower closes up", c.tiedTo == a)
CamelService.despawn(a.model)
check("losing the first camel frees the line", c.tiedTo == nil)
CamelService.despawn(c.model)
CamelService.manual = was

local Cargo = require(Services.CargoService)
local okP, party = pcall(Cargo.party)
check("party counts travellers", okP and party >= 1, party)
local base = Cargo.paced({ Waterskin = 1 }, 0.5, 1).Waterskin
local four = Cargo.paced({ Waterskin = 1 }, 0.5, 4).Waterskin
check("a bigger caravan finds more water", four > base, string.format("%.2f %.2f", base, four))

print(table.concat(results, "\n"))
print(#results .. " checks, " .. failed .. " failed")
