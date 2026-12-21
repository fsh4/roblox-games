-- v25-F cloud test: the oasis set pieces are brick meshes now. The map marks them with "MeshProp" anchors and
-- invisible colliders; PropMeshService fetches each asset once and lands its bricks on the anchor at full size.
-- Run: python3 tools/cloud.py run tests/step20_props.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local PropModels = require(ReplicatedStorage.Shared.PropModels)
local PMS = require(ServerScriptService.Server.Services.PropMeshService)
local kit = ServerStorage.JourneyKit.Region1

local function anchors(m, prop)
	local n = 0
	for _, d in m:GetDescendants() do
		if d.Name == "MeshProp" and (prop == nil or d:GetAttribute("Prop") == prop) then
			n += 1
		end
	end
	return n
end
check("the Well Oasis has its well and four stalls as meshes", anchors(kit.WellOasis, "Well") == 1 and anchors(kit.WellOasis) >= 5, anchors(kit.WellOasis))
check("the Market Oasis has its fountain and ten stalls as meshes", anchors(kit.MarketOasis, "Fountain") == 1 and anchors(kit.MarketOasis) >= 11, anchors(kit.MarketOasis))
check("the other wells use the mesh too", anchors(kit.MillOasis, "Well") >= 1 and anchors(kit.City, "Well") >= 1)
local cols, visible = 0, 0
for _, d in kit.WellOasis:GetDescendants() do
	if d.Name == "Collider" and d:IsA("BasePart") then
		cols += 1
		if d.Transparency < 1 or not d.CanCollide then
			visible += 1
		end
	end
end
check("colliders stand in for the meshes, unseen and solid", cols >= 10 and visible == 0, cols .. " / " .. visible)

local folder = Instance.new("Folder")
folder.Parent = Workspace
for name, entry in PropModels do
	local a = Instance.new("Part")
	a.Name = "MeshProp"
	a.Anchored = true
	a.Transparency = 1
	a.CFrame = CFrame.new(0, -500, 0) * CFrame.Angles(0, math.rad(90), 0)
	a:SetAttribute("Prop", name)
	a.Parent = folder
	local ok, m = pcall(PMS.place, a)
	local good = ok and m ~= nil and #m:GetChildren() > 0
	local detail = tostring(m)
	if good then
		local cf, size = m:GetBoundingBox()
		local want = entry.size
		local flat = Vector3.new(size.X, size.Y, size.Z)
		local dims = { flat.X, flat.Y, flat.Z }
		table.sort(dims)
		local w = { want.X, want.Y, want.Z }
		table.sort(w)
		local fit = math.abs(dims[1] - w[1]) < 1.2 and math.abs(dims[2] - w[2]) < 1.2 and math.abs(dims[3] - w[3]) < 1.2
		local centre = a.CFrame * entry.centre
		local near = (cf.Position - centre).Magnitude < 1.5
		local bottom = cf.Position.Y - size.Y / 2
		good = fit and near and math.abs(bottom - (-500)) < 1 and not m:FindFirstChildWhichIsA("BasePart").CanCollide
		detail = string.format("size %.1f %.1f %.1f want %.1f %.1f %.1f off %.2f bottom %.2f", size.X, size.Y, size.Z, want.X, want.Y, want.Z, (cf.Position - centre).Magnitude, bottom + 500)
	end
	check(name .. " lands on its anchor at full size", good, detail)
end
local a = Instance.new("Part")
a.Name = "MeshProp"
a.Anchored = true
a.CFrame = CFrame.new(40, -500, 0)
a:SetAttribute("Prop", "Well")
a:SetAttribute("Scale", 0.55)
a.Parent = folder
local m = PMS.place(a)
local size = Vector3.zero
if m then
	local _, s = m:GetBoundingBox()
	size = s
end
check("a small well is the same mesh scaled down", m ~= nil and math.abs(size.Y - PropModels.Well.size.Y * 0.55) < 0.8, size.Y)
check("a second call does not add a second mesh", PMS.place(a) == nil and #a:GetChildren() == 1)
folder:Destroy()

-- audio mix: judged by the level that reaches the ear, the recording's own mean level (measured, dB) plus its Volume.
-- The Volume alone says nothing: these recordings are up to 30 dB apart.
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local MEAN_DB = { [9114057128] = -47.3, [9113286969] = -41.3, [9114228832] = -24.6, [9113732233] = -23.6 }
local function loudest(set, key)
	local top = -math.huge
	for _, a in set do
		if a[key] and MEAN_DB[a.id] then
			top = math.max(top, MEAN_DB[a.id] + 20 * math.log10(a.volume))
		end
	end
	return top
end
local loudDay, loudNight = loudest(Sounds.JOURNEY_AMBIENCE, "day"), loudest(Sounds.JOURNEY_AMBIENCE, "night")
check("the day wind sits under the game", loudDay > -60 and loudDay <= -40, loudDay)
check("so does the night wind", loudNight > -60 and loudNight <= -40, loudNight)
check("the old groaning wind would fail this", loudest({ { id = 9114228832, volume = 0.24, day = true } }, "day") > -40)
check("riding sounds are quiet", Sounds.RIDE.air.volume <= 0.25 and Sounds.RIDE.bells.volume <= 0.2)
check("music comes in moments on the road", Sounds.CUES.dawn ~= nil and Sounds.CUES.oasis ~= nil and Sounds.CUES.dawn.hold > 0)
check("camel feet are soft sand thuds, not landing slams", table.find(Sounds.SFX.hoof, 103471868855002) == nil and table.find(Sounds.SFX.hoof, 89882857189910) == nil)

-- v26 retention: a first level-up comes fast, daily and party bonuses
local Progress = require(ReplicatedStorage.Shared.Progress)
local m1 = Progress.withBonus(100, 1, false)
local m2, tags = Progress.withBonus(100, 3, true)
check("solo, not first today: no bonus", m1 == 100)
check("party and first caravan today stack", m2 == 250 and #tags == 2, m2)
check("no bonus on nothing", (Progress.withBonus(0, 4, true)) == 0)
check("Apprentice pays merit only from the guide", Progress.ACH_BY.Apprentice ~= nil and Progress.ACH_BY.Apprentice.test() == false)


-- v27 oasis water -----------------------------------------------------------------------------------------------
local Water = require(ReplicatedStorage.Shared.Water)
local function ponds(m)
	local n = 0
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and Water.big(d) then
			n += 1
		end
	end
	return n
end
check("every oasis has open water to wade in", ponds(kit.WellOasis) >= 1 and ponds(kit.MarketOasis) >= 1 and ponds(kit.MillOasis) >= 1, ponds(kit.WellOasis) .. "/" .. ponds(kit.MarketOasis) .. "/" .. ponds(kit.MillOasis))
local trough = Instance.new("Part")
trough.Name = "Water"
trough.Size = Vector3.new(5.2, 0.2, 1.3)
check("a trough is not a pond", not Water.big(trough))
local WS = require(ServerScriptService.Server.Services.WaterService)
local CS = require(ServerScriptService.Server.Services.CampService)
local test = Instance.new("Folder")
test.Name = "WaterTest"
test.Parent = Workspace
WS.watch(test)
local pond = Instance.new("Part")
pond.Name = "Water"
pond.Shape = Enum.PartType.Cylinder
pond.Anchored = true
pond.Size = Vector3.new(0.46, 20, 20)
pond.CFrame = CFrame.new(3000, 200.23, 3000) * CFrame.Angles(0, 0, math.rad(90))
pond.Parent = test
task.wait()
check("a pond is wadeable (no collision) and tracked", pond.CanCollide == false and WS.parts[pond] == true)
check("inside the round pond counts, past its edge does not", Water.inside(pond, Vector3.new(3008, 203, 3000)) and not Water.inside(pond, Vector3.new(3008, 203, 3008)))
local char = Instance.new("Model")
local hrp = Instance.new("Part")
hrp.Name = "HumanoidRootPart"
hrp.Anchored = true
hrp.Position = Vector3.new(3002, 203, 3001)
hrp.Parent = char
local hum = Instance.new("Humanoid")
hum.Parent = char
char.Parent = test
local attrs = {}
local wader = {
	Character = char,
	SetAttribute = function(_, k, v)
		attrs[k] = v
	end,
	GetAttribute = function(_, k)
		return attrs[k]
	end,
}
local dry = CS.heatFor(wader, hrp, hum)
WS.stepPlayer(wader :: any, os.clock())
check("standing in the pond: in water and wet", attrs.InWater == true and attrs.Wet == true)
local cool = CS.heatFor(wader, hrp, hum)
check("water cools you", cool == dry - Water.COOL, dry .. " -> " .. cool)
hrp.Position = Vector3.new(3030, 203, 3030)
WS.stepPlayer(wader :: any, os.clock())
check("out of the pond you stay wet a while", attrs.InWater == false and attrs.Wet == true and CS.heatFor(wader, hrp, hum) == dry - Water.WET_COOL)
WS.stepPlayer(wader :: any, os.clock() + Water.WET + 1)
check("then you dry off", attrs.Wet == false and CS.heatFor(wader, hrp, hum) == dry)
local camel = Instance.new("Model")
local croot = Instance.new("Part")
croot.Name = "Root"
croot.Anchored = true
croot.Position = Vector3.new(2998, 204.5, 2999)
croot.Parent = camel
camel:SetAttribute("Feed", 50)
camel:SetAttribute("Water", 50)
camel.Parent = test
local st = { model = camel, owner = wader, fat = { fatigue = 40, tired = true } }
WS.stepCamel(st, 1)
local e1 = camel:GetAttribute("Feed")
check("a camel in the pond drinks and gets its treat (rested)", e1 >= 50 + Water.TREAT and st.fat.fatigue == 0 and camel:GetAttribute("Treat") == 1, e1)
WS.stepCamel(st, 1)
check("then keeps drinking, one treat a visit", camel:GetAttribute("Feed") > e1 and camel:GetAttribute("Treat") == 1)
check("birds find a dry edge to drink from", Water.edge(WS.parts, pond, function()
	return math.random()
end) ~= nil)
test:Destroy()

print(table.concat(results, "\n"))
print(string.format("%d checks, %d failed", #results, failed))
return string.format("%d checks, %d failed", #results, failed)
