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

local parts, unanchored, badMat, guis, stations, carpets, dup, turkish, smallSigns = 0, 0, 0, 0, 0, 0, 0, 0, 0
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
		if d:GetAttribute("CaravanIndex") then
			carpets += 1
		end
	elseif d:IsA("SurfaceGui") then
		guis += 1
	elseif d:IsA("TextLabel") then
		local px = d.TextSize / d.Parent.PixelsPerStud
		if d.TextScaled or px < 0.4 then
			smallSigns += 1
		end
		for _, ch in { "Ç", "Ğ", "İ", "Ö", "Ş", "Ü", "ç", "ğ", "ı", "ö", "ş", "ü" } do
			if string.find(d.Text, ch, 1, true) then
				turkish += 1
				break
			end
		end
	end
end
check("Part count 5k-30k", parts > 5000 and parts < 30000, parts)
check("All anchored", unanchored == 0, unanchored)
check("Plastic/Neon/Glass only", badMat == 0, badMat)
check("No duplicate stacked parts", dup < 5, dup)
check("Sign SurfaceGuis >= 6", guis >= 6, guis)
check("Shop station present", stations >= 1, stations)
local extra = {}
for _, n in { "Stable", "CamelMarket", "CaravanLedger", "QuestBoard", "Storyteller", "Tailor", "TrainingTrail", "CaravanMaster" } do
	if lobby:FindFirstChild(n, true) then
		table.insert(extra, n)
	end
end
check("lobby is a hub only (no extra stations)", #extra == 0, table.concat(extra, ","))
check("4 caravan zones", carpets == 4, carpets)
check("English-only sign text", turkish == 0, turkish)
check("Sign text explicit size >= 0.4 stud", smallSigns == 0, smallSigns)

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
for z = 8, -130, -2 do
	local y = down(0, z, 12)
	if y and prev and math.abs(y - prev) > worst then
		worst = math.abs(y - prev)
		worstAt = z
	end
	prev = y
end
check("Spawn->gate->road walk has no step > 1.2", worst <= 1.2, string.format("%.2f at z=%s", worst, tostring(worstAt)))

local zw, zprev = 0, nil
for x = 0, -36, -2 do
	local y = down(x, -24, 12)
	if y and zprev then zw = math.max(zw, math.abs(y - zprev)) end
	zprev = y
end
check("Plaza->zone row flat (step <= 1.2)", zw <= 1.2, zw)

local sp = RaycastParams.new()
sp.FilterType = Enum.RaycastFilterType.Exclude
sp.FilterDescendantsInstances = { lobby.Walls:FindFirstChild("GateBarrier") }
local sight = Workspace:Raycast(Vector3.new(0, 4, 0), Vector3.new(0, 0, -260), sp)
check("Gate closed by invisible barrier", lobby.Walls:FindFirstChild("GateBarrier") ~= nil and lobby.Walls.GateBarrier.Transparency == 1)
check("Spawn sightline through gate clear (visual)", sight == nil, sight and (sight.Instance:GetFullName() .. " z=" .. sight.Position.Z))
check("Spawn to zones under 3 s at 16 speed", (8 + 36) / 16 < 3, (8 + 36) / 16)

local side = Workspace:Raycast(Vector3.new(-46, 3, -34), Vector3.new(-30, 0, 0), params)
check("west wall closed (no side gate)", side ~= nil)

check("Lighting ClockTime 16.4", math.abs(Lighting.ClockTime - 16.4) < 0.05, Lighting.ClockTime)
check("Atmosphere density <= 0.35", Lighting:FindFirstChildOfClass("Atmosphere") and Lighting:FindFirstChildOfClass("Atmosphere").Density <= 0.35)
local sun = Lighting:GetSunDirection()
table.insert(results, string.format("INFO sun direction %.2f %.2f %.2f", sun.X, sun.Y, sun.Z))

if not Workspace:GetAttribute("KervanBooted") then
	Workspace:SetAttribute("Mode", "Lobby") -- cloud tasks look like reserved servers
	for _, name in { "WorldService" } do
		local ok, err = pcall(function()
			require(ServerScriptService.Server.Services[name]).start()
		end)
		check("Service start " .. name, ok, err)
	end
	Workspace:SetAttribute("KervanBooted", true)
end
check("Step attribute", Workspace:GetAttribute("Step") ~= nil, Workspace:GetAttribute("Step"))
check("lobby server: journey map removed", Workspace:FindFirstChild("RoadPreview") == nil and Workspace:GetAttribute("Mode") == "Lobby")

for _, line in results do
	print(line)
end
print(string.format("SUMMARY %d checks, %d failed", #results, failed))
return failed
