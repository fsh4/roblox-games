--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Gloves = require(Shared.Gloves)
local Grip = require(Shared.Grip)
local Products = require(Shared.Products)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)

local Panels = {}
local me = Players.LocalPlayer
Panels.Again = nil :: ((number) -> ())?
Panels.Home = nil :: (() -> ())?

local INK = Color3.fromHex("5a4a7c")

local function clear(parent: Instance)
	for _, item in parent:GetChildren() do
		if item:IsA("GuiObject") then
			item:Destroy()
		end
	end
end

local shop = Kit.panel("Shop", "SHOP", Kit.Pink, 900, 590)
local shopList = Kit.scroll(shop.Body, { Name = "List", Size = UDim2.new(1, 0, 1, 0) })
Kit.new("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = shopList })
Kit.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16), Parent = shopList })

local function heading(text: string, order: number)
	Kit.text(shopList, { Text = text, Size = 30, Color = Kit.Navy, X = Enum.TextXAlignment.Left, Box = UDim2.new(1, -8, 0, 34) }).LayoutOrder = order
end

local function grid(order: number, w: number, h: number): Frame
	local frame = Kit.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = shopList })
	Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(w, h), CellPadding = UDim2.fromOffset(14, 14), SortOrder = Enum.SortOrder.LayoutOrder, Parent = frame })
	return frame
end

heading("GLOVES", 1)
local gloveGrid = grid(2, 192, 236)
heading("POWER PASSES", 3)
local passGrid = grid(4, 260, 210)
heading("COINS", 5)
local coinGrid = grid(6, 260, 190)

local function robux(price: number): string
	return "R$ " .. price
end

local function fillShop(profile: any)
	clear(gloveGrid)
	clear(passGrid)
	clear(coinGrid)
	local owned = Gloves.Index[profile.Glove] or 1
	for index, glove in Gloves.List do
		local has = profile.Gloves[glove.Id] == true
		local on = profile.Glove == glove.Id
		local rich = profile.Coins >= glove.Price
		local card = Kit.card(gloveGrid, if on then Color3.fromHex("dff7bf") else Kit.White, 22, 4, { LayoutOrder = index })
		Kit.icon(card, "Glove" .. glove.Id, 112, UDim2.new(0.5, 0, 0, 58))
		Kit.text(card, { Text = glove.Name, Size = 22, Color = Kit.Navy, At = UDim2.fromOffset(4, 112), Box = UDim2.new(1, -8, 0, 24) })
		Kit.text(card, { Text = if glove.Save > 0 then "-" .. math.floor(glove.Save * 100 + 0.5) .. "% grip loss" else "No bonus", Size = 19, Font = Kit.Body, Color = Color3.fromHex("2f9a45"), At = UDim2.fromOffset(4, 136), Box = UDim2.new(1, -8, 0, 20) })
		Kit.text(card, { Text = glove.Line, Size = 16, Font = Kit.Body, Color = INK, At = UDim2.fromOffset(4, 156), Box = UDim2.new(1, -8, 0, 18) })
		Kit.button(card, {
			W = 168, H = 50, Lip = 6, Radius = 16, Color = if on then Kit.Grey elseif has then Kit.Blue elseif rich then Kit.Lime else Kit.Grey,
			Text = if on then "WEARING" elseif has then "WEAR" else Util.short(glove.Price), TextSize = 24, At = UDim2.new(0.5, 0, 1, -8), Anchor = Vector2.new(0.5, 1),
			Icon = if has then nil else "Coin", IconSize = 38, IconAt = UDim2.fromScale(0.16, 0.5),
		}, function()
			if on then
				return
			end
			if has or rich then
				Net.send("Buy", glove.Id)
				Audio.play(if has then "Click" else "Buy")
			else
				Panels.toast("You need " .. Util.comma(glove.Price - profile.Coins) .. " more coins")
			end
		end)
	end
	local _ = owned
	for index, pass in Products.Passes do
		local has = profile.Passes[pass.Key]
		local card = Kit.card(passGrid, if has then Color3.fromHex("dff7bf") else Color3.fromHex("fff0c2"), 22, 4, { LayoutOrder = index })
		Kit.icon(card, "Pass" .. pass.Key, 92, UDim2.fromOffset(54, 56))
		Kit.text(card, { Text = pass.Name, Size = 28, Line = 3.5, Color = Kit.Yellow, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(104, 16), Box = UDim2.new(1, -110, 0, 32) })
		Kit.text(card, { Text = pass.Line, Size = 18, Font = Kit.Body, Color = INK, Wrap = true, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(104, 48), Box = UDim2.new(1, -116, 0, 78) }).TextYAlignment = Enum.TextYAlignment.Top
		Kit.button(card, { W = 230, H = 56, Lip = 7, Radius = 16, Color = if has then Kit.Grey else Kit.Lime, Text = if has then "OWNED" else robux(pass.Price), TextSize = 26, At = UDim2.new(0.5, 0, 1, -10), Anchor = Vector2.new(0.5, 1) }, function()
			if not has and pass.Id > 0 then
				MarketplaceService:PromptGamePassPurchase(me, pass.Id)
			end
		end)
	end
	for index, item in Products.Items do
		if item.Coins then
			local coins = item.Coins :: number
			local card = Kit.card(coinGrid, Kit.White, 22, 4, { LayoutOrder = index })
			Kit.icon(card, item.Key, 112, UDim2.fromOffset(66, 62))
			Kit.text(card, { Text = Util.comma(coins), Size = 32, Line = 4, Color = Kit.Yellow, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(126, 26), Box = UDim2.new(1, -130, 0, 36) })
			Kit.text(card, { Text = item.Name, Size = 20, Font = Kit.Body, Color = INK, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(126, 62), Box = UDim2.new(1, -130, 0, 24) })
			Kit.button(card, { W = 230, H = 56, Lip = 7, Radius = 16, Color = Kit.Lime, Text = robux(item.Price), TextSize = 26, At = UDim2.new(0.5, 0, 1, -10), Anchor = Vector2.new(0.5, 1) }, function()
				if item.Id > 0 then
					MarketplaceService:PromptProductPurchase(me, item.Id)
				end
			end)
		end
	end
end

local book = Kit.panel("Tails", "TAILS", Kit.Blue, 900, 590)
local bookInfo = Kit.new("Frame", { Name = "Info", Size = UDim2.new(1, 0, 0, 56), ZIndex = 4, Parent = book.Body })
local bookCount = Kit.text(bookInfo, { Text = "", Size = 28, Color = Kit.Navy, X = Enum.TextXAlignment.Left, Box = UDim2.new(0.62, 0, 1, 0) })
local bookBonus = Kit.text(bookInfo, { Text = "", Size = 32, Line = 4, Color = Kit.Lime, X = Enum.TextXAlignment.Right, At = UDim2.fromScale(0.5, 0), Box = UDim2.new(0.5, -20, 1, 0) })
local bookList = Kit.scroll(book.Body, { Name = "List", Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 1, -60) })
Kit.new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = bookList })
Kit.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 16), PaddingBottom = UDim.new(0, 14), Parent = bookList })

type Cell = { Card: Frame, Icon: ImageLabel, Name: TextLabel, Dots: { Frame }, Mark: ImageLabel, Info: any }
local cells: { Cell } = {}
local slots: { [string]: { ImageLabel } } = {}

local function buildBook()
	local order = 0
	local groups = {}
	for _, world in Worlds.List do
		if not world.Any then
			table.insert(groups, { world.Name, world.Show, world.Color })
		end
	end
	table.insert(groups, { "Any", "RARE", "ff8fd0" })
	for _, group in groups do
		order += 1
		local row = Kit.card(bookList, Util.hex(group[3]):Lerp(Kit.White, 0.55), 24, 4, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order })
		Kit.text(row, { Text = group[2], Size = 26, Line = 3.5, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(18, 8), Box = UDim2.new(1, -30, 0, 30) })
		local list = Kit.new("Frame", { Position = UDim2.fromOffset(12, 42), Size = UDim2.new(1, -24, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 3, Parent = row })
		Kit.new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
		Kit.new("UIPadding", { PaddingBottom = UDim.new(0, 12), Parent = list })
		for index, info in Animals.List do
			if info.World == group[1] then
				local card = Kit.card(list, Kit.White, 18, 3, { Size = UDim2.new(1, 0, 0, 108), LayoutOrder = index, ZIndex = 3 })
				Kit.text(card, { Text = info.Show, Size = 26, Color = Kit.Navy, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(18, 18), Box = UDim2.fromOffset(200, 30), Z = 4, Name = "Animal" })
				Kit.text(card, { Text = info.Line, Size = 18, Font = Kit.Body, Color = INK, Wrap = true, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(18, 48), Box = UDim2.fromOffset(210, 44), Z = 4, Name = "Line" }).TextYAlignment = Enum.TextYAlignment.Top
				slots[info.Name] = {}
				for variant, kind in Animals.Variants do
					local x = 246 + (variant - 1) * 142
					local spot = Kit.new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Util.hex(if variant == 1 then "e8e2f4" else kind.Color):Lerp(Kit.White, if variant == 1 then 0 else 0.62), Position = UDim2.fromOffset(x, 7), Size = UDim2.fromOffset(134, 94), ZIndex = 4, Parent = card })
					Kit.round(spot, 16)
					local image = Kit.icon(spot, Icons.animal(info.Name, variant), 104, UDim2.new(0.5, 0, 0.5, -4), nil, 5)
					local bonus = Kit.text(spot, { Text = "+" .. string.format("%.4g", Animals.bonus(info.Name, variant) / 4) .. "%", Size = 20, Line = 3, X = Enum.TextXAlignment.Right, At = UDim2.new(0, 0, 1, -26), Box = UDim2.new(1, -8, 0, 24), Z = 7, Name = "Bonus" })
					local check = Kit.icon(spot, "Check", 36, UDim2.new(0, 18, 0, 18), nil, 8)
					check.Name = "On"
					check.Visible = false
					slots[info.Name][variant] = image
					local _ = bonus
					spot.Activated:Connect(function()
						local profile = Store.Profile
						if profile and Grip.owns(profile.Tails, info.Name, variant) then
							Audio.play("Click")
							Net.send("Wear", info.Name .. ":" .. variant)
						end
					end)
				end
			end
		end
	end
end
buildBook()

local function fillBook(profile: any)
	local count, species = Grip.count(profile.Tails)
	bookCount.Text = count .. " of " .. #Animals.List * 4 .. " tails.  Wear up to " .. Grip.slots(species)
	bookBonus.Text = "+" .. string.format("%.4g", Grip.bonus(profile.Tails) * 100) .. "% GRIP"
	for name, list in slots do
		for variant, image in list do
			local has = Grip.owns(profile.Tails, name, variant)
			image.ImageColor3 = if has then Kit.White else Color3.fromHex("30284e")
			image.ImageTransparency = if has then 0 else 0.35
			local spot = image.Parent :: Instance;
			(spot:FindFirstChild("On") :: ImageLabel).Visible = table.find(profile.Worn, name .. ":" .. variant) ~= nil;
			(spot:FindFirstChild("Bonus") :: TextLabel).TextTransparency = if has then 0 else 0.35
		end
	end
end

local gift = Kit.panel("Gift", "DAILY GIFT", Kit.Yellow, 820, 430)
local days = Kit.new("Frame", { Name = "Days", Size = UDim2.new(1, 0, 0, 190), ZIndex = 4, Parent = gift.Body })
Kit.new("UIListLayout", { Padding = UDim.new(0, 10), FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = days })
local claim: Kit.Button
claim = Kit.button(gift.Body, { W = 330, H = 82, Color = Kit.Lime, Text = "OPEN", TextSize = 40, At = UDim2.new(0.5, 0, 1, -4), Anchor = Vector2.new(0.5, 1), Name = "Claim" }, function()
	local profile = Store.Profile
	if profile and profile.Gift.Open then
		Net.send("Gift")
		Audio.play("New")
	else
		gift.Close()
	end
end)
gift.First = claim.Root

local function fillGift(profile: any)
	clear(days)
	local info = profile.Gift
	for index, amount in info.Days do
		local past = index < info.Streak or (index == info.Streak and not info.Open)
		local today = index == info.Streak and info.Open
		local card = Kit.card(days, if today then Color3.fromHex("dff7bf") elseif past then Color3.fromHex("e6dff2") else Kit.White, 20, if today then 6 else 4, { Size = UDim2.fromOffset(98, 172), LayoutOrder = index })
		Kit.text(card, { Text = "DAY " .. index, Size = 22, Color = Kit.Navy, At = UDim2.fromOffset(0, 10), Box = UDim2.new(1, 0, 0, 24) })
		Kit.icon(card, if past then "Check" elseif index == 7 then "Gift" else "Coin", 74, UDim2.new(0.5, 0, 0, 84))
		Kit.text(card, { Text = Util.short(amount * info.Scale), Size = 25, Line = 3.5, Color = Kit.Yellow, At = UDim2.new(0, 0, 1, -46), Box = UDim2.new(1, 0, 0, 30) })
	end
	if claim.Label then
		claim.Label.Text = if info.Open then "OPEN" else "COME BACK TOMORROW"
		claim.Label.TextSize = if info.Open then 40 else 25
	end
	claim.Paint(if info.Open then Kit.Lime else Kit.Grey)
end

local result = Kit.panel("Result", "RIDE OVER", Kit.Pink, 760, 540)
do
	local close = result.Root:FindFirstChild("Close") :: TextButton
	close.Visible = false
end
local rFar = Kit.text(result.Body, { Text = "", Size = 84, Line = 6, Color = Kit.Yellow, Box = UDim2.new(1, 0, 0, 84) })
local rBest = Kit.text(result.Body, { Text = "", Size = 24, Font = Kit.Body, Color = INK, At = UDim2.fromOffset(0, 84), Box = UDim2.new(1, 0, 0, 28) })
local rRow = Kit.new("Frame", { Size = UDim2.new(1, 0, 0, 74), Position = UDim2.fromOffset(0, 118), ZIndex = 4, Parent = result.Body })
Kit.new("UIListLayout", { Padding = UDim.new(0, 18), FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = rRow })
local function stat(icon: string, order: number): TextLabel
	local card = Kit.card(rRow, Kit.White, 22, 4, { Size = UDim2.fromOffset(300, 70), LayoutOrder = order })
	Kit.icon(card, icon, 74, UDim2.fromOffset(44, 34))
	return Kit.text(card, { Text = "", Size = 34, Line = 4, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(88, 0), Box = UDim2.new(1, -92, 1, 0) })
end
local rCoins, rGrip = stat("Coin", 1), stat("Grip", 2)
local rTails = Kit.new("Frame", { Size = UDim2.new(1, 0, 0, 92), Position = UDim2.fromOffset(0, 202), ZIndex = 4, Parent = result.Body })
Kit.new("UIListLayout", { Padding = UDim.new(0, 4), FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = rTails })
local rGoal = Kit.text(result.Body, { Text = "", Size = 24, Font = Kit.Body, Color = INK, At = UDim2.new(0, 0, 1, -118), Box = UDim2.new(1, 0, 0, 26) })
local lastWorld = 1
local again = Kit.button(result.Body, { W = 380, H = 88, Color = Kit.Lime, Text = "AGAIN", TextSize = 44, At = UDim2.new(0.5, 50, 1, 0), Anchor = Vector2.new(0.5, 1), Icon = "Again", IconSize = 66, IconAt = UDim2.fromScale(0.15, 0.5), Name = "Again" }, function()
	result.Close()
	if Panels.Again then
		Panels.Again(lastWorld)
	end
end)
result.First = again.Root
Kit.button(result.Body, { W = 100, H = 88, Color = Kit.Blue, At = UDim2.new(0, 60, 1, 0), Anchor = Vector2.new(0, 1), Icon = "Home", IconSize = 74, Name = "Home" }, function()
	result.Close()
	if Panels.Home then
		Panels.Home()
	end
end)
local upgrade = Kit.button(result.Body, { W = 100, H = 88, Color = Kit.Yellow, At = UDim2.new(1, -8, 1, 0), Anchor = Vector2.new(1, 1), Icon = "Shop", IconSize = 74, Name = "Upgrade" }, function()
	local profile = Store.Profile
	shop.OnClose = function()
		shop.OnClose = nil
		task.defer(result.Open)
	end
	fillShop(profile)
	shop.Open()
end)

local function count(label: TextLabel, from: number, to: number, time: number, text: (number) -> string)
	task.spawn(function()
		local t = 0
		while t < time do
			t += task.wait()
			local k = 1 - (1 - math.min(t / time, 1)) ^ 3
			label.Text = text(from + (to - from) * k)
		end
		label.Text = text(to)
	end)
end

function Panels.result(data: any, world: number, guest: boolean)
	lastWorld = world
	local title = result.Root:FindFirstChild("Title") :: TextLabel
	title.Text = if guest then "GREAT HELP!" elseif data.Record and data.Before > 0 then "NEW RECORD!" else "RIDE OVER"
	clear(rTails)
	for index, row in data.New do
		if index <= 7 then
			local name, variant = row[1], row[2]
			local card = Kit.new("Frame", { Size = UDim2.fromOffset(92, 92), LayoutOrder = index, ZIndex = 4, Parent = rTails })
			Kit.icon(card, Icons.animal(name, variant), 100, UDim2.fromScale(0.5, 0.45), nil, 5)
			Kit.text(card, { Text = "NEW", Size = 20, Line = 3, Color = Kit.Lime, At = UDim2.new(0, 0, 1, -24), Box = UDim2.new(1, 0, 0, 22), Z = 6 })
			card.Visible = false
			task.delay(0.5 + index * 0.12, function()
				if card.Parent then
					card.Visible = true
					Kit.pop(card, 0.2)
					Audio.play("Coin", 1 + index * 0.08)
				end
			end)
		end
	end
	if #data.New == 0 then
		Kit.text(rTails, { Text = "No new tails this time. Golden " .. Animals.ByName[Store.Profile.Gold].Show .. "s are out today!", Size = 22, Font = Kit.Body, Color = INK, Box = UDim2.fromScale(1, 1) })
	elseif #data.New > 7 then
		Kit.text(rTails, { Text = "+" .. #data.New - 7, Size = 30, Line = 4, Box = UDim2.fromOffset(60, 92) }).LayoutOrder = 9
	end
	rBest.Text = if data.Record and data.Before > 0 then "Old best " .. Util.comma(data.Before) .. " m" else "Best " .. Util.comma(data.Best) .. " m"
	count(rFar, 0, data.Top, 0.8, function(value)
		return Util.comma(value) .. " m"
	end)
	count(rCoins, 0, data.Coins, 0.9, function(value)
		return "+" .. Util.short(math.floor(value))
	end)
	count(rGrip, data.Was, data.Grip, 1.1, function(value)
		return Util.short(math.floor(value))
	end)
	local index = Worlds.at(data.Best)
	local after = Worlds.List[index + 1]
	rGoal.Text = if after then Util.comma(math.max(1, after.From - data.Best)) .. " m to unlock " .. after.Show else "You reached the Moon. Keep going!"
	local profile = Store.Profile
	local afford = false
	for i, glove in Gloves.List do
		if i > Gloves.Index[profile.Glove] and not profile.Gloves[glove.Id] and glove.Price <= profile.Coins then
			afford = true
		end
	end
	upgrade.Paint(if afford then Kit.Yellow else Kit.Grey)
	Audio.play(if data.Record then "Record" else "Count")
	result.Open()
	if afford then
		task.delay(1.2, function()
			Kit.pop(upgrade.Root, 1.4)
		end)
	end
end

local chance = Kit.panel("Second", "SECOND CHANCE", Kit.Blue, 620, 400)
do
	local close = chance.Root:FindFirstChild("Close") :: TextButton
	close.Visible = false
end
Kit.icon(chance.Body, "Chance", 150, UDim2.new(0.5, 0, 0, 62))
local chanceBar = Kit.card(chance.Body, Kit.Navy, 9, 0, { Size = UDim2.new(1, -80, 0, 18), Position = UDim2.fromOffset(40, 146) })
local chanceFill = Kit.card(chanceBar, Kit.Pink, 9, 0, { Size = UDim2.fromScale(1, 1), ZIndex = 5 })
local decide: ((boolean) -> ())?
local waiting = false

local function settle(yes: boolean)
	local fn = decide
	decide = nil
	chance.Close()
	if fn then
		fn(yes)
	end
end
Kit.button(chance.Body, { W = 330, H = 82, Color = Kit.Lime, Text = "JUMP BACK IN  " .. robux(Products.Items[1].Price), TextSize = 27, At = UDim2.new(1, -10, 1, 0), Anchor = Vector2.new(1, 1), Name = "Yes" }, function()
	waiting = true
	MarketplaceService:PromptProductPurchase(me, Products.Items[1].Id)
end)
Kit.button(chance.Body, { W = 200, H = 82, Color = Kit.Grey, Text = "NO THANKS", TextSize = 26, At = UDim2.new(0, 10, 1, 0), Anchor = Vector2.new(0, 1), Name = "No" }, function()
	settle(false)
end)
MarketplaceService.PromptProductPurchaseFinished:Connect(function(_, id, bought)
	if id == Products.Items[1].Id and waiting then
		waiting = false
		if bought then
			settle(true)
		end
	end
end)

function Panels.second(answer: (boolean) -> ())
	decide = answer
	waiting = false
	chance.Open()
	task.spawn(function()
		local left = 6
		while left > 0 and decide == answer do
			local dt = task.wait()
			if not waiting then
				left -= dt
			end
			chanceFill.Size = UDim2.fromScale(math.max(left / 6, 0), 1)
		end
		if decide == answer then
			settle(false)
		end
	end)
end

local toastBox = Kit.group("Toast", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, -90), 640, 60)
toastBox.ZIndex = 30
local toastCard = Kit.card(toastBox, Kit.Navy, 24, 0, { Size = UDim2.new(0, 60, 1, 0), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0.08 })
Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 26), PaddingRight = UDim.new(0, 26), Parent = toastCard })
local toastText = Kit.text(toastCard, { Text = "", Size = 27, Box = UDim2.new(0, 0, 1, 0) })
toastText.AutomaticSize = Enum.AutomaticSize.X
local toastAt = 0

function Panels.toast(text: string)
	toastAt += 1
	local mine = toastAt
	toastText.Text = text
	Kit.tween(toastBox, 0.25, { Position = UDim2.new(0.5, 0, 0, 118) }, Enum.EasingStyle.Back)
	task.delay(2.6, function()
		if toastAt == mine then
			Kit.tween(toastBox, 0.2, { Position = UDim2.new(0.5, 0, 0, -90) })
		end
	end)
end

function Panels.openShop()
	fillShop(Store.Profile)
	shop.Open()
end

function Panels.openBook()
	fillBook(Store.Profile)
	book.Open()
end

function Panels.openGift()
	fillGift(Store.Profile)
	gift.Open()
end

function Panels.start()
	Hud.OnResult = Panels.result
	Hud.OnSecond = Panels.second
	Net.on("Toast", Panels.toast)
	Net.on("News", function(who, name, variant)
		Panels.toast(who .. " grabbed a " .. Animals.title(name, variant) .. " tail!")
	end)
	Store.watch(function(profile, keys)
		if shop.Shown and (keys.Coins or keys.Glove or keys.Gloves or keys.Passes) then
			fillShop(profile)
		end
		if book.Shown and (keys.Tails or keys.Worn) then
			fillBook(profile)
		end
		if keys.Gift and gift.Shown then
			fillGift(profile)
			if keys.Won then
				Panels.toast("+" .. Util.comma(profile.Won) .. " coins!")
				task.delay(0.9, gift.Close)
			end
		end
	end)
end

return Panels
