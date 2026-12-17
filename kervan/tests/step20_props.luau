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

-- v26 audio mix
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local loudDay = 0
for _, a in Sounds.JOURNEY_AMBIENCE do
	if a.day then
		loudDay = math.max(loudDay, a.volume)
	end
end
check("the day wind sits under the game", loudDay <= 0.45, loudDay)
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

print(table.concat(results, "\n"))
print(string.format("%d checks, %d failed", #results, failed))
return string.format("%d checks, %d failed", #results, failed)
