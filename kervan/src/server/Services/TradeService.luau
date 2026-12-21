-- Step 8b: a trader at every oasis. Sell what you found for silver (less than the city pays, and less again for
-- each one of a kind already sold to that trader), buy feed, water and tools. Everything is checked here: you must
-- stand by the trader, your camel's load counts wherever the camel is (v49), and silver never goes negative.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Items = require(ReplicatedStorage.Shared.Items)
local Trade = require(ReplicatedStorage.Shared.Trade)
local Metrics = require(script.Parent.Metrics)

local TradeService = {}

local CargoService, CamelService, DataService, ShopService
local remotes
local traders = {} -- trader model -> place key
local soldAt = {} -- place key -> { [id] = how many sold here }
local open = {} -- player -> trader model
local last = {} -- player -> os.clock() of the last request
TradeService.IDLE_ANIM = "rbxassetid://507766388"

local function hrp(player)
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end

local function flatDist(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function near(player, trader)
	local root = hrp(player)
	local tr = trader and trader.Parent and trader:FindFirstChild("HumanoidRootPart")
	return root ~= nil and tr ~= nil and flatDist(root.Position, tr.Position) <= Trade.REACH
end

-- v49: the trader deals with your camel's load wherever the camel is (it only has to exist)
local function camelNear(player)
	local model = CamelService.ownedBy(player)
	return model ~= nil and model.Parent ~= nil and model:FindFirstChild("Root") ~= nil
end

local function silverOf(player)
	local d = DataService.get(player)
	return d and d.Silver or (player:GetAttribute("Silver") or 0)
end

-- what this player can sell here, and what the trader has
function TradeService.state(player, place, trader)
	local info = Trade.PLACES[place]
	local out = { place = place, title = info.title, line = info.line, goodsOnly = info.goodsOnly == true, silver = silverOf(player), sell = {}, buy = {} }
	local tr = trader and trader:FindFirstChild("HumanoidRootPart")
	out.pos = tr and tr.Position
	local sold = soldAt[place] or {}
	local kinds = { "Carry", "Bag" }
	if camelNear(player) then
		table.insert(kinds, "Camel")
	end
	for _, kind in kinds do
		local list = CargoService.holderOf(player, kind)
		for i, id in list or {} do
			if Trade.takes(id, place) then
				table.insert(out.sell, { from = kind, index = i, id = id, price = Trade.sellPrice(id, place, sold[id], player:GetAttribute("SellMul")) })
			end
		end
	end
	for _, b in Trade.stock(place) do
		table.insert(out.buy, { id = b.id, price = Trade.buyPrice(b.id, place) })
	end
	out.camel = camelNear(player)
	return out
end

local function pay(player, amount, sku)
	if DataService.get(player) then
		DataService.change(player, function(d)
			d.Silver += amount
		end)
	else
		player:SetAttribute("Silver", (player:GetAttribute("Silver") or 0) + amount)
	end
	if sku then
		Metrics.silver(player, amount, silverOf(player), if amount > 0 then Enum.AnalyticsEconomyTransactionType.Gameplay.Name else Enum.AnalyticsEconomyTransactionType.Shop.Name, sku)
	end
end

-- one sale; returns ok, id, price
function TradeService.sell(player, trader, from, index)
	local place = traders[trader]
	if not place or not near(player, trader) then
		return false, "far"
	end
	if from ~= "Bag" and from ~= "Carry" and from ~= "Camel" then
		return false, "from"
	end
	if from == "Camel" and not camelNear(player) then
		return false, "camel"
	end
	local list = CargoService.holderOf(player, from)
	local id = list and type(index) == "number" and list[index]
	if not id or not Trade.takes(id, place) then
		return false, "item"
	end
	soldAt[place] = soldAt[place] or {}
	local price = Trade.sellPrice(id, place, soldAt[place][id], player:GetAttribute("SellMul"))
	if CargoService.takeAt(player, from, index) ~= id then
		return false, "item"
	end
	soldAt[place][id] = (soldAt[place][id] or 0) + 1
	pay(player, price, "Sell:" .. id)
	if TradeService.onSold then
		TradeService.onSold(player, id, price)
	end
	if place == "Wanderer" and TradeService.onWanderer then
		TradeService.onWanderer(player)
	end
	return true, id, price
end

-- sell every trade good and relic you have here (arms, bag, and your camel's load)
function TradeService.sellGoods(player, trader)
	local place = traders[trader]
	if not place or not near(player, trader) then
		return false, 0, 0
	end
	local total, n = 0, 0
	for _, from in { "Carry", "Bag", "Camel" } do
		if from ~= "Camel" or camelNear(player) then
			local list = CargoService.holderOf(player, from)
			local i = 1
			while list and i <= #list do
				if Trade.isGoods(list[i]) then
					local ok, _, price = TradeService.sell(player, trader, from, i)
					if ok then
						total += price
						n += 1
					else
						i += 1
					end
				else
					i += 1
				end
			end
		end
	end
	return n > 0, total, n
end

-- one purchase; returns ok, where it went (or why not)
function TradeService.buy(player, trader, id)
	local place = traders[trader]
	if not place or not near(player, trader) then
		return false, "far"
	end
	local price = type(id) == "string" and Trade.buyPrice(id, place)
	if not price then
		return false, "item"
	end
	if silverOf(player) < price then
		return false, "silver"
	end
	local where = CargoService.give(player, id, { anyCamel = true })
	if not where then
		return false, "room"
	end
	pay(player, -price, "Buy:" .. id)
	if place == "Wanderer" and TradeService.onWanderer then
		TradeService.onWanderer(player)
	end
	return true, where, price
end

-- a trader stands at every TraderPoint of a loaded oasis
function TradeService.spawnTrader(point)
	local place = point:GetAttribute("Trader")
	if not place or not Trade.PLACES[place] or point:FindFirstChild("Trader") then
		return nil
	end
	local model = ShopService.buildMerchant(point)
	if not model then
		return nil
	end
	model.Name = "Trader"
	model:PivotTo(point.CFrame * CFrame.new(0, model:GetAttribute("ShownY") or 3, 0))
	model.Parent = point
	TradeService.register(model, place)
	return model
end

-- make an NPC a trader: the Trade prompt, the idle stance, the panel on use
function TradeService.register(model, place, opts)
	opts = opts or {}
	model:SetAttribute("HideDepth", 0)
	model:SetAttribute("Trader", place)
	local root = model.HumanoidRootPart
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "Trade"
	pr.ActionText = "Trade"
	pr.ObjectText = Trade.PLACES[place].title
	pr:SetAttribute("Short", "Trade")
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr.GamepadKeyCode = Enum.KeyCode.ButtonX
	pr.HoldDuration = 0
	pr.MaxActivationDistance = Trade.REACH - 2
	pr.RequiresLineOfSight = false
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.Parent = root
	traders[model] = place
	local hum = model:FindFirstChildOfClass("Humanoid")
	local animator = hum and (hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum))
	if animator and not opts.noIdle then
		local a = Instance.new("Animation")
		a.AnimationId = TradeService.IDLE_ANIM
		local ok, track = pcall(animator.LoadAnimation, animator, a)
		if ok and track then
			track.Looped = true
			track:Play()
		end
	end
	pr.Triggered:Connect(function(player)
		TradeService.open(player, model)
	end)
	model.Destroying:Connect(function()
		traders[model] = nil
	end)
	return pr
end

function TradeService.open(player, trader)
	if not traders[trader] or not near(player, trader) then
		return false
	end
	open[player] = trader
	if remotes and typeof(player) == "Instance" then
		remotes.Trade:FireClient(player, "state", TradeService.state(player, traders[trader], trader))
	end
	return true
end

local function onRequest(player, action, a, b)
	local now = os.clock()
	if last[player] and now - last[player] < Trade.COOLDOWN then
		return
	end
	last[player] = now
	local trader = open[player]
	if action == "close" or not trader then
		open[player] = nil
		return
	end
	local place = traders[trader]
	if not place or not near(player, trader) then
		open[player] = nil
		remotes.Trade:FireClient(player, "closed")
		return
	end
	local ok, x, y
	if action == "sell" then
		ok, x, y = TradeService.sell(player, trader, a, b)
		if ok then
			remotes.Trade:FireClient(player, "sold", x, y)
		end
	elseif action == "sellGoods" then
		ok, x, y = TradeService.sellGoods(player, trader)
		if ok then
			remotes.Trade:FireClient(player, "soldAll", y, x)
		end
	elseif action == "buy" then
		ok, x, y = TradeService.buy(player, trader, a)
		remotes.Trade:FireClient(player, if ok then "bought" else "refused", a, x, y)
	end
	remotes.Trade:FireClient(player, "state", TradeService.state(player, place, trader))
end

local function watch(folder)
	for _, d in folder:GetDescendants() do
		if d.Name == "TraderPoint" and d:IsA("BasePart") then
			task.spawn(TradeService.spawnTrader, d)
		end
	end
	folder.DescendantAdded:Connect(function(d)
		if d.Name == "TraderPoint" and d:IsA("BasePart") then
			task.defer(TradeService.spawnTrader, d)
		end
	end)
end

function TradeService.start()
	CargoService = require(script.Parent.CargoService)
	CamelService = require(script.Parent.CamelService)
	DataService = require(script.Parent.DataService)
	ShopService = require(script.Parent.ShopService)
	remotes = Net.server()
	if not Config.isJourney() then
		return
	end
	remotes.Trade.OnServerEvent:Connect(onRequest)
	task.spawn(function()
		local journey = Workspace:WaitForChild("Journey", 60)
		local sites = journey and journey:WaitForChild("Sites", 60)
		if sites then
			watch(sites)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		open[player] = nil
		last[player] = nil
	end)
end

TradeService.traders = traders
TradeService.soldAt = soldAt

return TradeService
