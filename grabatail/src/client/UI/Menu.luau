--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Config = require(Shared.Config)
local Gloves = require(Shared.Gloves)
local Intro = require(Shared.Intro)
local Layout = require(Shared.Pens)
local Rises = require(Shared.Rebirth)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Audio = require(script.Parent.Parent.Sound)
local Input = require(script.Parent.Parent.Input)
local Store = require(script.Parent.Parent.Store)
local Album = require(script.Parent.Album)
local Boosts = require(script.Parent.Boosts)
local Corner = require(script.Parent.Corner)
local Events = require(script.Parent.Events)
local Gift = require(script.Parent.Gift)
local Icons = require(script.Parent.Icons)
local Index = require(script.Parent.Index)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Notices = require(script.Parent.Notices)
local Pets = require(script.Parent.Pets)
local Quests = require(script.Parent.Quests)
local Rebirth = require(script.Parent.Rebirth)
local Settings = require(script.Parent.Settings)
local Shine = require(script.Parent.Shine)
local Shop = require(script.Parent.Shop)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local Trade = require(script.Parent.Trade)

local Menu = {}
Menu.Go = nil :: ((string) -> ())?
Menu.Ripe = function(): boolean
	return false
end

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

local side = Kit.group("Side", Vector2.new(0, 0.5), UDim2.new(0, 22, if touch then 0.46 else 0.5, 0), STEP + TILE, STEP * 2 + TILE)
local function tile(name: string, icon: string, look: string, column: number, row: number, press: () -> ()): Kit.Button
	return Kit.tile(side, name, icon, look, UDim2.fromOffset(column * STEP, row * STEP), TILE, press)
end
tile("Pets", "PawHeart", "Orange", 0, 0, function()
	Pets.open()
end)
local bookTile = tile("Index", "Book", "Purple", 0, 1, function()
	Index.open()
end)
local giftTile = tile("Gift", "Gifts", "Teal", 0, 2, function()
	Gift.open()
end)
local giftDot = Kit.badge(giftTile.Root, "!", 44, UDim2.new(1, -4, 0, 4))
Shine.wag(giftTile.Icon :: ImageLabel, function()
	return giftDot.Visible
end, 0)

local function flagged(item: Kit.Button): (boolean) -> ()
	local dot = Kit.badge(item.Root, "!", 44, UDim2.new(1, -4, 0, 4))
	dot.Visible = false
	Shine.wag(item.Icon :: ImageLabel, function()
		return dot.Visible
	end, 0)
	return function(on)
		dot.Visible = on
	end
end
Album.Changed = flagged(bookTile)
local questTile = tile("Quests", "Target", "Lime", 1, 0, function()
	Quests.open()
end)
Quests.Changed = flagged(questTile)
local swapTile = tile("Trade", "Swap", "Blue", 1, 1, function()
	Trade.open()
end)
local lock = Kit.icon(swapTile.Root, "Lock", 62, UDim2.new(1, -14, 0, 14), nil, 8)
local function gate(loud: boolean)
	local on = Players.LocalPlayer:GetAttribute("TradeOpen") == true
	local before = lock.Visible
	lock.Visible = not on
	swapTile.Paint(if on then "Blue" else "Grey");
	(swapTile.Icon :: ImageLabel).ImageTransparency = if on then 0 else 0.35
	if loud and on and before and Intro.on(Store.Profile, "Trade") then
		Kit.pop(swapTile.Root, 0.6, 0.4)
		Audio.play("Room")
		Toast.say("Trading is open!")
	end
end
local riseTile = tile("Rebirth", "Crown", "Yellow", 1, 2, function()
	Rebirth.open()
end)
Rebirth.Changed = flagged(riseTile)

local gear = Corner.Root

local stats = Kit.group("Stats", Vector2.new(0, 1), UDim2.new(0, 22, 1, -12), 520, 200)
local function stat(icon: string, y: number, h: number, size: number, color: Color3): (TextLabel, ImageLabel)
	local image = Kit.icon(stats, icon, h * 1.2, UDim2.fromOffset(38, y + h / 2))
	return Kit.text(stats, { Text = "", Size = size, Color = color, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(84, y), Box = UDim2.fromOffset(360, h), Name = icon }), image
end
local gripText = stat("Grip", 0, 60, 56, Theme.Hand)
local tailText = stat("Tails", 64, 60, 56, Theme.Tail)
local coinText, coinIcon = stat("Coin", 130, 70, 74, Theme.Gold)
local rateText = Kit.text(coinText, { Text = "", Size = 42, Color = Theme.Cash, X = Enum.TextXAlignment.Left, At = UDim2.new(1, 14, 0, 6), Box = UDim2.fromScale(1, 1) })
local power = Kit.new("Frame", { Name = "Power", BackgroundTransparency = 1, Position = UDim2.fromOffset(2, -4), Size = UDim2.fromOffset(250, 66), Parent = stats })
local purse = Kit.new("Frame", { Name = "Purse", BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 128), Size = UDim2.fromOffset(300, 74), Parent = stats })
coinText.Size, coinText.AutomaticSize = UDim2.fromOffset(0, 70), Enum.AutomaticSize.X
rateText.Size, rateText.AutomaticSize = UDim2.fromOffset(0, 70), Enum.AutomaticSize.X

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

function Menu.find(name: string): GuiObject?
	if name == "Ask" then
		return if ask.Visible then askButton.Root else nil
	elseif name == "Coins" then
		return purse
	elseif name == "Power" then
		return power
	elseif tabs[name] then
		return tabs[name].Button.Root
	end
	return side:FindFirstChild(name) :: GuiObject?
end

function Menu.asks(): string
	return if ask.Visible then askShown else ""
end

local hub = false
local rode = false
local want: { [Frame]: boolean } = {}
local function stage(profile: any)
	bookTile.Root.Visible = Intro.on(profile, "Book")
	giftTile.Root.Visible = Intro.on(profile, "Gift")
	questTile.Root.Visible = Intro.on(profile, "Quests")
	swapTile.Root.Visible = Intro.on(profile, "Trade")
	local step = Rises.step(0) :: Rises.Step
	riseTile.Root.Visible = profile.Rebirths > 0 or profile.Best >= Worlds.List[step.World].From
	local sell = Intro.on(profile, "Sell")
	tabs.SELL.Button.Root.Visible, tabs.SELL.Tail.Visible = sell, sell
	local scale = top:FindFirstChildOfClass("UIScale")
	top.Position = UDim2.new(0.5, if sell then 0 else (TAB_W + TAB_GAP) / 2 * (if scale then scale.Scale else 1), 0, 0)
end

local function show()
	local on = hub and Modal.Current == nil
	local fresh = not rode and Store.Profile ~= nil and Store.Profile.Runs == 0
	want[gear], want[stats] = on, on
	want[top], want[side] = on and not fresh, on and not fresh
	for item, open in want do
		item.Visible = open
	end
	Events.show(if on and Intro.on(Store.Profile, "Nap") then "Hub" elseif hub then "" else Events.Place)
	if not on then
		Menu.ask(nil)
	end
end

function Menu.show(on: boolean)
	hub = on
	show()
end

function Menu.ridden()
	rode = true
end

function Menu.wrong(due: boolean): string?
	if due and not hub then
		return "menu left off"
	end
	local free = Menu.free()
	if want[gear] ~= free then
		return "menu thinks " .. tostring(want[gear])
	end
	for item, open in want do
		if item.Visible ~= open then
			return item.Name .. " visible " .. tostring(item.Visible)
		end
		if open then
			local gui = item.Parent :: ScreenGui?
			local scale = item:FindFirstChildOfClass("UIScale")
			if not gui or not gui.Parent or not gui.Enabled then
				return item.Name .. " screen off"
			elseif not scale or scale.Scale < 0.12 then
				return item.Name .. " tiny"
			end
		end
	end
	return nil
end

function Menu.mend()
	for _, gui in { Kit.Gui, Kit.Bar, Kit.Top, Kit.Wide, Kit.Shade, Kit.Hand } do
		gui.Enabled = true
	end
	Kit.check(true)
	show()
end

function Menu.free(): boolean
	return hub and Modal.Current == nil
end

local function device(kind: string)
	askKey.Visible = kind ~= "Touch"
	askLetter.Text = if kind == "Pad" then "X" else "E"
end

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
	lure("PEN", (price ~= nil and coins >= price) or (bar ~= nil and coins >= bar) or Menu.Ripe())
	local glove = Gloves.next(profile.Gloves)
	lure("SHOP", glove ~= nil and coins >= glove.Price)
	lure("SELL", Pets.spare() >= 8)
end

local clock = 0
local function tick(dt: number)
	Events.step()
	if not stats.Visible or not Store.Profile then
		return
	end
	clock += dt
	for _, tab in tabs do
		local t = clock + tab.Shift
		tab.Tail.Rotation = if tab.On and t % 2.4 < 1.2 then math.sin(t * 19) * 16 else math.sin(t * 2.1) * 9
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
	Boosts.step()
	offers(Store.Profile, coins)
end

function Menu.start()
	show()
	for _, tab in tabs do
		tab.Badge.Visible = false
	end
	Boosts.start(stats)
	Shop.start()
	Index.start()
	Pets.start()
	Gift.start()
	Quests.start()
	Rebirth.start()
	Trade.start()
	Corner.start()
	gate(false)
	local since = os.clock()
	Players.LocalPlayer:GetAttributeChangedSignal("TradeOpen"):Connect(function()
		gate(os.clock() - since > 12)
	end)
	Notices.start()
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
		stage(profile)
		if keys.All or keys.Runs then
			show()
		end
	end)
	RunService.PreRender:Connect(tick)
end

return Menu
