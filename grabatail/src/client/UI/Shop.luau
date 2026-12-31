--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gloves = require(Shared.Gloves)
local Products = require(Shared.Products)
local Util = require(Shared.Util)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Odds = require(script.Parent.Odds)
local Shine = require(script.Parent.Shine)
local Tabs = require(script.Parent.Tabs)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Shop = {}
local me = Players.LocalPlayer
local panel = Modal.new("Shop", "Shop", "Shop", 1240, 790)
local list: ScrollingFrame = Kit.scroll(panel.Body, { Name = "List", Size = UDim2.new(1, 14, 1, 0) })
local page = "Gloves"
local DIM = Color3.fromHex("56607a")
local TITLES = { Gloves = "Glove Shop", Passes = "Passes", Coins = "Coins" }
local LOOKS = { Bare = "Grey", Garden = "Lime", Oven = "Red", Cowboy = "Orange", Boxing = "Red", Goo = "Teal", Diver = "Yellow", Claw = "Blue", Puppet = "Lime", King = "Yellow", Robot = "Teal", Rainbow = "Purple", Astro = "Blue", Dragon = "Purple", Phoenix = "Orange", Octopus = "Purple" }
Modal.purse(panel)

local function robux(price: number): string
	return utf8.char(0xE002) .. " " .. price
end
Shop.robux = robux

local function grid(w: number, h: number, gap: number)
	Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(w, h), CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
end

local function clear()
	list:ClearAllChildren()
	Kit.pad(list, 6, 8, 22, 18)
end

local function face(look: string, order: number, name: string): Frame
	local paint = Theme.Paint[look]
	local card = Kit.card(list, paint.Lip, 20, 5, { LayoutOrder = order, Name = name })
	local front = Kit.card(card, Theme.White, 20, 0, { Name = "Face", Size = UDim2.new(1, 0, 1, -8), ZIndex = 1 })
	Kit.fade(front, paint.Top, paint.Face)
	Kit.round(Kit.studs(front, 40, 0.74, 1), 20)
	return card
end

local function gloves(profile: any)
	grid(272, 322, 22)
	for index, glove in Gloves.List do
		local has = profile.Gloves[glove.Id] == true
		local on = profile.Glove == glove.Id
		local rich = Store.coins() >= glove.Price
		local shut = not Gloves.open(profile.Gloves, glove.Id)
		local card = face(LOOKS[glove.Id], index, glove.Id)
		Shine.spin(Kit.art(card, "Rays", 250, UDim2.fromOffset(136, 122), Theme.White, 0.55, 2), index)
		local art = Kit.icon(card, "Glove" .. glove.Id, 168, UDim2.fromOffset(136, 124), nil, 3)
		if shut then
			art.ImageColor3 = DIM
			Kit.icon(card, "Lock", 84, UDim2.fromOffset(136, 126), nil, 4)
		end
		Kit.text(card, { Text = glove.Name, Size = 34, At = UDim2.fromOffset(4, 8), Box = UDim2.new(1, -8, 0, 36), Z = 5 })
		if glove.Save > 0 then
			Kit.text(card, { Text = "+" .. math.floor(glove.Save * 100 + 0.5) .. "% Grip", Size = 32, Color = Theme.Gold, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(16, 172), Box = UDim2.new(1, -20, 0, 32), Z = 5 })
		end
		if glove.Luck > 0 then
			Kit.text(card, { Text = "+" .. math.floor(glove.Luck * 100 + 0.5) .. "% Luck", Size = 32, Color = Theme.Clover, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(16, 200), Box = UDim2.new(1, -20, 0, 32), Z = 5 })
		end
		if shut then
			local wall = Kit.button(card, {
				W = 240, H = 68, Paint = "Grey", Text = "Buy previous glove first", TextSize = 29, TextBox = UDim2.new(1, -40, 1, 0), TextAt = UDim2.fromOffset(20, -2), At = UDim2.new(0.5, 0, 1, -20), Anchor = Vector2.new(0.5, 1), Quiet = true,
			}, function()
				Audio.play("No")
				local need = Gloves.next(profile.Gloves)
				Toast.say("Buy " .. (if need then need.Name else "the previous glove") .. " first", true)
			end)
			if wall.Label then
				wall.Label.TextWrapped = true
			end
			continue
		end
		local button = Kit.button(card, {
			W = 240, H = 68, Paint = if on then "White" elseif has then "Blue" elseif rich then "Lime" else "Grey", Text = if on then "Wearing" elseif has then "Wear" else Util.short(glove.Price), TextSize = 44,
			TextAt = if has then nil else UDim2.fromOffset(24, -1), At = UDim2.new(0.5, 0, 1, -20), Anchor = Vector2.new(0.5, 1), Icon = if has then nil else "Coin", IconSize = 62, IconAt = UDim2.fromScale(0.2, 0.5), Quiet = true, Plain = on,
		}, function()
			if on then
				return
			end
			if has or Store.coins() >= glove.Price then
				Net.send("Buy", glove.Id)
				Audio.play(if has then "Click" else "Buy")
			else
				Audio.play("No")
				Toast.say("You need " .. Util.short(glove.Price - Store.coins()) .. " more coins", true)
			end
		end)
		if on then
			Kit.icon(card, "Check", 74, UDim2.new(1, -36, 0, 74), nil, 7).Rotation = 8
		elseif not has and not rich and button.Label then
			button.Label.TextColor3 = Color3.fromHex("ffd0cc")
		end
	end
end

local function buy(card: Frame, w: number, at: UDim2, anchor: Vector2, text: string, paint: string, press: () -> ())
	Kit.button(card, { W = w, H = 92, Paint = paint, Text = text, TextSize = 58, At = at, Anchor = anchor, Shine = if paint == "Lime" then 4 else nil, Z = 6 }, press)
end

local function passes(profile: any)
	Kit.new("UIListLayout", { Padding = UDim.new(0, 20), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	for index, pass in Products.Passes do
		local has = profile.Passes[pass.Key] == true
		local shut = pass.Key == "Luck" and profile.Gated == true and not has
		local card = face(pass.Paint or "Orange", index, pass.Key)
		card.Size = UDim2.new(1, 0, 0, 208)
		Shine.spin(Kit.art(card, "Rays", 330, UDim2.fromOffset(130, 100), Theme.White, 0.55, 2), index)
		Kit.icon(card, pass.Icon or "Crown", 200, UDim2.fromOffset(130, 98), nil, 4)
		Kit.text(card, { Text = pass.Name, Size = 72, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(262, 26), Box = UDim2.fromOffset(560, 74), Z = 5 })
		Kit.text(card, { Text = pass.Line, Size = 38, Font = Theme.Body, Wrap = true, X = Enum.TextXAlignment.Left, Y = Enum.TextYAlignment.Top, At = UDim2.fromOffset(264, 104), Box = UDim2.fromOffset(540, 84), Z = 5 })
		buy(card, 268, UDim2.new(1, -28, 0.5, 8), Vector2.new(1, 0.5), if has then "Owned" elseif shut then "Locked" else robux(pass.Price), if has then "White" elseif shut then "Grey" else "Lime", function()
			if shut then
				Audio.play("No")
				Toast.say("Roblox does not sell luck passes in your region", true)
			elseif not has and pass.Id > 0 then
				MarketplaceService:PromptGamePassPurchase(me, pass.Id)
			end
		end)
		if pass.Key == "Luck" then
			Kit.button(card, { W = 150, H = 62, Paint = "Purple", Text = "Odds", TextSize = 38, At = UDim2.fromOffset(664, 24), Name = "Odds", Z = 7 }, Odds.open)
		end
		if pass.Key == "Luck" and not has and not shut then
			Shine.stars(card, 4, 50, 7)
			Kit.text(card, { Text = "OP!", Size = 54, Color = Theme.Bad, At = UDim2.new(1, -100, 0, 0), Box = UDim2.fromOffset(100, 56), Z = 7 }).Rotation = 9
		end
	end
end

local function coins(profile: any)
	grid(368, 672, 22)
	local looks = { "Blue", "Purple", "Pink" }
	local count = 0
	local gated = profile.Gated == true
	for _, item in Products.Items do
		if item.Coins then
			count += 1
			local amount = math.max(item.Coins, math.floor((profile.Income or 0) * (item.Minutes or 0) * 60))
			local card = face(looks[count], count, item.Key)
			Kit.text(card, { Text = item.Name, Size = 54, At = UDim2.fromOffset(4, 20), Box = UDim2.new(1, -8, 0, 58), Z = 5 })
			Shine.spin(Kit.art(card, "Rays", 470, UDim2.fromOffset(184, 262), Theme.White, 0.5, 2), count)
			Kit.icon(card, item.Key, 300, UDim2.fromOffset(184, 262), nil, 4)
			Kit.text(card, { Text = Util.short(amount), Size = 100, Color = Theme.Gold, At = UDim2.fromOffset(4, 410), Box = UDim2.new(1, -8, 0, 104), Z = 5 })
			Kit.text(card, { Text = "coins", Size = 40, At = UDim2.fromOffset(4, 496), Box = UDim2.new(1, -8, 0, 42), Z = 5 })
			buy(card, 316, UDim2.new(0.5, 0, 1, -28), Vector2.new(0.5, 1), if gated then "Locked" else robux(item.Price), if gated then "Grey" else "Lime", function()
				if gated then
					Audio.play("No")
					Toast.say("Roblox does not sell coins for lucky items in your region", true)
				elseif item.Id > 0 then
					MarketplaceService:PromptProductPurchase(me, item.Id)
				end
			end)
			if count == 3 then
				Shine.stars(card, 4, 54, 7)
				local tag = Kit.card(card, Color3.fromHex("f3141f"), 12, 5, { Size = UDim2.fromOffset(176, 56), Position = UDim2.new(1, -150, 0, 84), Rotation = 7, ZIndex = 8 })
				Kit.text(tag, { Text = "Best!", Size = 46, Z = 9 })
			end
		end
	end
end

local pages: { [string]: (any) -> () } = { Gloves = gloves, Passes = passes, Coins = coins }
local function fill()
	local y = list.CanvasPosition
	clear()
	pages[page](Store.Profile)
	list.CanvasPosition = y
end

local sought = 0
local function seek()
	list.CanvasPosition = Vector2.zero
	sought += 1
	local mine = sought
	if page ~= "Gloves" then
		return
	end
	local own = Store.Profile.Gloves
	local goal = 0
	for index, glove in Gloves.List do
		if own[glove.Id] ~= true then
			goal = index
			break
		end
	end
	if goal == 0 then
		return
	end
	task.spawn(function()
		task.wait(0.4)
		local last = math.huge
		for _ = 1, 40 do
			local card = list:FindFirstChild(Gloves.List[goal].Id) :: Frame?
			if mine ~= sought or not card or not panel.Shown then
				return
			end
			local low = card.AbsolutePosition.Y + card.AbsoluteSize.Y * 1.08 - list.AbsolutePosition.Y - list.AbsoluteSize.Y
			if low < 2 or low >= last then
				return
			end
			last = low
			list.CanvasPosition += Vector2.new(0, math.max(low * 0.3, 1))
			task.wait()
		end
	end)
end

local tabs = Tabs.new(panel.Root, {
	{ Key = "Gloves", Text = "Gloves", Icon = "GloveCowboy", Paint = "Orange" },
	{ Key = "Passes", Text = "Passes", Icon = "PassLuck", Paint = "Lime" },
	{ Key = "Coins", Text = "Coins", Icon = "CoinPile", Paint = "Yellow" },
}, function(key)
	page = key
	panel.Title(TITLES[key])
	fill()
	seek()
	Kit.cascade(list)
end)

function Shop.open(key: string?)
	if key then
		page = key
	end
	tabs.Set(page)
	panel.Title(TITLES[page])
	fill()
	panel.Open()
	seek()
	Kit.cascade(list)
end

function Shop.start()
	local owned = 99
	Store.watch(function(profile, keys)
		if profile.Passes then
			local now = 0
			for _, has in profile.Passes do
				now += if has then 1 else 0
			end
			if now > owned then
				Audio.play("New")
			end
			owned = now
		end
		if panel.Shown and (keys.Glove or keys.Gloves or keys.Passes or keys.Buy or keys.Gated) then
			fill()
		end
		if keys.Buy then
			Audio.play("Buy")
		end
	end)
end

return Shop
