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
local Shine = require(script.Parent.Shine)
local Tabs = require(script.Parent.Tabs)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Shop = {}
local me = Players.LocalPlayer
local panel = Modal.new("Shop", "SHOP", "Shop", "Pink", 1240, 820)
local body = panel.Body
local list: ScrollingFrame = Kit.scroll(body, { Name = "List", Position = UDim2.fromOffset(0, 96), Size = UDim2.new(1, 12, 1, -96) })
local page = "Gloves"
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
	Kit.pad(list, 8, 8, 22, 22)
end

local function gloves(profile: any)
	grid(268, 366, 20)
	for index, glove in Gloves.List do
		local has = profile.Gloves[glove.Id] == true
		local on = profile.Glove == glove.Id
		local rich = Store.coins() >= glove.Price
		local card = Kit.card(list, if on then Color3.fromHex("3f7a2a") else Theme.Card, 28, 6, { LayoutOrder = index, Name = glove.Id })
		Kit.art(card, "Glow", 250, UDim2.fromOffset(134, 88), if on then Theme.Cash else Theme.Soft, 0.6, 1)
		Kit.icon(card, "Glove" .. glove.Id, 176, UDim2.fromOffset(134, 88))
		Kit.text(card, { Text = glove.Name, Size = 34, At = UDim2.fromOffset(4, 176), Box = UDim2.new(1, -8, 0, 36) })
		local lines = Kit.new("Frame", { Position = UDim2.fromOffset(0, 214), Size = UDim2.new(1, 0, 0, 60), Parent = card })
		Kit.row(lines, 0, false, Enum.HorizontalAlignment.Center)
		Kit.text(lines, { Text = if glove.Save > 0 then "+" .. math.floor(glove.Save * 100 + 0.5) .. "% grip" else "No bonus", Size = 28, Font = Theme.Body, Color = Theme.Gold, Box = UDim2.new(1, 0, 0, 30) })
		if glove.Luck > 0 then
			Kit.text(lines, { Text = "+" .. math.floor(glove.Luck * 100 + 0.5) .. "% luck", Size = 28, Font = Theme.Body, Color = Theme.Clover, Box = UDim2.new(1, 0, 0, 30) })
		end
		local button = Kit.button(card, {
			W = 236, H = 78, Paint = if on then "Grey" elseif has then "Blue" elseif rich then "Lime" else "Grey", Text = if on then "WEARING" elseif has then "WEAR" else Util.short(glove.Price), TextSize = if on then 34 else 40,
			TextAt = if has then nil else UDim2.fromOffset(26, -1), At = UDim2.new(0.5, 0, 1, -14), Anchor = Vector2.new(0.5, 1), Icon = if has then nil else "Coin", IconSize = 58, IconAt = UDim2.fromScale(0.17, 0.5), Quiet = true,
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
		if not has and not rich and button.Label then
			button.Label.TextColor3 = Color3.fromHex("ffb3ad")
		end
	end
end

local function big(index: number, icon: string, look: string, title: string, line: string, button: string, paint: string, ribbon: string?, press: () -> ())
	local paints = Theme.Paint[look]
	local card = Kit.card(list, Theme.White, 34, 7, { LayoutOrder = index })
	Kit.fade(card, paints.Face, paints.Lip)
	Kit.round(Kit.studs(card, 58, 0.9, 1), 34)
	Kit.art(card, "Rays", 420, UDim2.new(0.5, 0, 0, 140), Theme.White, 0.7, 1)
	Kit.icon(card, icon, 236, UDim2.new(0.5, 0, 0, 142), nil, 4)
	Kit.text(card, { Text = title, Size = 54, At = UDim2.fromOffset(8, 262), Box = UDim2.new(1, -16, 0, 56), Z = 5 })
	Kit.text(card, { Text = line, Size = 30, Font = Theme.Body, Wrap = true, Y = Enum.TextYAlignment.Top, At = UDim2.fromOffset(26, 324), Box = UDim2.new(1, -52, 0, 100), Z = 5 })
	Kit.button(card, { W = 310, H = 96, Paint = paint, Text = button, TextSize = 46, At = UDim2.new(0.5, 0, 1, -18), Anchor = Vector2.new(0.5, 1), Shine = 4 }, press)
	if ribbon then
		Shine.stars(card, 4, 54, 7)
		local tag = Kit.card(card, Color3.fromHex("ff2d3b"), 16, 5, { Size = UDim2.fromOffset(190, 58), Position = UDim2.new(1, -168, 0, -8), Rotation = 5, ZIndex = 8 })
		Kit.text(tag, { Text = ribbon, Size = 34, Z = 9 })
	end
end

local function passes(profile: any)
	grid(366, 536, 24)
	local looks = { "Orange", "Yellow", "Teal" }
	for index, pass in Products.Passes do
		local has = profile.Passes[pass.Key] == true
		big(index, "Pass" .. pass.Key, looks[index], pass.Name, pass.Line, if has then "OWNED" else robux(pass.Price), if has then "Grey" else "Lime", if pass.Key == "Luck" and not has then "2X LUCK" else nil, function()
			if not has and pass.Id > 0 then
				MarketplaceService:PromptGamePassPurchase(me, pass.Id)
			end
		end)
	end
end

local function coins(profile: any)
	grid(366, 536, 24)
	local looks = { "Blue", "Purple", "Pink" }
	local count = 0
	for _, item in Products.Items do
		if item.Coins then
			count += 1
			local amount = math.max(item.Coins, math.floor((profile.Income or 0) * (item.Minutes or 0) * 60))
			big(count, item.Key, looks[count], Util.short(amount), item.Name, robux(item.Price), "Lime", if count == 3 then "BEST" else nil, function()
				if item.Id > 0 then
					MarketplaceService:PromptProductPurchase(me, item.Id)
				end
			end)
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

local tabs = Tabs.new(body, { { "Gloves", "GLOVES", "GloveCowboy" }, { "Passes", "PASSES", "PassLuck" }, { "Coins", "COINS", "Coin" } }, 300, 80, function(key)
	page = key
	list.CanvasPosition = Vector2.zero
	fill()
	Kit.cascade(list)
end)

function Shop.open(key: string?)
	if key then
		page = key
	end
	tabs.Set(page)
	fill()
	panel.Open()
	Kit.cascade(list)
end

function Shop.start()
	Store.watch(function(_, keys)
		if panel.Shown and (keys.Glove or keys.Gloves or keys.Passes or keys.Buy) then
			fill()
		end
		if keys.Buy then
			Audio.play("Buy")
		end
	end)
end

return Shop
