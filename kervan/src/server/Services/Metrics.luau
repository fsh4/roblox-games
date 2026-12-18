-- Roblox analytics for the Creator Hub dashboards: the first-time onboarding funnel, a per-caravan road funnel,
-- the silver economy (sources and sinks), deaths and how each road ended. Bots and test stand-ins are skipped,
-- and a failed log never breaks the game.
local AnalyticsService = game:GetService("AnalyticsService")

local Metrics = {}

Metrics.ONBOARD = { Lobby = 1, Launched = 2, Journey = 3, FirstKm = 4, FirstNight = 5, City = 6 }
Metrics.ROAD = { { km = 0, name = "Start" }, { km = 1, name = "1 km" }, { km = 10, name = "Well oasis" }, { km = 20, name = "Bazaar oasis" }, { km = 30, name = "Mill oasis" } }
Metrics.ROAD_CITY = #Metrics.ROAD + 1
Metrics.CURRENCY = "Silver"

local onboarded = {}
local roadStep = {}

local function real(player): boolean
	return typeof(player) == "Instance" and player:IsA("Player") and player.Parent ~= nil and player.UserId > 0
end

local function field(i: number): string
	return Enum.AnalyticsCustomFieldKeys["CustomField0" .. i].Name
end

local function safe(fn, ...)
	local ok, err = pcall(fn, AnalyticsService, ...)
	if not ok then
		warn("[Kervan] analytics: " .. tostring(err))
	end
end

function Metrics.onboard(player, name: string)
	local step = Metrics.ONBOARD[name]
	if not step or not real(player) then
		return
	end
	local done = onboarded[player] or {}
	onboarded[player] = done
	if done[step] then
		return
	end
	done[step] = true
	safe(AnalyticsService.LogOnboardingFunnelStepEvent, player, step, name)
end

local function roadLog(player, step: number, name: string)
	safe(AnalyticsService.LogFunnelStepEvent, player, "Road", game.JobId ~= "" and game.JobId or "studio", step, name)
end

function Metrics.road(player, km: number)
	if not real(player) then
		return
	end
	local at = roadStep[player] or 0
	for i = at + 1, #Metrics.ROAD do
		if km < Metrics.ROAD[i].km then
			break
		end
		roadStep[player] = i
		roadLog(player, i, Metrics.ROAD[i].name)
		if Metrics.ROAD[i].km >= 1 then
			Metrics.onboard(player, "FirstKm")
		end
	end
end

function Metrics.night(players)
	for _, p in players do
		Metrics.onboard(p, "FirstNight")
	end
end

function Metrics.finish(player, how: string, km: number)
	if not real(player) then
		return
	end
	Metrics.road(player, km)
	if how == "arrived" then
		roadLog(player, Metrics.ROAD_CITY, "City")
		Metrics.onboard(player, "City")
	end
	safe(AnalyticsService.LogCustomEvent, player, "RoadEnd", math.floor(km * 10) / 10, { [field(1)] = how })
end

function Metrics.death(player, cause: string?, km: number?)
	if not real(player) then
		return
	end
	safe(AnalyticsService.LogCustomEvent, player, "Death", math.floor((km or 0) * 10) / 10, { [field(1)] = cause or "unknown" })
end

-- delta > 0: silver earned, delta < 0: silver spent. kind is a Roblox transaction type name (Gameplay, Shop, ...)
function Metrics.silver(player, delta: number, balance: number, kind: string, sku: string?)
	if not real(player) or delta == 0 then
		return
	end
	local flow = if delta > 0 then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink
	safe(AnalyticsService.LogEconomyEvent, player, flow, Metrics.CURRENCY, math.abs(delta), balance, kind, sku)
end

function Metrics.forget(player)
	onboarded[player] = nil
	roadStep[player] = nil
end

return Metrics
