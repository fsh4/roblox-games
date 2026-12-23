--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Config = require(Shared.Config)
local Gloves = require(Shared.Gloves)
local Layout = require(Shared.Pens)
local Stampede = require(Shared.Stampede)
local Util = require(Shared.Util)
local Audio = require(script.Parent.Parent.Sound)
local Input = require(script.Parent.Parent.Input)
local Store = require(script.Parent.Parent.Store)
local Gift = require(script.Parent.Gift)
local Icons = require(script.Parent.Icons)
local Index = require(script.Parent.Index)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Pets = require(script.Parent.Pets)
local Settings = require(script.Parent.Settings)
local Shine = require(script.Parent.Shine)
local Shop = require(script.Parent.Shop)
local Theme = require(script.Parent.Theme)

local Menu = {}
Menu.Go = nil :: ((string) -> ())?

local touch = UserInputService.TouchEnabled
local TAB_W, TAB_H, TAB_GAP, OVER, TILE, STEP = 238, 100, 12, 30, 118, 136
type Tab = { Button: Kit.Button, Tail: Frame, Badge: Frame, On: boolean, Shift: number }
local TABS = { { "PEN", "Pen", "Barn", "Blue", "TailCow" }, { "ROAD", "Road", "Road", "Lime", "TailZebra" }, { "SHOP", "Shop", "Shop", "Pink", "TailPig" }, { "SELL", "Sell", "Tag", "Orange", "TailLion" } }
local top = Kit.group("Places", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 0), #TABS * (TAB_W + TAB_GAP) - TAB_GAP, TAB_H)
local tabs: { [string]: Tab } = {}
for index, row in TABS do
	local x = (index - 1) * (TAB_W + TAB_GAP)
	local tail = Kit.new("Frame", { Name = "Tail", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + TAB_W - 60, TAB_H - 14), Size = UDim2.fromOffset(120, 240), ZIndex = 1, Parent = top })
	Kit.icon(tail, row[5], 120, UDim2.fromScale(0, 0.5), Vector2.zero, 1)
	local button = Kit.button(top, {
		W = TAB_W, H = TAB_H + OVER, Paint = row[4], Text = row[2], TextSize = 58, Icon = row[3], IconSize = 92, IconAt = UDim2.fromOffset(52, OVER + 44), TextAt = UDim2.fromOffset(92, OVER - 4), TextBox = UDim2.new(1, -104, 1, -OVER),
		At = UDim2.fromOffset(x, -OVER), Name = row[1], Radius = 22, Lip = 9,
	}, function()
		local fn = Menu.Go
		if fn then
			fn(row[1])
		end
	end)
	tabs[row[1]] = { Button = button, Tail = tail, Badge = Kit.badge(button.Root, "!", 44, UDim2.new(1, -8, 1, -10)), On = false, Shift = index * 1.7 }
end

local arrow = Kit.new("ImageLabel", { Name = "Arrow", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(92, 92), Rotation = 180, ImageColor3 = Theme.Cash, ZIndex = 9, Visible = false, Parent = top })
Icons.whole(arrow, "Point")
local aimed: number? = nil

function Menu.point(name: string?)
	aimed = nil
	for index, row in TABS do
		if row[1] == name then
			aimed = (index - 1) * (TAB_W + TAB_GAP) + TAB_W / 2
		end
	end
	arrow.Visible = aimed ~= nil
end

local side = Kit.group("Side", Vector2.new(0, 0.5), UDim2.new(0, 22, if touch then 0.46 else 0.5, 0), TILE, STEP * 2 + TILE)
local function tile(name: string, icon: string, look: string, row: number, press: () -> ()): Kit.Button
	return Kit.tile(side, name, icon, look, UDim2.fromOffset(0, row * STEP), TILE, press)
end
tile("Pets", "PawHeart", "Orange", 0, function()
	Pets.open()
end)
tile("Index", "Book", "Purple", 1, function()
	Index.open()
end)
local giftTile = tile("Gift", "Gifts", "Teal", 2, function()
	Gift.open()
end)
local giftDot = Kit.badge(giftTile.Root, "!", 44, UDim2.new(1, -4, 0, 4))
Shine.wag(giftTile.Icon :: ImageLabel, function()
	return giftDot.Visible
end, 0)

local gear = Kit.group("Options", Vector2.new(0, 1), UDim2.new(0, 8, 1, -2), 44, 44, "Bar", Kit.Bar)
Kit.button(gear, { W = 44, H = 44, Paint = "Dark", Icon = "Cog", IconSize = 34, IconAt = UDim2.fromScale(0.5, 0.5), Name = "Settings", Lip = 3, Radius = 22, Line = 2, Plain = true }, function()
	Settings.open()
end)

local stats = Kit.group("Stats", Vector2.new(0, 1), UDim2.new(0, 22, 1, -12), 520, 200)
local function stat(icon: string, y: number, h: number, size: number, color: Color3): (TextLabel, ImageLabel)
	local image = Kit.icon(stats, icon, h * 1.2, UDim2.fromOffset(38, y + h / 2))
	return Kit.text(stats, { Text = "", Size = size, Color = color, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(84, y), Box = UDim2.fromOffset(360, h), Name = icon }), image
end
local gripText = stat("Grip", 0, 60, 56, Theme.Hand)
local tailText = stat("Tails", 64, 60, 56, Theme.Tail)
local coinText, coinIcon = stat("Coin", 130, 70, 74, Theme.Gold)
local rateText = Kit.text(coinText, { Text = "", Size = 42, Color = Theme.Cash, X = Enum.TextXAlignment.Left, At = UDim2.new(1, 14, 0, 6), Box = UDim2.fromScale(1, 1) })
coinText.Size, coinText.AutomaticSize = UDim2.fromOffset(0, 70), Enum.AutomaticSize.X
rateText.Size, rateText.AutomaticSize = UDim2.fromOffset(0, 70), Enum.AutomaticSize.X

local wild = Kit.group("Stampede", Vector2.new(0.5, 1), UDim2.new(1, if touch then -60 else -66, 1, if touch then -100 else -20), 176, 62)
local wildPill = Kit.new("Frame", { Name = "Pill", BackgroundColor3 = Theme.Slot, BackgroundTransparency = 0.25, Size = UDim2.fromScale(1, 1), Parent = wild })
Kit.round(wildPill, 31)
local wildIcon = Kit.icon(wild, "Bull", 78, UDim2.fromOffset(34, 28))
local wildTime = Kit.text(wild, { Text = "", Size = 42, At = UDim2.fromOffset(64, 0), Box = UDim2.new(1, -74, 1, -2), Z = 5 })
local wildName = Kit.text(wild, { Text = "", Size = 38, X = Enum.TextXAlignment.Right, At = UDim2.fromOffset(-264, -46), Box = UDim2.new(1, 264, 0, 40), Z = 5 })
wildName.Visible = false

local ask = Kit.group("Ask", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -40), 460, 130)
local askPress: (() -> ())?
local pressed = 0
local function fire()
	if askPress and os.clock() - pressed > 0.4 then
		pressed = os.clock()
		askPress()
	end
end
local askButton = Kit.button(ask, { W = 420, H = 116, Paint = "Lime", Text = "Grab!", TextSize = 76, Icon = "Hand", IconSize = 112, IconAt = UDim2.fromOffset(52, 50), TextAt = UDim2.fromOffset(98, -2), TextBox = UDim2.new(1, -112, 1, 0), At = UDim2.fromScale(0.5, 0.5), Anchor = Vector2.new(0.5, 0.5), Name = "AskButton", Radius = 24, Lip = 11, Line = 6, Shine = 3.4 }, fire)
local askKey = Kit.card(askButton.Root, Theme.White, 12, 5, { Name = "Key", Size = UDim2.fromOffset(52, 52), Position = UDim2.new(1, -16, 0, -18), AnchorPoint = Vector2.new(0.5, 0), ZIndex = 9 })
local askLetter = Kit.text(askKey, { Text = "E", Size = 44, Color = Theme.Ink, Line = 0, Z = 10 })
ask.Visible = false
local askShown = ""

function Menu.ask(text: string?, look: string?, icon: string?, press: (() -> ())?)
	askPress = press
	if not text then
		if ask.Visible then
			ask.Visible = false
			askShown = ""
		end
		return
	end
	local key = text .. (look or "") .. (icon or "")
	if askShown ~= key then
		askShown = key
		local label = askButton.Label :: TextLabel
		label.Text = text
		label.TextSize = math.min(76, 306 / math.max(#text, 1) * 1.86)
		askButton.Paint(look or "Lime")
		Icons.set(askButton.Icon :: ImageLabel, icon or "Hand")
		if not ask.Visible then
			ask.Visible = true
			Kit.pop(ask, 0.6)
		end
	end
end

function Menu.press()
	if ask.Visible and askPress then
		Audio.play("Click")
		fire()
	end
end

local hub = false
local function show()
	local on = hub and Modal.Current == nil
	local fresh = Store.Profile ~= nil and Store.Profile.Runs == 0
	gear.Visible, stats.Visible = on, on
	for _, item in { top, side, wild } do
		item.Visible = on and not fresh
	end
	if not on then
		Menu.ask(nil)
	end
end

function Menu.show(on: boolean)
	hub = on
	show()
end

function Menu.right(): boolean
	return gear.Visible == Menu.free()
end

function Menu.free(): boolean
	return hub and Modal.Current == nil
end

local function device(kind: string)
	askKey.Visible = kind ~= "Touch"
	askLetter.Text = if kind == "Pad" then "X" else "E"
end

local wasWild = false
local slow = 0
local had = -1
local function lure(name: string, on: boolean)
	local tab = tabs[name]
	if tab.On ~= on then
		tab.On = on
		tab.Badge.Visible = on
		if on then
			Kit.pop(tab.Badge, 0.2)
		end
	end
end

local function offers(profile: any, coins: number)
	local price = Layout.price(profile.Slots)
	local bar = Config.Train.Price[(profile.Bar or 1) + 1]
	lure("PEN", (price ~= nil and coins >= price) or (bar ~= nil and coins >= bar))
	local gift = false
	for _, glove in Gloves.List do
		if not profile.Gloves[glove.Id] and coins >= glove.Price then
			gift = true
		end
	end
	lure("SHOP", gift)
	local spare = 0
	for _, pet in profile.Pets do
		spare += if pet.Barn then 1 else 0
	end
	lure("SELL", spare >= 5)
end

local clock = 0
local function tick(dt: number)
	if not stats.Visible or not Store.Profile then
		return
	end
	clock += dt
	for _, tab in tabs do
		local t = clock + tab.Shift
		tab.Tail.Rotation = if tab.On and t % 2.4 < 1.2 then math.sin(t * 19) * 16 else math.sin(t * 2.1) * 9
	end
	if aimed then
		arrow.Position = UDim2.fromOffset(aimed, TAB_H + 14 + math.abs(math.sin(clock * 5)) * 18)
	end
	local coins = math.floor(Store.coins())
	local text = Util.short(coins)
	if coinText.Text ~= text then
		coinText.Text = text
	end
	if had >= 0 and coins - had > math.max(20, Store.Profile.Income * 3) then
		Kit.pop(coinIcon, 1.5, 0.4)
			end
	had = coins
	slow += dt
	if slow < 0.2 then
		return
	end
	slow = 0
	local on, left = Stampede.at(Workspace:GetServerTimeNow())
	offers(Store.Profile, coins)
	wildName.Visible = on
	if on then
		local kind = Stampede.Kinds[Stampede.kind(Workspace:GetServerTimeNow())]
		wildName.Text = kind.Line
		wildName.TextColor3 = Util.hex(kind.Color)
	end
	wildTime.TextColor3 = if on then Theme.Clover else Theme.White
	wildTime.Text = string.format("%d:%02d", left // 60, math.floor(left % 60))
	wildIcon.Rotation = if on then math.sin(os.clock() * 14) * 10 else 0
	if on ~= wasWild then
		wasWild = on
		Kit.pop(wild, 0.6)
	end
end

function Menu.start()
	for _, tab in tabs do
		tab.Badge.Visible = false
	end
	Shop.start()
	Index.start()
	Pets.start()
	Gift.start()
	device(Input.Kind)
	table.insert(Input.Changed, device)
	table.insert(Modal.Watch, function()
		show()
	end)
	Store.watch(function(profile, keys)
		if keys.All or keys.Set then
			Settings.apply(profile.Set)
		end
		gripText.Text = Util.short(math.floor(profile.Max))
		local count = 0
		for _, mask in profile.Tails do
			for bit = 0, #Animals.Variants - 1 do
				if bit32.btest(mask, bit32.lshift(1, bit)) then
					count += 1
				end
			end
		end
		tailText.Text = tostring(count)
		rateText.Text = if profile.Income > 0 then "+" .. Util.short(profile.Income) .. "/s" else ""
		giftDot.Visible = profile.Gift.Open
		if keys.All or keys.Runs then
			show()
		end
	end)
	RunService.PreRender:Connect(tick)
end

return Menu
