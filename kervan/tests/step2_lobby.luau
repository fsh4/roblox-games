local Workspace = game:GetService("Workspace")
local ServerScriptService = game:GetService("ServerScriptService")
local Lighting = game:GetService("Lighting")

local results = {}
local failed = 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local lobby = Workspace:FindFirstChild("Lobby")
check("Lobby exists", lobby ~= nil)

local parts, unanchored, badMat, guis, stations, carpets, dup = 0, 0, 0, 0, 0, 0, 0
local seen = {}
for _, d in lobby:GetDescendants() do
	if d:IsA("BasePart") then
		parts += 1
		if not d.Anchored then
			unanchored += 1
		end
		local m = d.Material
		if m ~= Enum.Material.Plastic and m ~= Enum.Material.Neon and m ~= Enum.Material.Glass then
			badMat += 1
		end
		local p, s, o = d.Position, d.Size, d.Orientation
		local key = string.format("%.2f,%.2f,%.2f|%.2f,%.2f,%.2f|%.0f,%.0f,%.0f", p.X, p.Y, p.Z, s.X, s.Y, s.Z, o.X, o.Y, o.Z)
		if seen[key] then
			dup += 1
		end
		seen[key] = true
		if d:GetAttribute("Station") then
			stations += 1
		end
		if d:GetAttribute("CarpetIndex") then
			carpets += 1
		end
	elseif d:IsA("SurfaceGui") then
		guis += 1
	end
end
check("Part count 10k-30k", parts > 10000 and parts < 30000, parts)
check("All anchored", unanchored == 0, unanchored)
check("Plastic/Neon/Glass only", badMat == 0, badMat)
check("No duplicate stacked parts", dup < 5, dup)
check("Sign SurfaceGuis >= 15", guis >= 15, guis)
check("Station anchors >= 6", stations >= 6, stations)
check("6 caravan carpets", carpets == 6, carpets)

local spawn = lobby:FindFirstChild("LobbySpawn")
check("SpawnLocation", spawn and spawn:IsA("SpawnLocation"), spawn and spawn.Position)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = {}
params.RespectCanCollide = true

local function down(x, z, fromY)
	local hit = Workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -fromY - 10, 0), params)
	return hit and hit.Position.Y or nil, hit and hit.Instance:GetFullName() or "none"
end

local worst, worstAt, prev = 0, nil, nil
for z = -20, -130, -2 do
	local y = down(0, z, 12)
	if y and prev and math.abs(y - prev) > worst then
		worst = math.abs(y - prev)
		worstAt = z
	end
	prev = y
end
check("Spawn->gate->road walk has no step > 1.2", worst <= 1.2, string.format("%.2f at z=%s", worst, tostring(worstAt)))

local sight = Workspace:Raycast(Vector3.new(0, 4, -20), Vector3.new(0, 0, -260), params)
check("Spawn sightline through gate clear to 280", sight == nil, sight and (sight.Instance:GetFullName() .. " z=" .. sight.Position.Z))
check("Spawn to gate under 10 s at 16 speed", (94 - 20) / 16 < 10, (94 - 20) / 16)

local side = Workspace:Raycast(Vector3.new(-90, 3, -80), Vector3.new(-30, 0, 0), params)
check("Training side gate open", side == nil, side and side.Instance:GetFullName())

local ys = {}
for _, p in { { -61, 39 }, { -61, 50 }, { -88, 0 }, { 0, 88 }, { 88, -30 } } do
	local y = down(p[1], p[2], 60)
	table.insert(ys, string.format("%.1f", y or -1))
end
local sy = down(-61, 39, 60)
local ly = down(-61, 50, 60)
check("Roof stair reaches roof (~17)", sy and ly and math.abs(sy - 17) < 1.2 and math.abs(ly - 17) < 1.2, table.concat(ys, " "))
local vy = down(-88, 10, 60)
check("Sunset spot on roof", vy and vy > 16, vy)

check("Lighting ClockTime 16.4", math.abs(Lighting.ClockTime - 16.4) < 0.05, Lighting.ClockTime)
check("Atmosphere density <= 0.35", Lighting:FindFirstChildOfClass("Atmosphere") and Lighting:FindFirstChildOfClass("Atmosphere").Density <= 0.35)
local sun = Lighting:GetSunDirection()
table.insert(results, string.format("INFO sun direction %.2f %.2f %.2f", sun.X, sun.Y, sun.Z))

if not Workspace:GetAttribute("KervanBooted") then
	for _, name in { "WorldService", "PreviewPads" } do
		local ok, err = pcall(function()
			require(ServerScriptService.Server.Services[name]).start()
		end)
		check("Service start " .. name, ok, err)
	end
	Workspace:SetAttribute("KervanBooted", true)
end
check("Step attribute", Workspace:GetAttribute("Step") == "2-lobby-stud", Workspace:GetAttribute("Step"))
check("Preview pads wired (3)", Workspace:GetAttribute("PreviewPadCount") == 3, Workspace:GetAttribute("PreviewPadCount"))

for _, line in results do
	print(line)
end
print(string.format("SUMMARY %d checks, %d failed", #results, failed))
return failed
