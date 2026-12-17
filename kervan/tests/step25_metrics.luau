-- v33 cloud test: analytics hooks. The Metrics module loads, its custom field keys and transaction types are real
-- engine enums, the road funnel steps are in order, and calls for stand-ins (bots, tests) are skipped without errors.
-- Run: python3 tools/cloud.py run tests/step25_metrics.luau <version>
local ServerScriptService = game:GetService("ServerScriptService")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Services = ServerScriptService.Server.Services
local okReq, Metrics = pcall(require, Services.Metrics)
check("metrics loads", okReq, not okReq and Metrics or nil)
if okReq then
	check("custom field key exists", pcall(function()
		return Enum.AnalyticsCustomFieldKeys.CustomField01.Name
	end))
	check("transaction types exist", pcall(function()
		return Enum.AnalyticsEconomyTransactionType.Gameplay.Name .. Enum.AnalyticsEconomyTransactionType.Shop.Name
	end))
	local ordered = true
	for i = 2, #Metrics.ROAD do
		if Metrics.ROAD[i].km <= Metrics.ROAD[i - 1].km then
			ordered = false
		end
	end
	check("road steps ascend", ordered)
	check("city is the last road step", Metrics.ROAD_CITY == #Metrics.ROAD + 1)
	local fake = { Name = "Bot", UserId = -1 }
	local ok, err = pcall(function()
		Metrics.onboard(fake, "Lobby")
		Metrics.road(fake, 12)
		Metrics.night({ fake })
		Metrics.finish(fake, "arrived", 36)
		Metrics.death(fake, "jackal", 4)
		Metrics.silver(fake, 50, 100, "Gameplay", "Sell:Dates")
		Metrics.forget(fake)
	end)
	check("stand-ins are skipped", ok, err)
	check("unknown onboarding step ignored", pcall(Metrics.onboard, fake, "Nope"))
end

for _, name in { "PlayerService", "LobbyService", "TallyService", "RoadService", "LifeService", "TradeService", "ShopService", "ProgressService" } do
	local okS, e = pcall(require, Services[name])
	check(name .. " loads with metrics", okS, not okS and e or nil)
end

print(table.concat(results, "\n"))
print(string.format("%d checks, %d failed", #results, failed))
return string.format("%d checks, %d failed", #results, failed)
