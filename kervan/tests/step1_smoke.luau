local Workspace = game:GetService("Workspace")
local ServerScriptService = game:GetService("ServerScriptService")

local results = {}
local failed = 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail and (" -> " .. tostring(detail)) or ""))
end

local function partCount(root)
	local n = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

local lobby = Workspace:FindFirstChild("Lobby")
local road = Workspace:FindFirstChild("RoadPreview")
check("Lobby exists", lobby ~= nil)
check("RoadPreview exists", road ~= nil)
check("Lobby parts > 200", lobby and partCount(lobby) > 200, lobby and partCount(lobby))
check("Road parts > 80", road and partCount(road) > 80, road and partCount(road))
check("JourneyKit in ServerStorage", game:GetService("ServerStorage"):FindFirstChild("JourneyKit") ~= nil)
check("Boot script present", ServerScriptService:FindFirstChild("Server") and ServerScriptService.Server:FindFirstChild("Boot") ~= nil)

local spawn = lobby and lobby:FindFirstChild("LobbySpawn")
check("SpawnLocation", spawn and spawn:IsA("SpawnLocation"), spawn and spawn.Position)

local unanchored, nonPlastic = 0, 0
for _, root in { lobby, road } do
	if root then
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") then
				if not d.Anchored then
					unanchored += 1
				end
				if d.Material ~= Enum.Material.Plastic and d.Material ~= Enum.Material.Neon then
					nonPlastic += 1
				end
			end
		end
	end
end
check("All anchored", unanchored == 0, unanchored)
check("All Plastic/Neon", nonPlastic == 0, nonPlastic)

local function rayDown(x, z, fromY)
	local hit = Workspace:Raycast(Vector3.new(x, fromY or 200, z), Vector3.new(0, -400, 0))
	return hit and hit.Position.Y, hit and hit.Instance:GetFullName()
end
local y = rayDown(0, -14)
check("Spawn floor ~y2.6", y and math.abs(y - 2.6) < 0.5, y)
local gy, gname = rayDown(0, 100, 12)
check("Gate passage walkable (y~2)", gy and gy < 3, tostring(gy) .. " " .. tostring(gname))
local py = rayDown(0, 150)
check("Plaza lane y~2", py and math.abs(py - 2) < 0.6, py)
local wy, wname = rayDown(-97, 66, 12)
check("West wall exit open", wy and wy < 3, tostring(wy) .. " " .. tostring(wname))

local blockCast = Workspace:Raycast(Vector3.new(0, 5, -14), Vector3.new(0, 0, 120))
check("Spawn sightline to gate clear", blockCast == nil or blockCast.Position.Z > 108, blockCast and blockCast.Instance:GetFullName())

check("Lighting ClockTime golden hour", math.abs(game.Lighting.ClockTime - 17.2) < 0.1, game.Lighting.ClockTime)
check("Atmosphere present", game.Lighting:FindFirstChildOfClass("Atmosphere") ~= nil)

if not Workspace:GetAttribute("KervanBooted") then
	for _, name in { "WorldService", "PreviewPads" } do
		local ok, err = pcall(function()
			require(ServerScriptService.Server.Services[name]).start()
		end)
		check("Service start " .. name, ok, err)
	end
	Workspace:SetAttribute("KervanBooted", true)
end
check("Boot ran", Workspace:GetAttribute("KervanBooted") == true)
check("Preview pads wired (3)", Workspace:GetAttribute("PreviewPadCount") == 3, Workspace:GetAttribute("PreviewPadCount"))

for _, line in results do
	print(line)
end
print(string.format("SUMMARY %d checks, %d failed", #results, failed))
return failed
