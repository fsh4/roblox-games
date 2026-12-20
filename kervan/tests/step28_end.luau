-- v36 cloud test: the end of the road and the riders. Riders come two or three at a time and take four shots or
-- five-plus blows; their camels can be shot too; the road is 40 km with easter eggs at most once; the city gate is
-- two leaves on hinges that open inward and shut again; the summary only offers the way home.
-- Run: python3 tools/cloud.py run tests/step28_end.luau <version>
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

local Enemies = require(ReplicatedStorage.Shared.Enemies)
local Journey = require(ReplicatedStorage.Shared.Journey)
local SummaryPanel = require(ReplicatedStorage.Shared.Ui.SummaryPanel)
local R, Wp = Enemies.RIDER, Enemies.WEAPONS

local function hits(w)
	return math.ceil(R.health / Enemies.riderDamage(w))
end
check("a flintlock needs four shots on a rider", hits(Wp.Flintlock) >= 4, hits(Wp.Flintlock))
check("a scimitar needs five or more blows", hits(Wp.Scimitar) >= 5, hits(Wp.Scimitar))
check("a club needs more blows than a scimitar", hits(Wp.Club) > hits(Wp.Scimitar), hits(Wp.Club))
check("fists can still do it", hits(Enemies.FIST) >= 5 and hits(Enemies.FIST) <= 12, hits(Enemies.FIST))
check("a rider's camel takes four shots", math.ceil(R.camelHealth / Wp.Flintlock.damage) >= 4)
local alone = true
for n = 1, 6 do
	for _, r in { 0, 0.2, 0.5, 0.9, 0.999 } do
		local g = Enemies.riderGroup(n, r)
		if g < 2 or g > 3 then
			alone = false
		end
	end
end
check("riders never come alone, at most three", alone)
local a = Enemies.riderPoint(Vector3.zero, Vector3.new(50, 0, 0), Vector3.zero, 1, R.gap)
local b = Enemies.riderPoint(Vector3.zero, Vector3.new(50, 0, 0), Vector3.zero, 1, R.gap + R.spread)
check("riders of a band circle at their own distance", (b - Vector3.new(50, 0, 0)).Magnitude > (a - Vector3.new(50, 0, 0)).Magnitude)

check("the road is 60 km", Journey.REGION_LEN == 60 * Journey.KM, Journey.REGION_LEN)
local twice, kinds, near = 0, {}, 0
for seed = 1, 25 do
	local sp = Journey.spine(seed)
	local plan = Journey.plan(sp, seed)
	local seen = {}
	for _, p in plan.buildings do
		kinds[p.kind] = true
		if Journey.ONCE[p.kind] then
			if seen[p.kind] then
				twice += 1
			end
			seen[p.kind] = true
		end
		if math.abs(p.lat) - p.r < 38 then
			near += 1
		end
	end
end
check("easter eggs show at most once a road", twice == 0, twice)
check("new roadside kinds turn up", kinds.Watchtower and kinds.Tomb and kinds.NomadCamp and kinds.Stones)
check("buildings keep off the road", near == 0, near)
check("the siege is a few minutes", Journey.SIEGE.time >= 90 and Journey.SIEGE.time <= 240)
do
	local r1, j1, m1 = Journey.siegeWave(1)
	local r2, j2 = Journey.siegeWave(2)
	local _, _, mLast = Journey.siegeWave(Journey.SIEGE.waves)
	check("v49: wave 1 is 3 raiders and 2 jackals, each wave one more", r1 == 3 and j1 == 2 and r2 == 4 and j2 == 3 and m1 == 0, string.format("%d %d %d %d", r1, j1, r2, j2))
	check("v49: riders come only with the last wave", mLast > 0)
	check("v49: raiders at the gate drop guns and ammo", (Enemies.DROPS.Siege.Ammo or 0) > 0 and (Enemies.DROPS.Siege.Flintlock or 0) > 0 and Enemies.DROPS.Siege[""] == nil)
end

local kit = ServerStorage:FindFirstChild("JourneyKit")
local region = kit and kit:FindFirstChild("Region1")
for _, k in { "Watchtower_1", "Tomb_1", "NomadCamp_1", "Stones_2", "SandKing_1", "Snowman_1" } do
	check("kit has " .. k, region ~= nil and region:FindFirstChild(k) ~= nil)
end
local cityKit = region and region:FindFirstChild("City")
if cityKit then
	local city = cityKit:Clone()
	city.Parent = Workspace
	local leaves, fire = {}, 0
	for _, p in city:GetChildren() do
		if p.Name == "GateDoor" then
			table.insert(leaves, p)
		elseif p.Name == "Firework" then
			fire += 1
		end
	end
	check("the gate has door leaves with hinges", #leaves >= 2 and leaves[1]:GetAttribute("Hinge") ~= nil, #leaves)
	check("fireworks have spots", fire >= 3, fire)
	local Gate = require(ServerScriptService.Server.Services.GateService)
	local main = nil
	for _, p in leaves do
		if not main or p.Size.Y > main.Size.Y then
			main = p
		end
	end
	local shut = main.CFrame
	local inward = city:GetPivot():VectorToObjectSpace(main.Position - city:GetPivot().Position).Z
	Gate.setDoors(90, city)
	local open = city:GetPivot():VectorToObjectSpace(main.Position - city:GetPivot().Position).Z
	check("an open leaf swings into the city", open > inward + 2, string.format("%.1f -> %.1f", inward, open))
	Gate.setDoors(0, city)
	check("a shut leaf is back in place", (main.Position - shut.Position).Magnitude < 0.05)
	local saved = Gate.state.recs
	local up = { hum = { Health = 50 }, root = main }
	local down = { dead = true, hum = { Health = 0 }, root = main }
	Gate.state.recs = { up, down }
	check("v49: the gate counts only the wave still standing", Gate.alive() == 1, Gate.alive())
	Gate.state.recs = saved
	city:Destroy()
end

local root = Instance.new("Frame")
local r = SummaryPanel.build(root, false)
check("no stay button", r.stay == nil and r.home ~= nil)
check("home counts down", SummaryPanel.homeText(9.1) == "RETURN TO THE HAN (10)" and SummaryPanel.homeText(nil) == "RETURN TO THE HAN")
root:Destroy()

print(table.concat(results, "\n"))
print(#results .. " checks, " .. failed .. " failed")
