local Services = script.Parent:WaitForChild("Services")

local order = { "WorldService", "DataService", "PlayerService", "JourneyService", "LobbyService", "LeaderboardService", "ShopService", "CamelService", "KatarService", "CargoService", "TradeService", "RoadService", "WeatherService", "CampService", "WaterService", "LifeService", "ProgressService", "TallyService", "ClassLookService", "EnemyService", "GateService", "SecretService", "WandererService", "MoundService", "HazardService", "StoreService", "GroupService", "NameTagService", "PropMeshService", "CaravanServers", "BotService", "AdminService" }

for _, name in order do
	local module = require(Services:WaitForChild(name))
	local ok, err = pcall(module.start)
	if not ok then
		warn("[Kervan] " .. name .. " failed: " .. tostring(err))
	end
end

workspace:SetAttribute("KervanBooted", true)
