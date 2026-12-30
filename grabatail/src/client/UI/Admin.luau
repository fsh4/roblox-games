--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Bubbles = require(Shared.Bubbles)
local Catch = require(Shared.Catch)
local Stampede = require(Shared.Stampede)
local Util = require(Shared.Util)
local Net = require(script.Parent.Parent.Net)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Tabs = require(script.Parent.Tabs)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Admin = {}
local me = Players.LocalPlayer
local W, H = 1470, 830
local panel = Modal.new("Admin", "Admin", "Crown", W, H)
local target: any = me.UserId
local tab = "Player"
local animal, skin, size, minutes, times, span = "Reindeer", 1, 1, 5, 5, 120
local state: any = { Players = {}, Log = {} }

local crowd: ScrollingFrame = Kit.scroll(panel.Body, { Name = "Crowd", Size = UDim2.new(1, 0, 0, 104), ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollBarThickness = 0 })
Kit.row(crowd, 12, true, nil, Enum.VerticalAlignment.Center)
Kit.pad(crowd, 8, 6, 8, 6)

local pages: { [string]: Frame } = {}
local function page(name: string): Frame
	local frame = Kit.new("Frame", { Name = name, Position = UDim2.fromOffset(0, 116), Size = UDim2.new(1, 0, 1, -116), Visible = false, ZIndex = 4, Parent = panel.Body })
	pages[name] = frame
	return frame
end

local function act(name: string, ...: any)
	Net.send("Admin", name, target, ...)
end

local function push(parent: Instance, text: string, look: string, x: number, y: number, w: number, press: () -> (), h: number?): Kit.Button
	return Kit.button(parent, { W = w, H = h or 78, Paint = look, Text = text, TextSize = math.min((h or 78) * 0.52, w * 1.5 / #text), At = UDim2.fromOffset(x, y), Name = text, Line = 4 }, press)
end

local MARKS: { [string]: number } = { K = 1e3, M = 1e6, B = 1e9, T = 1e12 }
local function number(text: string): number?
	local digits, mark = string.match(string.upper((string.gsub(text, "[,%s]", ""))), "^(%d+%.?%d*)([KMBT]?)$")
	local value = tonumber(digits)
	return if value then value * (MARKS[mark or ""] or 1) else nil
end

local function choice(parent: Instance, list: { { any } }, x: number, y: number, w: number, look: string, pick: (any) -> (), first: any, line: number?, tall: number?): (any) -> ()
	local buttons: { [any]: Kit.Button } = {}
	local function set(value: any)
		for key, button in buttons do
			button.Paint(if key == value then look else "Dark")
		end
		pick(value)
	end
	for index, row in list do
		local many, high = line or #list, tall or 70
		buttons[row[1]] = push(parent, row[2], "Dark", x + (index - 1) % many * (w + 10), y + (index - 1) // many * (high + 6), w, function()
			set(row[1])
		end, high)
	end
	set(first)
	return set
end

local function label(parent: Instance, text: string, x: number, y: number, w: number): TextLabel
	return Kit.text(parent, { Text = text, Size = 42, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(x, y), Box = UDim2.fromOffset(w, 70) })
end

local own = page("Player")
local values: { [string]: TextLabel } = {}
local VALUES = { { "Coins", "Give coins", "Coins", "10K" }, { "SetCoins", "Set coins", "Coins", "2.5M" }, { "SetGrip", "Trained grip", "Trained", "500" }, { "SetBest", "Best metres", "Best", "9000" }, { "SetRebirths", "Rebirths", "Rebirths", "0 to 10" }, { "SetSlots", "Pen slots", "Slots", "6 to 18" }, { "SetBar", "Train tool", "Bar", "1 to 19" } }
for index, row in VALUES do
	local y = (index - 1) * 88
	label(own, row[2], 8, y, 280)
	values[row[1]] = Kit.text(own, { Text = "", Size = 40, Color = Theme.Gold, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(290, y), Box = UDim2.fromOffset(170, 70) })
	local box = Kit.input(own, "Box" .. row[1], row[4], 240, 70, UDim2.fromOffset(462, y))
	push(own, if index == 1 then "Give" else "Set", "Lime", 720, y, 150, function()
		local value = number(box.Text)
		if value then
			act(row[1], value)
		else
			Toast.say("Write a number like 500 or 2.5M", true)
		end
	end, 70)
end
local steady: Kit.Button
local sure = 0
local kick: Kit.Button
push(own, "2x coins 15 min", "Yellow", 910, 0, 490, function()
	act("Boost", "Coins", 15)
end)
push(own, "2x luck 15 min", "Lime", 910, 96, 490, function()
	act("Boost", "Luck", 15)
end)
push(own, "All gloves", "Pink", 910, 192, 490, function()
	act("Gloves")
end)
steady = push(own, "Endless grip: off", "Dark", 910, 288, 490, function()
	for _, row in state.Players do
		if row.Id == target then
			act("Steady", not row.Steady)
		end
	end
end)
kick = push(own, "Kick from server", "Red", 910, 480, 490, function()
	if os.clock() - sure > 3 then
		sure = os.clock()
		kick.Say("Tap again to kick")
		task.delay(3, function()
			kick.Say("Kick from server")
		end)
	else
		sure = 0
		act("Kick")
	end
end)

local wiping, whose = 0, target
local wipe: Kit.Button
wipe = push(own, "Reset ALL data", "Red", 910, 384, 490, function()
	local now = os.clock()
	if now - wiping < 0.6 then
		return
	elseif now - wiping > 4 or whose ~= target then
		wiping, whose = now, target
		wipe.Say("Sure? Everything is lost")
		task.delay(4, function()
			wiping = 0
			wipe.Say("Reset ALL data")
		end)
	else
		wiping = 0
		act("Wipe", "RESET")
	end
end)

local luck = page("Luck")
label(luck, "Luck", 8, 0, 200)
choice(luck, { { 1, "1x" }, { 2, "2x" }, { 5, "5x" }, { 10, "10x" }, { 25, "25x" }, { 50, "50x" }, { 100, "100x" } }, 200, 0, 150, "Lime", function(value)
	times = value
end, 5)
label(luck, "Minutes", 8, 96, 200)
choice(luck, { { 1, "1" }, { 5, "5" }, { 15, "15" }, { 30, "30" }, { 60, "60" }, { 120, "120" } }, 200, 96, 150, "Blue", function(value)
	minutes = value
end, 5)
push(luck, "Give to this player", "Lime", 8, 220, 640, function()
	act("Luck", times, minutes)
end, 110)
push(luck, "Give to whole server", "Orange", 676, 220, 640, function()
	act("AllLuck", times, minutes)
end, 110)
local luckLine = Kit.text(luck, { Text = "", Size = 44, Color = Theme.Clover, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(12, 356), Box = UDim2.new(1, 0, 0, 60) })

local spawns = page("Spawn")
local zoo: ScrollingFrame = Kit.scroll(spawns, { Name = "Zoo", Size = UDim2.fromOffset(900, 440) })
Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(116, 116), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = zoo })
Kit.pad(zoo, 6, 6, 16, 8)
local shown = Kit.icon(spawns, "Reindeer:N", 270, UDim2.fromOffset(1160, 130), nil, 5)
local title = Kit.text(spawns, { Text = "", Size = 48, At = UDim2.fromOffset(920, 262), Box = UDim2.fromOffset(480, 54) })
local tiles: { [string]: { Frame: Frame, Icon: ImageLabel } } = {}
local function face()
	Icons.set(shown, Icons.animal(animal, skin))
	title.Text = Animals.title(animal, skin)
	title.TextSize = math.min(48, 800 / #title.Text)
	for name, item in tiles do
		item.Frame.BackgroundColor3 = if name == animal then Theme.Cash else Theme.Empty
		Icons.set(item.Icon, Icons.animal(name, skin))
	end
end
for index, info in Animals.List do
	local spot = Kit.new("TextButton", { Name = info.Name, Text = "", AutoButtonColor = false, LayoutOrder = index, ZIndex = 4, Parent = zoo })
	local card = Kit.card(spot, Theme.Empty, 14, 4, { Size = UDim2.fromScale(1, 1), ZIndex = 4 })
	tiles[info.Name] = { Frame = card, Icon = Kit.icon(card, info.Name .. ":N", 108, UDim2.fromScale(0.5, 0.5), nil, 5) }
	spot.Activated:Connect(function()
		animal = info.Name
		face()
	end)
end
local skins = {}
for index, variant in Animals.Variants do
	skins[index] = { index, if index == 1 then "Plain" else variant.Name }
end
choice(spawns, skins, 6, 450, 138, "Purple", function(value)
	skin = value
	face()
end, 1, 6, 56)
local bigs = {}
for index, kind in Catch.Sizes do
	bigs[index] = { index, if index == 1 then "Normal" else kind.Name }
end
choice(spawns, bigs, 6, 578, 167, "Pink", function(value)
	size = value
end, 1, 5, 56)
push(spawns, "Give pet", "Lime", 930, 330, 460, function()
	act("Pet", animal, skin, size)
end)
push(spawns, "At the start", "Blue", 930, 420, 225, function()
	act("Start", animal, skin)
end)
push(spawns, "On the road", "Orange", 1165, 420, 225, function()
	act("Road", animal, skin)
end)
for index, kind in Bubbles.Kinds do
	local spot = Kit.new("ImageButton", { Name = "Bubble" .. index, Size = UDim2.fromOffset(88, 88), Position = UDim2.fromOffset(930 + (index - 1) * 93, 516), ZIndex = 5, Parent = spawns })
	Icons.set(spot, "Bubble" .. index)
	Kit.text(spot, { Text = kind.Times .. "x", Size = 40, At = UDim2.fromOffset(0, -2), Z = 6 })
	spot.Activated:Connect(function()
		act("Bubble", index)
	end)
end

local event = page("Event")
label(event, "Seconds", 8, 0, 200)
choice(event, { { 30, "30" }, { 60, "60" }, { 120, "120" }, { 300, "300" }, { 600, "600" }, { 1800, "1800" } }, 220, 0, 150, "Blue", function(value)
	span = value
end, 120)
local LOOKS = { "Lime", "Yellow", "Pink", "Purple", "Orange", "Blue", "Dark", "Orange" }
local jarCap = Kit.input(event, "JarCap", "100M", 250, 76, UDim2.fromOffset(1116, 342), 44)
jarCap.Text = "100M"
label(event, "Jar cap", 925, 350, 180)
for index, kind in Stampede.Kinds do
	if index == 9 then
		push(event, "Jar", "Yellow", 716, 340, 180, function()
			local cap = number(jarCap.Text)
			if cap and cap >= 1 and cap <= 1e12 and cap % 1 == 0 then
				act("Jar", span, cap)
			else
				jarCap.Text = ""
				jarCap.PlaceholderText = "1 to 1T"
			end
		end, 74)
		continue
	end
	push(event, if index == 8 then kind.Name else (string.match(kind.Name, "^%a+") or kind.Name), LOOKS[index], 8 + (index - 1) * 174, 100, 166, function()
		act("Event", index, span)
	end, 118)
end
push(event, "Stop events", "Red", 8, 236, 452, function()
	act("Event", 0, span)
end, 90)
push(event, "Back to normal", "Dark", 474, 236, 452, function()
	act("Clear")
end, 90)
push(event, "Release", "Teal", 940, 236, 220, function()
	act("Release")
end, 90)
push(event, "Sleeper", "Blue", 1170, 236, 220, function()
	act("Nap")
end, 90)
label(event, "Message to everyone", 8, 356, 645)
local message = Kit.input(event, "Message", "Write here", 1100, 90, UDim2.fromOffset(8, 430), 44)
push(event, "Send", "Lime", 1130, 430, 256, function()
	if #message.Text > 0 then
		act("Say", string.sub(message.Text, 1, 160))
		message.Text = ""
	end
end, 90)

local logs = page("Log")
local lines: ScrollingFrame = Kit.scroll(logs, { Name = "Lines" })
Kit.row(lines, 4)
Kit.pad(lines, 8, 4, 16, 8)

local function fill()
	local seen = false
	Kit.clear(crowd)
	local function person(id: any, name: string, order: number)
		local on = target == id
		local root = Kit.button(crowd, { W = if id == "All" then 230 else math.clamp(110 + #name * 17, 230, 420), H = 88, Paint = if on then "Lime" else "Dark", Text = name, TextSize = if #name > 15 then 27 else 32, Order = order, TextAt = if id == "All" then nil else UDim2.fromOffset(84, -1), TextBox = if id == "All" then nil else UDim2.new(1, -92, 1, 0), Name = "Who" .. tostring(id), Line = 4 }, function()
			target = id
			fill()
		end).Root
		if id ~= "All" then
			Kit.round(Kit.new("ImageLabel", { Name = "Head", BackgroundColor3 = Theme.Soft, Size = UDim2.fromOffset(66, 66), Position = UDim2.fromOffset(12, 7), Image = "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=150&h=150", ZIndex = 6, Parent = root }), 14)
		end
	end
	person("All", "Everyone", 0)
	for index, row in state.Players do
		person(row.Id, row.Name, if row.Id == me.UserId then 1 else index + 1)
		if row.Id == target then
			seen = true
			for _, item in VALUES do
				values[item[1]].Text = Util.short(math.floor(row[item[3]]))
			end
			luckLine.Text = row.Name .. " has " .. row.Luck .. "x luck now"
			steady.Say("Endless grip: " .. (if row.Steady then "on" else "off"))
			steady.Paint(if row.Steady then "Teal" else "Dark")
		end
	end
	if not seen then
		luckLine.Text = ""
		for _, item in values do
			item.Text = ""
		end
		if target ~= "All" and #state.Players > 0 then
			target = me.UserId
		end
	end
	Kit.clear(lines)
	if #state.Log == 0 then
		Kit.text(lines, { Text = "Nothing here yet", Size = 40, Color = Theme.Soft, Box = UDim2.new(1, 0, 0, 80) })
	end
	for index, line in state.Log do
		Kit.text(lines, { Text = line, Size = 32, Font = Theme.Body, X = Enum.TextXAlignment.Left, Box = UDim2.new(1, 0, 0, 40) }).LayoutOrder = index
	end
end

local tabs = Tabs.new(panel.Root, {
	{ Key = "Player", Text = "Player", Icon = "Stats", Paint = "Lime" },
	{ Key = "Luck", Text = "Luck", Icon = "Clover", Paint = "Teal" },
	{ Key = "Spawn", Text = "Spawn", Icon = "Paw", Paint = "Orange" },
	{ Key = "Event", Text = "Event", Icon = "Bull", Paint = "Purple" },
	{ Key = "Log", Text = "Log", Icon = "Book", Paint = "Blue" },
}, function(key)
	tab = key
	for name, frame in pages do
		frame.Visible = name == key
	end
end)

Net.on("Admin", function(data)
	state = data
	if panel.Shown then
		fill()
	end
end)
Net.on("AdminDone", function(good, text)
	Toast.say(text, not good)
end)

function Admin.open()
	tabs.Set(tab)
	for name, frame in pages do
		frame.Visible = name == tab
	end
	face()
	fill()
	panel.Open()
	Net.send("Admin", "Look")
end

return Admin
