--!strict
local AnalyticsService = game:GetService("AnalyticsService")

local Track = {}

local steps = { "Joined", "Loaded", "Grabbed", "Leaped", "Landed", "FirstEnd", "SecondRun", "ThirdGoal", "FifthRun", "Savanna", "FirstRebirth", "FirstEgg" }
local order: { [string]: number } = {}
for index, name in steps do
	order[name] = index
end
local done: { [Player]: { [string]: boolean } } = {}

function Track.step(player: Player, name: string)
	local mine = done[player]
	if not mine then
		mine = {}
		done[player] = mine
	end
	if mine[name] or not order[name] then
		return
	end
	mine[name] = true
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, order[name], name)
	end)
end

function Track.event(player: Player, name: string, value: number?)
	pcall(function()
		AnalyticsService:LogCustomEvent(player, name, value or 1)
	end)
end

function Track.coins(player: Player, amount: number, balance: number, why: string)
	if math.abs(amount) < 1 then
		return
	end
	pcall(function()
		AnalyticsService:LogEconomyEvent(
			player,
			if amount > 0 then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
			"Coins",
			math.abs(amount),
			balance,
			if why == "Pack" then Enum.AnalyticsEconomyTransactionType.IAP.Name elseif amount > 0 then Enum.AnalyticsEconomyTransactionType.Gameplay.Name else Enum.AnalyticsEconomyTransactionType.Shop.Name,
			why
		)
	end)
end

function Track.gone(player: Player)
	done[player] = nil
end

return Track
