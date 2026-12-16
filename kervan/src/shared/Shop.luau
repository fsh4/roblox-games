-- Lobby shop: the supplies a caravan buys before the road, and what the merchant says.
local Shop = {}

Shop.MERCHANT = "Yusuf the Merchant"
Shop.MAX_EACH = 5
Shop.POP_RANGE = 16 -- he rises from behind the counter when a player comes this close
Shop.TALK_RANGE = 7 -- standing in front of the counter starts the conversation
Shop.LEAVE_RANGE = 11 -- walk this far away before he will greet you again
Shop.BUY_RANGE = 24 -- server check: buyers must be near the stall
Shop.COOLDOWN = 0.25

Shop.ITEMS = {
	{ id = "water", name = "Water Jug", price = 10, text = "Three days of water for one traveler." },
	{ id = "feed", name = "Feed Sack", price = 12, text = "Keeps a camel strong on the long road." },
	{ id = "rope", name = "Rope", price = 8, text = "Ties loads, pulls carts out of the sand." },
	{ id = "torch", name = "Torch", price = 6, text = "Light for the night road. Jackals fear it." },
	{ id = "bandage", name = "Bandage", price = 12, text = "Stops the bleeding after a bad fall." },
	{ id = "shovel", name = "Shovel", price = 15, text = "Digs out old wells and buried chests." },
	{ id = "padlock", name = "Padlock", price = 30, text = "Locks a saddlebag against thieves." },
	{ id = "bell", name = "Camel Bell", price = 20, text = "A lost camel follows its ring back home." },
}

Shop.BY_ID = {}
for i, it in Shop.ITEMS do
	it.slot = i
	Shop.BY_ID[it.id] = it
end

Shop.LINES = {
	greet = { "Welcome, traveler! The road is long. Are you ready for it?", "Ah, a new face! Come, come. Yusuf has all you need." },
	browse = { "Take a look. Every piece is ready for the desert.", "Only the best goods from three cities." },
	bought = { "A fine choice! May it serve you well.", "Done! You will thank me in the dunes.", "Wise buy, friend. Wise buy." },
	poor = { "Your purse is too light for that one, friend.", "Ah... come back with more silver." },
	full = { "You cannot carry more of those!", "Enough of that one, friend. Your camel will complain." },
	bye = { "Safe roads, traveler!", "May the wells be full on your way!" },
	hello = { "Psst! Traveler! Over here!", "Supplies! Fresh supplies!" },
	classes = { "Every road wants a different traveller. Who are you?", "A good trade makes a good journey." },
	camels = { "Look at them! The finest camels from three deserts.", "A strong camel is half the road, friend." },
	outfit = { "A wise choice! The road will feel it.", "Ha! Now you look like a real caravaneer.", "May it carry you far!" },
	take = { "Good, that one goes with you.", "Done. It waits for you at the start." },
	rank = { "Not yet, friend. Earn your name on the road first.", "The road decides who is ready. Come back later." },
}

-- what Yusuf says when a breed, a piece of gear or a class comes onto the showroom table
Shop.ITEM_LINES = {
	Desert = "The Desert Camel. Not fast, not proud, but it never gives up on you.",
	Hejin = "A racing hejin! Light as the wind. It carries less, but nobody catches you.",
	Hauler = "The Highland Hauler. Thick wool, broad back. It walks slow and carries a house.",
	Royal = "The White Royal... a camel for sultans. Fast, hardy, and it eats like a bird.",
	Bell = "Hang this bell on its neck and your camel hears you from far away.",
	Cover = "A good saddle cover. Heavy loads sit easy on its back.",
	Saddlebags = "Big saddlebags! Four more slots for your trade goods.",
	Traveler = "The Traveler. Nothing special, but an extra waterskin never hurt anyone.",
	Cameleer = "A Cameleer knows camels. Yours will eat less and come when you call.",
	Scout = "The Scout runs far and fast. Good eyes, good legs.",
	Guard = "A Guard! Strong as a wall, and the cold hardly touches you.",
	Healer = "The Healer carries bandages and brings friends back from the sand.",
}

function Shop.line(kind: string): string
	local list = Shop.LINES[kind]
	return list[math.random(1, #list)]
end

-- server rule for one purchase; returns ok, reason ("item", "poor", "full")
function Shop.canBuy(silver: number, owned: number, id: any)
	local it = type(id) == "string" and Shop.BY_ID[id]
	if not it then
		return false, "item"
	end
	if owned >= Shop.MAX_EACH then
		return false, "full"
	end
	if silver < it.price then
		return false, "poor"
	end
	return true, it
end

return Shop
