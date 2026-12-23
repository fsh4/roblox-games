--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Input = require(script.Parent.Parent.Input)
local Cards = require(script.Parent.Cards)
local Chance = require(script.Parent.Chance)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Hud = {}
Hud.Home = nil :: (() -> ())?

local FACES = { "Cow", "Elephant", "Gorilla", "PolarBear", "TRex", "Unicorn" }

local function edge(name: string, at: UDim2, size: UDim2, turn: number): Frame
	local frame = Kit.new("Frame", { Name = name, BackgroundColor3 = Color3.fromHex("ff2338"), Position = at, Size = size, ZIndex = 1, Parent = Kit.Gui })
	Kit.new("UIGradient", { Rotation = turn, Transparency = NumberSequence.new(0, 1), Parent = frame })
	frame.BackgroundTransparency = 1
	return frame
end
local edges = {
	edge("HurtL", UDim2.fromScale(-0.1, -0.1), UDim2.fromScale(0.28, 1.2), 0),
	edge("HurtR", UDim2.fromScale(0.82, -0.1), UDim2.fromScale(0.28, 1.2), 180),
	edge("HurtD", UDim2.fromScale(-0.1, 0.78), UDim2.fromScale(1.2, 0.32), 270),
}

local top = Kit.group("Distance", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 10), 620, 150)
local far = Kit.text(top, { Text = "0 m", Size = 82, Box = UDim2.new(1, 0, 0, 84), Drop = 5 })
local track = Kit.bar(top, 420, 36, UDim2.fromOffset(100, 94), Theme.Gold)
local flag = Kit.new("Frame", { Name = "Best", BackgroundColor3 = Color3.fromHex("ff3d8b"), Size = UDim2.new(0, 9, 1, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), ZIndex = 5, Visible = false, Parent = track.Root })
Kit.round(flag, 5)
Kit.stroke(flag, 3, nil, true)
local hereIcon = Kit.icon(top, "Cow:N", 86, UDim2.fromOffset(78, 108), nil, 6)
local nextIcon = Kit.icon(top, "Lock", 86, UDim2.fromOffset(542, 108), nil, 6)
local nextText = Kit.text(track.Root, { Text = "", Size = 28, Z = 5 })

local held = Kit.group("Held", Vector2.new(1, 0), UDim2.new(1, -20, 0, 18), 430, 148)
local heldCard = Kit.card(held, Theme.White, 30, 6, { Size = UDim2.fromScale(1, 1) })
Kit.fade(heldCard, Theme.Panel, Theme.Deep)
local heldPlate = Kit.card(heldCard, Theme.White, 24, 5, { Size = UDim2.fromOffset(128, 128), Position = UDim2.fromOffset(10, 10) })
local heldShade = Kit.fade(heldPlate, Theme.White, Theme.White)
local heldIcon = Kit.icon(heldPlate, "Pig:N", 140, UDim2.fromScale(0.5, 0.46), nil, 5)
local heldName = Kit.text(heldCard, { Text = "", Size = 42, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(154, 14), Box = UDim2.new(1, -164, 0, 44) })
local heldRow = Kit.new("Frame", { Position = UDim2.fromOffset(150, 74), Size = UDim2.new(1, -156, 0, 50), ZIndex = 4, Parent = heldCard })
Kit.row(heldRow, 14, true)
local _, luckText = Cards.chip(heldRow, "Clover", "1.00X", Theme.Clover, 48, 1)
local _, coinText = Cards.chip(heldRow, "Coin", "0", Theme.Gold, 48, 2)

local bar = Kit.group("Grip", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -18), 640, 84)
local barBack = Kit.card(bar, Theme.Slot, 27, 6, { Position = UDim2.fromOffset(48, 16), Size = UDim2.fromOffset(582, 54) })
local barRoom = Kit.new("Frame", { Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), ZIndex = 2, Parent = barBack })
local barLag = Kit.card(barRoom, Theme.White, 22, 0, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
local barFill = Kit.card(barRoom, Theme.Cash, 22, 0, { Size = UDim2.fromScale(1, 1), ZIndex = 3 })
Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Theme.White), ColorSequenceKeypoint.new(0.44, Theme.White), ColorSequenceKeypoint.new(0.46, Color3.fromHex("d2cae6")), ColorSequenceKeypoint.new(1, Color3.fromHex("d2cae6")) }), Parent = barFill })
local barText = Kit.text(barBack, { Text = "GRIP", Size = 36, Z = 6 })
local barIcon = Kit.icon(bar, "Grip", 96, UDim2.fromOffset(46, 42), nil, 7)

local streak = Kit.group("Combo", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -108), 520, 66)
local streakText = Kit.text(streak, { Text = "", Size = 50, Color = Theme.Gold, Drop = 4 })
local streakUnder = streak:FindFirstChild("Under") :: TextLabel

local popper = Kit.group("Pops", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.37), 1000, 130)
local hintBox = Kit.group("Hint", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.205, 0), 1000, 88)
local hintCard = Kit.card(hintBox, Theme.Deep, 34, 6, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X })
Kit.pad(hintCard, 36, 0, 36, 0)
local hintText = Kit.text(hintCard, { Text = "", Size = 46, Box = UDim2.new(0, 0, 1, 0) })
hintText.AutomaticSize = Enum.AutomaticSize.X
hintBox.Visible = false

local OUT, IN = UDim2.new(1, 520, 0, 190), UDim2.new(1, -20, 0, 190)
local news = Kit.group("NewTail", Vector2.new(1, 0), OUT, 430, 134)
local newsCard = Kit.card(news, Theme.White, 30, 6, { Size = UDim2.fromScale(1, 1) })
Kit.fade(newsCard, Theme.Paint.Lime.Top, Theme.Paint.Lime.Face, 0.46)
Kit.sheen(newsCard, 30, 2)
local newsIcon = Kit.icon(newsCard, "Trophy", 156, UDim2.fromOffset(64, 58), nil, 5)
local newsTop = Kit.text(newsCard, { Text = "NEW TAIL!", Size = 44, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(146, 14), Box = UDim2.fromOffset(270, 46) })
local newsLine = Kit.text(newsCard, { Text = "", Size = 36, Color = Theme.Gold, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(146, 68), Box = UDim2.fromOffset(270, 42) })

local banner = Kit.group("World", Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.3, 0), 1100, 200)
local bannerText = Kit.text(banner, { Text = "", Size = 124, Line = 9, Drop = 7 })
local bannerUnder = banner:FindFirstChild("Under") :: TextLabel
banner.Visible = false

local leap = Kit.group("Leap", Vector2.new(1, 1), UDim2.new(1, -40, 1, -34), 220, 220)
local leapButton = Kit.button(leap, { W = 216, H = 216, Paint = "Grey", Radius = 108, Lip = 15, Icon = "Leap", IconSize = 138, IconAt = UDim2.fromScale(0.5, 0.46), Name = "LeapButton", Line = 7, Quiet = true }, function() end)
local veil = Kit.new("Frame", { Name = "Veil", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ClipsDescendants = true, ZIndex = 7, Parent = leapButton.Root })
local veilDisc = Kit.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(216, 216), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.45, Parent = veil })
Kit.circle(veilDisc)
local leapKey = Kit.text(leap, { Text = "SPACE", Size = 44, At = UDim2.new(0, 0, 1, -46), Box = UDim2.new(1, 0, 0, 46), Z = 9 })
leapButton.Root.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		Input.press()
	end
end)

local home = Kit.group("GoHome", Vector2.new(1, 1), UDim2.new(1, -72, 1, -304), 176, 176)
local homeButton = Kit.tile(home, "HOME", "Home", "Orange", UDim2.new(), 172, function()
	local fn = Hud.Home
	if fn then
		fn()
	end
end)
local homeKey = Kit.text(homeButton.Root, { Text = "H", Size = 40, Color = Theme.Gold, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(12, 4), Box = UDim2.fromOffset(60, 44), Z = 8 })
home.Visible = false

local all = { top, held, bar, streak, leap }
for _, item in all do
	item.Visible = false
end

local best = 0
local lag = 1
local low = false
local shownFar, shownCoins, shownLuck, shownWorld = -1, -1, -1, 0
local shownHeld = ""
local flash = 0
local clock = 0
local leapOk: boolean? = nil

local function device(kind: string)
	local touch = kind == "Touch"
	leapKey.Visible = not touch
	leapKey.Text = if kind == "Pad" then "A" else "SPACE"
	homeKey.Visible = not touch
	homeKey.Text = if kind == "Pad" then "Y" else "H"
	local scale = leap:FindFirstChildOfClass("UIScale") :: UIScale
	scale.Scale = Kit.size("Hud") * (if touch then 1 else 0.68)
	local wide, tile = 220 * scale.Scale, 176 * Kit.size("Hud")
	leap.Position = UDim2.new(1, if touch then -34 else -28, 1, if touch then -28 else -24)
	home.Position = UDim2.new(1, (if touch then -34 else -28) - (wide - tile) / 2, 1, (if touch then -28 else -24) - wide - 12)
end
table.insert(Input.Changed, device);
(Workspace.CurrentCamera :: Camera):GetPropertyChangedSignal("ViewportSize"):Connect(function()
	device(Input.Kind)
end)

local function redden(level: number)
	for _, item in edges do
		item.BackgroundTransparency = 1 - level
	end
end

function Hud.start(sim: any, profile: any)
	best = profile.Best
	lag = 1
	shownFar, shownCoins, shownLuck, shownWorld, shownHeld = -1, -1, -1, 0, ""
	leapOk = nil
	home.Visible = false
	Hud.combo(1, 0)
	Hud.held(sim.Last)
	redden(0)
	Hud.hint("", 0)
	device(Input.Kind)
end

function Hud.run(on: boolean)
	for _, item in all do
		item.Visible = on
	end
	if on then
		Kit.pop(bar)
		Kit.pop(top)
		Kit.pop(held)
	else
		home.Visible = false
		redden(0)
	end
end

function Hud.stop()
	Hud.run(false)
	Hud.hint("", 0)
end

function Hud.held(mount: any)
	local key = mount.Name .. ":" .. mount.Variant
	if key == shownHeld then
		return
	end
	shownHeld = key
	local rank = Cards.rank(mount.Name)
	Icons.set(heldIcon, Icons.animal(mount.Name, mount.Variant))
	heldShade.Color = ColorSequence.new(Util.hex(rank.Top), Util.hex(rank.Low))
	local title = Animals.title(mount.Name, mount.Variant)
	heldName.Text = title
	heldName.TextSize = if #title > 15 then 29 elseif #title > 11 then 35 else 42
	Cards.dye(heldName, { Id = 0, Name = mount.Name, Variant = mount.Variant, Size = 1, Odds = 2 })
	Kit.pop(heldPlate, 0.6)
end

local function distance(s: number)
	local meters = math.max(0, math.floor(s))
	if meters == shownFar then
		return
	end
	shownFar = meters
	far.Text = Util.comma(meters) .. " m";
	(top:FindFirstChild("Under") :: TextLabel).Text = far.Text
	far.TextColor3 = if meters > best and best > 0 then Theme.Gold else Theme.White
	local index = Worlds.at(meters)
	local here, after = Worlds.List[index], Worlds.List[index + 1]
	if index ~= shownWorld then
		shownWorld = index
		track.Paint(Util.hex(here.Color))
		Icons.set(hereIcon, FACES[index] .. ":N")
		Icons.set(nextIcon, if not after then "Trophy" elseif best >= after.From then FACES[index + 1] .. ":N" else "Lock")
		flag.Visible = after ~= nil and best > here.From and best < after.From
		if flag.Visible and after then
			flag.Position = UDim2.fromScale((best - here.From) / (after.From - here.From), 0.5)
		end
	end
	if after then
		track.Set((meters - here.From) / (after.From - here.From))
		nextText.Text = after.Show .. " " .. Util.comma(after.From - meters) .. " m"
	else
		track.Set(1)
		nextText.Text = "TO INFINITY"
	end
end

function Hud.live(sim: any, dt: number)
	clock += dt
	distance(sim.S)
	local coins = math.floor(sim.Coins)
	if coins ~= shownCoins then
		shownCoins = coins
		coinText.Text = Util.short(coins)
	end
	local luck = math.floor(sim:luck() * 100)
	if luck ~= shownLuck then
		shownLuck = luck
		luckText.Text = string.format("%.2fX", luck / 100)
	end
	local part = math.clamp(sim.Grip / sim.Max, 0, 1)
	lag = if lag > part then math.max(part, lag - dt * 0.55) else part
	barFill.Size = UDim2.fromScale(math.max(part, 0.001), 1)
	barLag.Size = UDim2.fromScale(math.max(lag, 0.001), 1)
	barText.Text = Util.short(math.ceil(sim.Grip))
	barFill.BackgroundColor3 = if part > 0.5 then Theme.Gold:Lerp(Theme.Cash, (part - 0.5) * 2) else Theme.Bad:Lerp(Theme.Gold, part * 2)
	low = part < 0.28 and sim.Phase == "Drag"
	flash = math.max(0, flash - dt * 3)
	local beat = if low then 0.5 + math.sin(clock * 11) * 0.5 else 0
	barIcon.Rotation = if low then math.sin(clock * 40) * 9 else math.sin(clock * 5) * 3
	redden(math.max(flash * 0.5, beat * 0.42))
	local cool = if sim.CoolMax > 0 then math.clamp(sim.Cool / sim.CoolMax, 0, 1) else 0
	veil.Size = UDim2.fromScale(1, if sim.Phase == "Leap" then 1 else cool)
	local ok = sim.Lock ~= nil and cool == 0 and (sim.Phase == "Drag" or sim.Phase == "Tumble")
	if ok ~= leapOk then
		leapOk = ok
		leapButton.Paint(if ok then "Lime" else "Grey")
	end
	local safe = sim.Phase == "Drag" and sim.Top - sim.Start >= Config.Home.Metres
	if safe ~= home.Visible and bar.Visible then
		home.Visible = safe
		if safe then
			Kit.pop(home, 0.4)
		end
	end
end

function Hud.guest(s: number)
	distance(s)
end

function Hud.hurt()
	flash = 1
end

function Hud.combo(multiplier: number, count: number)
	streakText.Text = if count >= 2 then "x" .. string.format("%.1f", multiplier) .. " COMBO" else ""
	streakUnder.Text = streakText.Text
	if count >= 2 then
		Kit.pop(streak, 1.35)
	end
end

local pops: { Frame } = {}

function Hud.pop(text: string, color: string, size: number)
	for index = #pops, 1, -1 do
		local old = pops[index]
		if old.Parent == nil then
			table.remove(pops, index)
		else
			Kit.tween(old, 0.15, { Position = old.Position - UDim2.fromOffset(0, 40 + 56 * size) })
		end
	end
	local box = Kit.new("Frame", { Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = math.random(-4, 4), Parent = popper })
	Kit.text(box, { Text = text, Size = 78 * size, Color = Util.hex(color), Z = 6, Drop = 6 })
	Kit.pop(box, 0.3)
	table.insert(pops, box)
	task.delay(0.75, function()
		Kit.tween(box, 0.2, { Position = box.Position - UDim2.fromOffset(0, 40) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local scale = box:FindFirstChildOfClass("UIScale")
		if scale then
			Kit.tween(scale, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		end
		task.wait(0.22)
		box:Destroy()
	end)
end

local hintAt = 0

function Hud.hint(text: string, time: number, high: boolean?)
	hintAt += 1
	local mine = hintAt
	if text == "" then
		hintBox.Visible = false
		return
	end
	hintText.Text = text
	hintBox.Position = UDim2.new(0.5, 0, if high then 0.05 else 0.205, 0)
	hintBox.Visible = true
	Kit.pop(hintBox, 0.7)
	task.delay(time, function()
		if hintAt == mine then
			hintBox.Visible = false
		end
	end)
end

local queue: { { any } } = {}
local showing = false

local function showTail()
	if showing then
		return
	end
	showing = true
	while #queue > 0 do
		local row = table.remove(queue, 1) :: { any }
		local name, variant = row[1], row[2]
		Icons.set(newsIcon, Icons.animal(name, variant))
		newsTop.Text = if variant > 1 then string.upper(Animals.Variants[variant].Name) .. "!" else "NEW TAIL!"
		newsLine.Text = "+" .. string.format("%.4g", Animals.bonus(name, variant) / 4) .. "% grip"
		Kit.tween(news, 0.3, { Position = IN }, Enum.EasingStyle.Back)
		task.wait(if #queue > 1 then 0.9 else 1.5)
		Kit.tween(news, 0.2, { Position = OUT }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.22)
	end
	showing = false
end

function Hud.tail(name: string, variant: number)
	table.insert(queue, { name, variant })
	task.spawn(showTail)
end

function Hud.world(index: number)
	local world = Worlds.List[index]
	bannerText.Text, bannerUnder.Text = world.Show, world.Show
	bannerText.TextColor3 = Util.hex(world.Color):Lerp(Theme.White, 0.3)
	banner.Visible = true
	Kit.pop(banner, 0.3)
	task.delay(1.9, function()
		banner.Visible = false
	end)
end

function Hud.second(name: string, variant: number, answer: (boolean) -> ())
	Chance.ask(name, variant, answer)
end

function Hud.follow(on: boolean)
	top.Visible = on
	leap.Visible = on
	if on then
		device(Input.Kind)
		shownFar, shownWorld = -1, 0
		veil.Size = UDim2.fromScale(1, 0)
		leapOk = nil
		leapButton.Paint("Lime")
		Hud.hint(if Input.Kind == "Touch" then "Tap fast to help them hold on" elseif Input.Kind == "Pad" then "Mash A to help them hold on" else "Mash SPACE to help them hold on", 5)
	else
		Hud.hint("", 0)
	end
end

local pulls = 0
function Hud.pull()
	pulls += 1
	Kit.pop(leapButton.Root, 0.8, 0.12)
	if pulls % 4 == 1 then
		Hud.pop("PULL!", "8dff3a", 0.8)
	end
end

local thanked = 0
function Hud.helped(name: string)
	if os.clock() - thanked > 2.5 then
		thanked = os.clock()
		Hud.pop(name .. " HELPS!", "7fd6ff", 0.7)
	end
end

return Hud
