-- v37 cloud test: the Sand King's den. It lies far out in the dunes on some roads only, never twice; it is big and
-- open through the mouth so players walk in; it holds chests, torches and gold eyes; its keepers (jackals and
-- raiders) appear once, by day too, when someone comes near.
-- Run: python3 tools/cloud.py run tests/step29_den.luau <version>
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

local Journey = require(ReplicatedStorage.Shared.Journey)
local Services = ServerScriptService.Server.Services
local SEC = Journey.SECRET

local inBuildings = false
for _, e in Journey.BUILDINGS do
	if e[1] == SEC.kind then
		inBuildings = true
	end
end
check("the den is not a roadside building", not inBuildings)

local found, twice, near, early, offBand = 0, 0, 0, 0, 0
local minOut = math.huge
for seed = 1, 30 do
	local plan = Journey.plan(Journey.spine(seed), seed)
	local n = 0
	for _, p in plan.places do
		if p.kind == SEC.kind then
			n += 1
			local out = math.abs(p.lat) - p.r
			minOut = math.min(minOut, out)
			if out < 140 then
				near += 1
			end
			if p.s < SEC.km[1] * Journey.KM - 1 or p.s > SEC.km[2] * Journey.KM + 1 then
				offBand += 1
			end
		end
	end
	if n > 0 then
		found += 1
		if plan.secret == nil then
			early += 1
		end
	end
	if n > 1 then
		twice += 1
	end
end
check("the den turns up on some roads", found >= 8 and found <= 28, found)
check("never twice on one road", twice == 0, twice)
check("far out in the dunes", near == 0, string.format("%.0f studs past its edge", minOut))
check("in the middle of the road", offBand == 0, offBand)
check("the plan points at it", early == 0)

local kit = ServerStorage:FindFirstChild("JourneyKit")
local region = kit and kit:FindFirstChild("Region1")
local tpl = region and region:FindFirstChild("SandKing_1")
check("kit has the den", tpl ~= nil)
if tpl then
	local den = tpl:Clone() :: Model
	den:PivotTo(CFrame.new(0, 0, 3000))
	den.Parent = Workspace
	local size = den:GetExtentsSize()
	check("the den is huge: a great dune with the head rising high", size.X >= 150 and size.Z >= 150 and size.Y >= 70, string.format("%.0f x %.0f x %.0f", size.X, size.Y, size.Z))
	local roles, chests, torches, eyes = { Jackal = 0, Raider = 0 }, 0, 0, 0
	for _, c in den:GetChildren() do
		if c.Name == "Guard" then
			local r = c:GetAttribute("Role")
			roles[r] = (roles[r] or 0) + 1
		elseif c.Name == "Chest" then
			chests += 1
		elseif c.Name == "Torch" then
			torches += 1
		elseif c.Name == "Eye" then
			eyes += 1
		end
	end
	check("jackal and raider spots inside", roles.Jackal >= 3 and roles.Raider >= 3, roles.Jackal .. "/" .. roles.Raider)
	check("treasure chests inside", chests >= 3, chests)
	check("torches light the way, nothing glows outside", torches >= 8 and eyes == 0, torches .. "/" .. eyes)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { den }
	local pv = den:GetPivot()
	local function clear(x0, z0, x1, z1, y)
		local a = pv:PointToWorldSpace(Vector3.new(x0, y, z0))
		local b = pv:PointToWorldSpace(Vector3.new(x1, y, z1))
		local hit = Workspace:Raycast(a, b - a, params)
		while hit and not hit.Instance.CanCollide do
			local nxt = hit.Position + (b - a).Unit * 0.05
			hit = Workspace:Raycast(nxt, b - nxt, params)
		end
		return hit == nil, hit and hit.Instance.Name
	end
	local okA, byA = clear(-30, -96, -30, -52, 3)
	local okB, byB = clear(-34, -50, -4, -50, 3)
	local okC, byC = clear(0, -54, 0, -10, 3)
	check("the tunnel runs in from the dune's foot", okA, byA)
	check("it turns along inside the dune", okB, byB)
	check("and opens into the tomb hall", okC, byC)
	check("the dune is solid above the tunnel", not clear(-30, -100, -30, -52, 18))

	Workspace:SetAttribute("Mode", "Journey")
	local ES = require(Services.EnemyService)
	ES.manual = true
	pcall(ES.start)
	local Secret = require(Services.SecretService)
	Secret.dress(den)
	local lit = 0
	for _, c in den:GetChildren() do
		local l = c:FindFirstChildOfClass("PointLight")
		if c.Name == "Torch" and l and l.Shadows and l.Range <= 16 then
			lit += 1
		end
	end
	check("torch light stays inside (short, with shadows)", lit == torches, lit)
	local j1, r1 = Secret.counts(1)
	local j6, r6 = Secret.counts(6)
	check("a lone player meets a few keepers", j1 == 3 and r1 == 2, j1 .. "/" .. r1)
	check("a full party meets more, capped", j6 == 5 and r6 == 4, j6 .. "/" .. r6)
	local made = Secret.wake(den)
	check("the keepers appear", made and made.jackals >= 3 and made.raiders >= 2, made and (made.jackals .. "/" .. made.raiders))
	local again = Secret.wake(den)
	check("only once a run", again == made)
	local inside, low = 0, 0
	for _, p in (made and made.at or {}) do
		local loc = pv:PointToObjectSpace(p)
		local hall = math.abs(loc.X) < 28 and loc.Z > -35 and loc.Z < 25
		local tunnel = loc.X > -35 and loc.X < 5 and loc.Z > -85 and loc.Z < -35
		if hall or tunnel then
			inside += 1
		end
		if loc.Y < 8 then
			low += 1
		end
	end
	check("they stand on the den's floor, not its roof", low == #(made and made.at or {}), low)
	check("they wait inside the den", inside >= 5, inside)
	den:Destroy()
end

print(table.concat(results, "\n"))
print(#results .. " checks, " .. failed .. " failed")
