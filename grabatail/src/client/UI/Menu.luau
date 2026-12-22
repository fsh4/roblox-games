--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Panels = require(script.Parent.Panels)

local Menu = {}

local function pill(name: string, icon: string, x: number): TextLabel
	local box = Kit.group(name, Vector2.new(0.5, 0), UDim2.new(0.5, x, 0, 12), 210, 60)
	local card = Kit.card(box, Kit.Navy, 24, 0, { Size = UDim2.fromOffset(176, 50), Position = UDim2.fromOffset(24, 5), BackgroundTransparency = 0.2 })
	Kit.icon(box, icon, 66, UDim2.fromOffset(32, 30))
	return Kit.text(card, { Text = "0", Size = 32, Line = 3.5, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(46, 0), Box = UDim2.new(1, -50, 1, 0) })
end

local coins = pill("Coins", "Coin", -112)
local grip = pill("GripCount", "Grip", 112)
local coinBox = Kit.Gui:FindFirstChild("Coins") :: Frame
local gripBox = Kit.Gui:FindFirstChild("GripCount") :: Frame

local side = Kit.group("Side", Vector2.new(0, 0.5), UDim2.new(0, 18, 0.42, 0), 112, 260)
local function big(text: string, icon: string, color: Color3, y: number, press: () -> ())
	local button = Kit.button(side, { W = 108, H = 108, Color = color, Radius = 26, Icon = icon, IconSize = 88, IconAt = UDim2.fromScale(0.5, 0.42), At = UDim2.fromOffset(0, y), Name = text }, press)
	Kit.text(button.Face, { Text = text, Size = 25, Line = 4, At = UDim2.new(0, 0, 1, -28), Box = UDim2.new(1, 0, 0, 26), Z = 6 })
	return button
end
big("SHOP", "Shop", Kit.Pink, 0, function()
	Panels.openShop()
end)
big("TAILS", "Tails", Kit.Blue, 124, function()
	Panels.openBook()
end)

local corner = Kit.group("Corner", Vector2.new(1, 0.5), UDim2.new(1, -18, 0.4, 0), 76, 170)
local present = Kit.button(corner, { W = 74, H = 74, Color = Kit.Yellow, Radius = 22, Lip = 6, Icon = "Gift", IconSize = 62, Name = "GiftButton" }, function()
	Panels.openGift()
end)
local dot = Kit.card(present.Root, Kit.Red, 12, 3, { Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -14, 0, -8), ZIndex = 9 })
local mute: Kit.Button
mute = Kit.button(corner, { W = 74, H = 74, Color = Kit.Cream, Radius = 22, Lip = 6, Icon = "MusicOn", IconSize = 56, At = UDim2.fromOffset(0, 88), Name = "SoundButton" }, function()
	local set = Store.Profile.Set
	if set.Music and set.Sound then
		set.Music = false
	elseif set.Sound then
		set.Sound = false
	else
		set.Music, set.Sound = true, true
	end
	Net.send("Set", "Music", set.Music)
	Net.send("Set", "Sound", set.Sound)
	Menu.sound(set)
end)

local ask = Kit.group("Ask", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -34), 460, 120)
local askPress: (() -> ())?
local askButton = Kit.button(ask, { W = 380, H = 104, Color = Kit.Lime, Radius = 30, Lip = 10, Text = "GRAB!", TextSize = 56, At = UDim2.fromScale(0.5, 0.5), Anchor = Vector2.new(0.5, 0.5), Name = "AskButton" }, function()
	if askPress then
		askPress()
	end
end)
ask.Visible = false
local askShown = ""

function Menu.ask(text: string?, color: Color3?, press: (() -> ())?)
	askPress = press
	if not text then
		if ask.Visible then
			ask.Visible = false
			askShown = ""
		end
		return
	end
	if askShown ~= text then
		askShown = text
		local label = askButton.Label :: TextLabel
		label.Text = text
		label.TextSize = if #text > 14 then 30 elseif #text > 8 then 42 else 56
		askButton.Paint(color or Kit.Lime)
		ask.Visible = true
		Kit.pop(ask, 0.6)
	end
end

function Menu.press()
	if ask.Visible and askPress then
		Audio.play("Click")
		askPress()
	end
end

function Menu.sound(set: any)
	Audio.set(set.Music, set.Sound)
	local icon = mute.Face:FindFirstChild("Icon") :: ImageLabel
	Icons.set(icon, if not set.Sound then "SoundOff" elseif not set.Music then "MusicOff" else "MusicOn")
end

local hub = true
local covered = false
local function show()
	local on = hub and not covered
	coinBox.Visible = hub
	gripBox.Visible = hub
	side.Visible = on
	corner.Visible = on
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

function Menu.start()
	table.insert(Kit.Watch, function(open)
		covered = open
		show()
	end)
	Store.watch(function(profile)
		coins.Text = Util.short(profile.Coins)
		grip.Text = Util.short(math.floor(profile.Max))
		dot.Visible = profile.Gift.Open
		Menu.sound(profile.Set)
	end)
end

return Menu
