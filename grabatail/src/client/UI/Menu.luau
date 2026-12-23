--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Stampede = require(Shared.Stampede)
local Util = require(Shared.Util)
local Audio = require(script.Parent.Parent.Sound)
local Input = require(script.Parent.Parent.Input)
local Store = require(script.Parent.Parent.Store)
local Cards = require(script.Parent.Cards)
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
local TILE, WIDE, HIGH = 128, 150, 166
local side = Kit.group("Side", Vector2.new(0, 0.5), UDim2.new(0, 22, if touch then 0.36 else 0.46, 0), WIDE + TILE, HIGH + TILE)
local places = Kit.group("Places", Vector2.new(1, 0.5), UDim2.new(1, -22, if touch then 0.36 else 0.5, 0), TILE, HIGH * 2 + TILE)
local function tile(parent: Frame, name: string, icon: string, look: string, x: number, y: number, press: () -> ()): Kit.Button
	return Kit.tile(parent, name, icon, look, UDim2.fromOffset(x * WIDE, y * HIGH), TILE, press)
end
local shopTile = tile(side, "SHOP", "Shop", "Pink", 0, 0, function()
	Shop.open("Gloves")
end)
tile(side, "INDEX", "Book", "Blue", 1, 0, function()
	Index.open()
end)
local giftTile = tile(side, "GIFT", "Gift", "Yellow", 0, 1, function()
	Gift.open()
end)
tile(side, "SOUND", "MusicOn", "Purple", 1, 1, function()
	Settings.open()
end)
local giftDot = Kit.badge(giftTile.Root, "!", 40, UDim2.new(1, -6, 0, 6))
Shine.sweep(shopTile.Face, TILE * 0.24, 6, 3)
Shine.wag(giftTile.Icon :: ImageLabel, function()
	return giftDot.Visible
end, 0)

tile(places, "ANIMALS", "Paw", "Teal", 0, 0, function()
	Pets.open()
end)
local function place(name: string, icon: string, look: string, y: number)
	tile(places, name, icon, look, 0, y, function()
		local fn = Menu.Go
		if fn then
			fn(name)
		end
	end)
end
place("PEN", "Barn", "Orange", 1)
place("ROAD", "Road", "Lime", 2)

local stats = Kit.group("Stats", Vector2.new(0, 1), UDim2.new(0, 22, 1, -14), 520, 168)
local function stat(icon: string, y: number, h: number, size: number, color: Color3, x: number): (TextLabel, ImageLabel)
	local image = Kit.icon(stats, icon, h * 1.12, UDim2.fromOffset(x + h * 0.52, y + h / 2))
	return Kit.text(stats, { Text = "", Size = size, Color = color, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(x + h * 1.16, y), Box = UDim2.fromOffset(360, h), Drop = if size > 50 then 3 else nil, Name = icon }), image
end
local gripText = stat("Grip", 0, 44, 36, Theme.White, 3)
local tailText = stat("Tails", 0, 44, 36, Theme.White, 172)
local rateText = stat("Cash", 49, 46, 38, Theme.Cash, 2)
local coinText, coinIcon = stat("Coin", 100, 66, 58, Theme.Gold, 0)
local coinUnder = stats:FindFirstChild("Under") :: TextLabel

local wild = Kit.group("Stampede", Vector2.new(1, 1), UDim2.new(1, -22, if touch then 0.7 else 1, if touch then 0 else -20), 236, 84)
local wildIcon = Kit.icon(wild, "Bull", 84, UDim2.fromOffset(42, 42))
local wildName = Kit.text(wild, { Text = "STAMPEDE", Size = 30, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(90, 6), Box = UDim2.fromOffset(160, 34) })
local wildTime = Kit.text(wild, { Text = "", Size = 40, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(90, 38), Box = UDim2.fromOffset(160, 42) })

local ask = Kit.group("Ask", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -40), 460, 130)
local askPress: (() -> ())?
local pressed = 0
local function fire()
	if askPress and os.clock() - pressed > 0.4 then
		pressed = os.clock()
		askPress()
	end
end
local askButton = Kit.button(ask, { W = 420, H = 116, Paint = "Lime", Text = "GRAB!", TextSize = 62, Icon = "Grip", IconSize = 124, IconAt = UDim2.fromOffset(44, 48), TextAt = UDim2.fromOffset(100, -2), TextBox = UDim2.new(1, -122, 1, 0), At = UDim2.fromScale(0.5, 0.5), Anchor = Vector2.new(0.5, 0.5), Name = "AskButton", Radius = 34, Lip = 12, Line = 6, Shine = 3.4 }, fire)
local askKey = Kit.card(askButton.Root, Theme.White, 13, 5, { Name = "Key", Size = UDim2.fromOffset(52, 52), Position = UDim2.new(1, -16, 0, -18), AnchorPoint = Vector2.new(0.5, 0), ZIndex = 9 })
local askLetter = Kit.text(askKey, { Text = "E", Size = 36, Color = Theme.Ink, Line = 0, Z = 10 })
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
		label.TextSize = math.min(62, 298 / math.max(#text, 1) * 1.72)
		askButton.Paint(look or "Lime")
		Icons.set(askButton.Icon :: ImageLabel, icon or "Grip")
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
local covered = false
local function show()
	local on = hub and not covered
	for _, item in { side, places, stats, wild } do
		item.Visible = on
	end
	if not on then
		Menu.ask(nil)
	end
end

function Menu.show(on: boolean)
	hub = on
	show()
end

function Menu.free(): boolean
	return hub and not covered
end

local function device(kind: string)
	askKey.Visible = kind ~= "Touch"
	askLetter.Text = if kind == "Pad" then "X" else "E"
end

local wasWild = false
local slow = 0
local had = -1
local function tick(dt: number)
	if not stats.Visible or not Store.Profile then
		return
	end
	local coins = math.floor(Store.coins())
	local text = Util.short(coins)
	if coinText.Text ~= text then
		coinText.Text, coinUnder.Text = text, text
	end
	if had >= 0 and coins - had > math.max(20, Store.Profile.Income * 3) then
		Kit.pop(coinIcon, 1.5, 0.4)
		Kit.pop(coinText, 1.18, 0.3)
	end
	had = coins
	slow += dt
	if slow < 0.2 then
		return
	end
	slow = 0
	local on, left = Stampede.at(Workspace:GetServerTimeNow())
	wildName.Text = if on then "2X LUCK" else "STAMPEDE"
	wildName.TextColor3 = if on then Theme.Clover else Theme.White
	wildTime.TextColor3 = if on then Theme.Clover else Theme.Gold
	wildTime.Text = string.format("%d:%02d", left // 60, math.floor(left % 60))
	wildIcon.Rotation = if on then math.sin(os.clock() * 14) * 10 else 0
	if on ~= wasWild then
		wasWild = on
		Kit.pop(wild, 0.6)
	end
end

function Menu.start()
	Shop.start()
	Index.start()
	Pets.start()
	Gift.start()
	device(Input.Kind)
	table.insert(Input.Changed, device)
	table.insert(Modal.Watch, function(open)
		covered = open
		show()
	end)
	Store.watch(function(profile, keys)
		if keys.All or keys.Set then
			Settings.apply(profile.Set)
		end
		gripText.Text = Util.short(math.floor(profile.Max))
		local count = 0
		for _, mask in profile.Tails do
			for bit = 0, 3 do
				if bit32.btest(mask, bit32.lshift(1, bit)) then
					count += 1
				end
			end
		end
		tailText.Text = tostring(count)
		rateText.Text = Cards.rate(profile.Income)
		giftDot.Visible = profile.Gift.Open
	end)
	RunService.PreRender:Connect(tick)
end

return Menu
