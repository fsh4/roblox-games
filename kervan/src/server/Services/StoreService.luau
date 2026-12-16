-- Robux purchases (8d2). One ProcessReceipt for the whole game, on every server: the receipt is granted first and
-- only then marked done, and each PurchaseId is kept in the profile so a retry never grants twice.
-- Self Revive: on a journey, a fallen player who has not used one this caravan gets up at once; anywhere else (or if a
-- friend got them up while the purchase window was open) it is saved as a revive credit for the next fall.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)

local StoreService = {}
StoreService.KEEP = 40 -- receipts remembered per profile

local DataService, LifeService
local remotes

local function notify(player, kind, title, text, icon)
	if remotes and typeof(player) == "Instance" and player.Parent then
		remotes.Notify:FireClient(player, kind, title, text, icon)
	end
end

-- grant functions return what happened ("used" / "saved"); an error means try again later
StoreService.GRANT = {
	[Config.PRODUCTS.SelfRevive] = function(player)
		if Config.isJourney() and LifeService and LifeService.canSelf(player) and LifeService.selfRevive(player) then
			return "used"
		end
		DataService.change(player, function(d)
			d.ReviveCredits += 1
		end)
		notify(player, "good", "Revive saved", "it is used the next time you fall", "check")
		return "saved"
	end,
}

function StoreService.playerOf(userId: number)
	return Players:GetPlayerByUserId(userId)
end

function StoreService.processReceipt(info)
	local player = StoreService.playerOf(info.PlayerId)
	if not player or not DataService.isLoaded(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local d = DataService.get(player)
	if table.find(d.Receipts, info.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local grant = StoreService.GRANT[info.ProductId]
	if not grant then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, err = pcall(grant, player)
	if not ok then
		warn("[Kervan] purchase grant failed: " .. tostring(err))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	DataService.change(player, function(p)
		table.insert(p.Receipts, info.PurchaseId)
		while #p.Receipts > StoreService.KEEP do
			table.remove(p.Receipts, 1)
		end
	end)
	if typeof(player) == "Instance" and DataService.save and not DataService.save(player, false) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function StoreService.promptRevive(player)
	local ok, err = pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, player, Config.PRODUCTS.SelfRevive)
	if not ok then
		warn("[Kervan] revive prompt failed: " .. tostring(err))
	end
end

function StoreService.start()
	remotes = Net.server()
	DataService = require(script.Parent.DataService)
	LifeService = require(script.Parent.LifeService)
	LifeService.prompt = StoreService.promptRevive
	MarketplaceService.ProcessReceipt = StoreService.processReceipt
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, bought)
		if productId == Config.PRODUCTS.SelfRevive and not bought then
			LifeService.hold(10)
		end
	end)
end

return StoreService
