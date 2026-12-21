--!strict
-- Oasis traders (step 8b). Each oasis pays less than the city for goods, so selling early is safe silver and
-- carrying goods to the end is the gamble. Selling many of one thing at one trader drops its price. Traders also
-- sell what keeps a caravan moving: camel feed, water and a few tools.
local Items = require(script.Parent.Items)

local Trade = {}

Trade.REACH = 14
Trade.COOLDOWN = 0.25
Trade.GLUT = 0.88 -- each one of a kind already sold here: price x this
Trade.MIN_PRICE = 1

-- share of the city price a trader pays, and how dear its supplies are
Trade.PLACES = {
	WellOasis = { title = "Well Oasis Trader", pays = 0.5, dear = 1 },
	MarketOasis = { title = "Bazaar Trader", pays = 0.75, dear = 1.1 },
	MillOasis = { title = "Mill Trader", pays = 0.6, dear = 0.85 },
	-- v39 the wandering merchant met on the road now and then: takes only goods, pays above the city, and sells
	-- nothing but his rare things
	Wanderer = {
		title = "Zahir the Wanderer",
		line = "Rare things from far roads. I buy only goods, and I pay well.",
		pays = 1.3,
		dear = 1,
		goodsOnly = true,
		stock = {
			{ id = "OilLamp", price = 120 },
			{ id = "Hourglass", price = 160 },
			{ id = "Goggles", price = 180 },
			{ id = "Whip", price = 200 },
			{ id = "GoldSkin", price = 240 },
		},
	},
}

Trade.BUY = {
	{ id = "FeedSack", price = 10 },
	{ id = "DryGrass", price = 3 },
	{ id = "Waterskin", price = 8 },
	{ id = "WaterBarrel", price = 22 },
	{ id = "Dates", price = 4 },
	{ id = "Bandage", price = 9 },
	{ id = "Medicine", price = 16 },
	{ id = "Torch", price = 5 },
	{ id = "Firewood", price = 4 },
	{ id = "Shovel", price = 14 },
	{ id = "CactusTap", price = 18 },
	{ id = "Tent", price = 30 },
	{ id = "Club", price = 10 },
	{ id = "Scimitar", price = 45 },
	{ id = "Flintlock", price = 95 },
	{ id = "Ammo", price = 7 },
}

-- the city's middle price for a thing (trade goods have a range)
function Trade.base(id: string): number
	local it = Items.BY_ID[id]
	local v: any = it and it.value or 0
	if type(v) == "table" then
		return math.floor((v[1] + v[2]) / 2)
	end
	return v
end

-- what a trader sells: its own stock, else the oasis supplies
function Trade.stock(place: string): { { id: string, price: number } }
	local p: any = Trade.PLACES[place]
	return if p and p.stock then p.stock else Trade.BUY
end

-- will this trader take this thing at all
function Trade.takes(id: string, place: string): boolean
	local p: any = Trade.PLACES[place]
	return p ~= nil and Items.BY_ID[id] ~= nil and (not p.goodsOnly or Trade.isGoods(id))
end

-- mul: the seller's own bargaining (the Merchant class)
function Trade.sellPrice(id: string, place: string, sold: number?, mul: number?): number
	local p: any = Trade.PLACES[place]
	if not p or not Items.BY_ID[id] or not Trade.takes(id, place) then
		return 0
	end
	local v = Trade.base(id) * p.pays * Trade.GLUT ^ (sold or 0) * (mul or 1)
	return math.max(Trade.MIN_PRICE, math.floor(v + 0.5))
end

function Trade.buyPrice(id: string, place: string): number?
	local p: any = Trade.PLACES[place]
	if not p then
		return nil
	end
	for _, b in Trade.stock(place) do
		if b.id == id then
			return math.max(1, math.floor(b.price * p.dear + 0.5))
		end
	end
	return nil
end

-- the goods worth selling in one go (trade goods and relics, not the supplies you live on)
function Trade.isGoods(id: string): boolean
	local it = Items.BY_ID[id]
	return it ~= nil and (it.group == "Trade" or it.group == "Relic")
end

return Trade
