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
local Shop = require(script.Parent.Shop)
local Theme = require(script.Parent.Theme)

local Menu = {}
Menu.Go = nil :: ((string) -> ())?

local touch = UserInputService.TouchEnabled
local side = Kit.group("Side", Vector2.new(0, 0.5), UDim2.new(0, 24, if touch then 0.375 else 0.44, 0), 332, 352)
local TILE = 154
local function tile(name: string, icon: string, look: string, x: number, y: number, press: () -> ()): Kit.Button
	return Kit.tile(side, name, icon, look, UDim2.fromOffset(x * (TILE + 20), y * (TILE + 34)), TILE, press)
end
tile("SHOP", "Shop", "Pink", 0, 0, function()
	Shop.open("Gloves")
end)
tile("INDEX", "Book", "Blue", 1, 0, function()
	Index.open()
end)
local giftTile = tile("GIFT", "Gift", "Yellow", 0, 1, function()
	Gift.open()
end)
tile("SOUND", "MusicOn", "Purple", 1, 1, function()
	Settings.open()
end)
local giftDot = Kit.badge(giftTile.Root, "!", 46, UDim2.new(1, -8, 0, 8))

local tabs = Kit.group("Places", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, if touch then 8 else 14), 500, 92)
local function place(name: string, icon: string, look: string, x: number)
	Kit.button(tabs, { W = 240, H = 88, Paint = look, Text = name, TextSize = 44, Icon = icon, IconSize = 84, IconAt = UDim2.fromOffset(52, 36), TextAt = UDim2.fromOffset(88, -1), TextBox = UDim2.new(1, -100, 1, 0), At = UDim2.fromOffset(x, 0), Name = name, Radius = 26 }, function()
		local fn = Menu.Go
		if fn then
			fn(name)
		end
	end)
end
place("ROAD", "Road", "Lime", 0)
place("PEN", "Barn", "Orange", 260)

local paw = Kit.group("Paw", Vector2.new(1, 0.5), UDim2.new(1, -26, if touch then 0.34 else 0.44, 0), 176, 200)
local pawButton = Kit.button(paw, { W = 172, H = 172, Paint = "Teal", Radius = 86, Lip = 13, Icon = "Paw", IconSize = 126, IconAt = UDim2.fromScale(0.5, 0.45), Name = "Pets", Line = 7 }, function()
	Pets.open()
end)
Kit.text(pawButton.Root, { Text = "ANIMALS", Size = 42, At = UDim2.new(0, -30, 1, -44), Box = UDim2.new(1, 60, 0, 50), Z = 6 })

local stats = Kit.group("Stats", Vector2.new(0, 1), UDim2.new(0, 22, 1, -14), 620, 212)
local function stat(icon: string, y: number, h: number, size: number, color: Color3, x: number): TextLabel
	Kit.icon(stats, icon, h * 1.16, UDim2.fromOffset(x + h * 0.52, y + h / 2))
	return Kit.text(stats, { Text = "", Size = size, Color = color, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(x + h * 1.12, y), Box = UDim2.fromOffset(400, h), Drop = if size > 50 then 4 else nil, Name = icon })
end
local gripText = stat("Grip", 0, 54, 44, Theme.White, 6)
local tailText = stat("Tails", 0, 54, 44, Theme.White, 206)
local rateText = stat("Cash", 62, 56, 46, Theme.Cash, 5)
local coinText = stat("Coin", 122, 84, 78, Theme.Gold, 0)
local coinUnder = stats:FindFirstChild("Under") :: TextLabel

local wild = Kit.group("Stampede", Vector2.new(1, 1), UDim2.new(1, -28, if touch then 0.62 else 1, if touch then 0 else -24), 250, 92)
local wildIcon = Kit.icon(wild, "Bull", 100, UDim2.fromOffset(46, 46))
local wildName = Kit.text(wild, { Text = "STAMPEDE", Size = 30, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(98, 8), Box = UDim2.fromOffset(160, 34) })
local wildTime = Kit.text(wild, { Text = "", Size = 46, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(98, 40), Box = UDim2.fromOffset(160, 46) })

local ask = Kit.group("Ask", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -44), 600, 150)
local askPress: (() -> ())?
local pressed = 0
local function fire()
	if askPress and os.clock() - pressed > 0.4 then
		pressed = os.clock()
		askPress()
	end
end
local askButton = Kit.button(ask, { W = 500, H = 138, Paint = "Lime", Text = "GRAB!", TextSize = 76, Icon = "Grip", IconSize = 176, IconAt = UDim2.fromOffset(26, 52), TextAt = UDim2.fromOffset(96, -2), TextBox = UDim2.new(1, -124, 1, 0), At = UDim2.fromScale(0.5, 0.5), Anchor = Vector2.new(0.5, 0.5), Name = "AskButton", Radius = 40, Lip = 14, Line = 8 }, fire)
local askKey = Kit.card(askButton.Root, Theme.White, 14, 5, { Name = "Key", Size = UDim2.fromOffset(60, 60), Position = UDim2.new(1, -18, 0, -20), AnchorPoint = Vector2.new(0.5, 0), ZIndex = 9 })
local askLetter = Kit.text(askKey, { Text = "E", Size = 42, Color = Theme.Ink, Line = 0, Z = 10 })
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
		label.TextSize = math.min(76, 376 / math.max(#text, 1) * 1.75)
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
	for _, item in { side, tabs, paw, stats, wild } do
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
local function tick(dt: number)
	if not stats.Visible or not Store.Profile then
		return
	end
	local text = Util.short(math.floor(Store.coins()))
	if coinText.Text ~= text then
		coinText.Text, coinUnder.Text = text, text
	end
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
