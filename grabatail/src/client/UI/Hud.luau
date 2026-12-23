--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Input = require(script.Parent.Parent.Input)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)

local Hud = {}
Hud.OnResult = nil :: ((any, number, boolean) -> ())?
Hud.OnSecond = nil :: (((boolean) -> ()) -> ())?

local top = Kit.group("Distance", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 10), 460, 120)
local far = Kit.text(top, { Text = "0", Size = 64, Line = 5, Box = UDim2.new(1, 0, 0, 62) })
local track = Kit.card(top, Kit.Navy, 11, 4, { Position = UDim2.fromOffset(60, 72), Size = UDim2.fromOffset(340, 22) })
local fill = Kit.card(track, Kit.Yellow, 11, 0, { Size = UDim2.fromScale(0, 1), ZIndex = 2 })
local flag = Kit.new("Frame", { BackgroundColor3 = Kit.Pink, Size = UDim2.new(0, 5, 1, 10), Position = UDim2.new(0, 0, 0, -5), ZIndex = 4, Visible = false, Parent = track })
Kit.round(flag, 3)
local nextIcon = Kit.icon(top, "Trophy", 58, UDim2.fromOffset(424, 82))
local nextText = Kit.text(top, { Text = "", Size = 20, Line = 3, Font = Kit.Title, At = UDim2.fromOffset(60, 73), Box = UDim2.fromOffset(340, 20), Z = 5 })

local purse = Kit.group("Purse", Vector2.new(0, 0), UDim2.new(0.5, 250, 0, 16), 210, 60)
local purseCard = Kit.card(purse, Kit.Navy, 22, 0, { Size = UDim2.fromOffset(178, 48), Position = UDim2.fromOffset(20, 6), BackgroundTransparency = 0.25 })
Kit.icon(purse, "Coin", 60, UDim2.fromOffset(28, 30))
local purseText = Kit.text(purseCard, { Text = "0", Size = 32, Line = 3, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(44, 0), Box = UDim2.new(1, -48, 1, 0) })

local bar = Kit.group("Grip", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -20), 560, 74)
local barBack = Kit.card(bar, Kit.Navy, 24, 5, { Position = UDim2.fromOffset(50, 16), Size = UDim2.fromOffset(500, 46) })
local barRoom = Kit.new("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ZIndex = 2, Parent = barBack })
local barLag = Kit.card(barRoom, Kit.White, 20, 0, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
local barFill = Kit.card(barRoom, Kit.Lime, 20, 0, { Size = UDim2.fromScale(1, 1), ZIndex = 3 })
local gloss = Kit.new("Frame", { BackgroundColor3 = Kit.White, BackgroundTransparency = 0.65, Position = UDim2.new(0, 10, 0, 5), Size = UDim2.new(1, -20, 0, 8), ZIndex = 4, Parent = barFill })
Kit.round(gloss, 4)
local barText = Kit.text(barBack, { Text = "GRIP", Size = 28, Line = 3.5, Z = 6 })
local barIcon = Kit.icon(bar, "Grip", 92, UDim2.fromOffset(40, 38), nil, 7)

local streak = Kit.group("Combo", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -100), 320, 60)
local streakText = Kit.text(streak, { Text = "", Size = 40, Line = 4, Color = Kit.Yellow })

local popper = Kit.group("Pops", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.4), 700, 100)
local hintBox = Kit.group("Hint", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.215, 0), 700, 64)
local hintCard = Kit.card(hintBox, Kit.Navy, 26, 0, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 100, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0.12 })
Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 28), PaddingRight = UDim.new(0, 28), Parent = hintCard })
local hintText = Kit.text(hintCard, { Text = "", Size = 32, Color = Kit.White, Box = UDim2.new(0, 0, 1, 0) })
hintText.AutomaticSize = Enum.AutomaticSize.X
hintBox.Visible = false

local news = Kit.group("NewTail", Vector2.new(1, 0.5), UDim2.new(1, 420, 0.235, 0), 360, 116)
local newsCard = Kit.card(news, Kit.Cream, 26, 5, { Size = UDim2.fromScale(1, 1) })
local newsIcon = Kit.icon(newsCard, "Trophy", 128, UDim2.fromOffset(62, 52))
local newsTop = Kit.text(newsCard, { Text = "NEW TAIL!", Size = 32, Line = 4, Color = Kit.Lime, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(130, 12), Box = UDim2.fromOffset(220, 34) })
local newsName = Kit.text(newsCard, { Text = "", Size = 26, Color = Kit.Navy, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(130, 46), Box = UDim2.fromOffset(220, 30) })
local newsLine = Kit.text(newsCard, { Text = "", Size = 22, Font = Kit.Body, Color = Color3.fromHex("7a6a9a"), X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(130, 76), Box = UDim2.fromOffset(220, 26) })

local banner = Kit.group("World", Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.36, 0), 900, 130)
local bannerText = Kit.text(banner, { Text = "", Size = 96, Line = 8 })
banner.Visible = false

local leap = Kit.group("Leap", Vector2.new(1, 1), UDim2.new(1, -34, 1, -30), 190, 190)
local leapButton: Kit.Button
leapButton = Kit.button(leap, { W = 184, H = 184, Color = Kit.Grey, Radius = 92, Lip = 12, Icon = "Leap", IconSize = 150, IconAt = UDim2.fromScale(0.5, 0.48), Name = "LeapButton" }, function() end)
leapButton.Root.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch then
		Input.press()
	end
end)

local hurt = Kit.new("Frame", { Name = "Hurt", BackgroundColor3 = Kit.Red, BackgroundTransparency = 1, Size = UDim2.fromScale(1.2, 1.2), Position = UDim2.fromScale(-0.1, -0.1), ZIndex = 1, Parent = Kit.Gui })

local all = { top, purse, bar, streak, leap }
for _, item in all do
	item.Visible = false
end

local best = 0
local lag = 1
local low = false
local shownFar, shownCoins = -1, -1
local flash = 0
local clock = 0
local leapOk = false

function Hud.start(sim: any, profile: any)
	best = profile.Best
	lag = 1
	shownFar, shownCoins = -1, -1
	Hud.combo(1, 0)
	hurt.BackgroundTransparency = 1
	Hud.hint("", 0)
end

function Hud.run(on: boolean)
	for _, item in all do
		item.Visible = on and (item ~= leap or Input.Kind == "Touch")
	end
	streak.Visible = on
	if on then
		Kit.pop(bar)
		Kit.pop(top)
	else
		hurt.BackgroundTransparency = 1
	end
end

function Hud.stop()
	Hud.run(false)
	Hud.hint("", 0)
end

table.insert(Input.Changed, function(kind)
	if top.Visible then
		leap.Visible = kind == "Touch"
	end
end)

local green, amber, red = Kit.Lime, Kit.Yellow, Kit.Red

local function distance(s: number)
	local meters = math.max(0, math.floor(s))
	if meters ~= shownFar then
		shownFar = meters
		far.Text = Util.comma(meters) .. " m"
		local index = Worlds.at(meters)
		local here, after = Worlds.List[index], Worlds.List[index + 1]
		if after then
			local t = (meters - here.From) / (after.From - here.From)
			fill.Size = UDim2.fromScale(math.clamp(t, 0.03, 1), 1)
			fill.BackgroundColor3 = Util.hex(here.Color)
			nextText.Text = after.Show
			Icons.set(nextIcon, if best >= after.From then ({ "Cow", "Elephant", "Gorilla", "PolarBear", "TRex", "Unicorn" })[index + 1] .. ":N" else "Lock")
		else
			fill.Size = UDim2.fromScale(1, 1)
			nextText.Text = "TO INFINITY"
			Icons.set(nextIcon, "Trophy")
		end
		if after and best > here.From and best < after.From then
			flag.Visible = true
			flag.Position = UDim2.new((best - here.From) / (after.From - here.From), -2, 0, -5)
		else
			flag.Visible = false
		end
		far.TextColor3 = if meters > best and best > 0 then Kit.Yellow else Kit.White
	end
end

function Hud.live(sim: any)
	clock += 1 / 60
	distance(sim.S)
	local coins = math.floor(sim.Coins)
	if coins ~= shownCoins then
		shownCoins = coins
		purseText.Text = Util.short(coins)
	end
	local part = math.clamp(sim.Grip / sim.Max, 0, 1)
	lag = if lag > part then math.max(part, lag - 0.009) else part
	barFill.Size = UDim2.fromScale(math.max(part, 0.001), 1)
	barLag.Size = UDim2.fromScale(math.max(lag, 0.001), 1)
	barText.Text = "GRIP " .. Util.short(math.ceil(sim.Grip))
	barFill.BackgroundColor3 = if part > 0.5 then amber:Lerp(green, (part - 0.5) * 2) else red:Lerp(amber, part * 2)
	low = part < 0.28 and sim.Phase == "Drag"
	flash = math.max(0, flash - 0.05)
	local beat = if low then 0.5 + math.sin(clock * 11) * 0.5 else 0
	barIcon.Rotation = if low then math.sin(clock * 40) * 9 else math.sin(clock * 5) * 3
	hurt.BackgroundTransparency = 1 - math.max(flash * 0.2, beat * 0.1)
	local ok = sim.Lock ~= nil and (sim.Phase == "Drag" or sim.Phase == "Tumble")
	if ok ~= leapOk then
		leapOk = ok
		leapButton.Paint(if ok then Kit.Lime else Kit.Grey)
	end
end

function Hud.guest(s: number)
	distance(s)
end

function Hud.hurt()
	flash = 1
end

function Hud.alert(_on: boolean) end

function Hud.combo(multiplier: number, count: number)
	streakText.Text = if count >= 2 then count .. " LEAPS  x" .. string.format("%.1f", multiplier) else ""
	if count >= 2 then
		Kit.pop(streak, 1.35)
	end
end

local pops: { TextLabel } = {}

function Hud.pop(text: string, color: string, size: number)
	for index = #pops, 1, -1 do
		local old = pops[index]
		if old.Parent == nil then
			table.remove(pops, index)
		else
			Kit.tween(old, 0.15, { Position = old.Position - UDim2.fromOffset(0, 58) })
		end
	end
	local label = Kit.text(popper, { Text = text, Size = 56 * size, Line = 5, Color = Util.hex(color), Z = 6 })
	label.Rotation = math.random(-5, 5)
	Kit.pop(label, 0.3)
	table.insert(pops, label)
	task.delay(0.75, function()
		local stroke = label:FindFirstChildOfClass("UIStroke")
		Kit.tween(label, 0.22, { TextTransparency = 1, Position = label.Position - UDim2.fromOffset(0, 30) })
		if stroke then
			Kit.tween(stroke, 0.22, { Transparency = 1 })
		end
		task.wait(0.24)
		label:Destroy()
	end)
end

local hintAt = 0

function Hud.hint(text: string, time: number)
	hintAt += 1
	local mine = hintAt
	if text == "" then
		hintBox.Visible = false
		return
	end
	hintText.Text = text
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
		newsTop.TextColor3 = if variant > 1 then Util.hex(Animals.Variants[variant].Color) else Kit.Lime
		newsName.Text = Animals.ByName[name].Show
		newsLine.Text = "+" .. string.format("%.4g", Animals.bonus(name, variant) / 4) .. "% grip forever"
		Kit.tween(news, 0.3, { Position = UDim2.new(1, -20, 0.235, 0) }, Enum.EasingStyle.Back)
		task.wait(if #queue > 1 then 0.9 else 1.5)
		Kit.tween(news, 0.2, { Position = UDim2.new(1, 420, 0.235, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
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
	bannerText.Text = world.Show
	bannerText.TextColor3 = Util.hex(world.Color):Lerp(Color3.new(1, 1, 1), 0.35)
	banner.Visible = true
	Kit.pop(banner, 0.3)
	task.delay(1.9, function()
		banner.Visible = false
	end)
end

function Hud.second(answer: (boolean) -> ())
	local fn = Hud.OnSecond
	if fn then
		fn(answer)
	else
		answer(false)
	end
end

function Hud.result(result: any, world: number, guest: boolean)
	local fn = Hud.OnResult
	if fn then
		fn(result, world, guest)
	end
end

function Hud.follow(on: boolean)
	top.Visible = on
	leap.Visible = on and Input.Kind == "Touch"
	if on then
		leapButton.Paint(Kit.Lime)
		Hud.hint(if Input.Kind == "Touch" then "Tap fast to help them hold on" elseif Input.Kind == "Pad" then "Mash A to help them hold on" else "Mash SPACE to help them hold on", 5)
	else
		Hud.hint("", 0)
	end
end

local pulls = 0
function Hud.pull()
	pulls += 1
	if pulls % 4 == 1 then
		Hud.pop("PULL!", "8ee53f", 0.8)
	end
end

local thanked = 0
function Hud.helped(name: string)
	if os.clock() - thanked > 2.5 then
		thanked = os.clock()
		Hud.pop(name .. " HELPS!", "7ad3ff", 0.7)
	end
end

return Hud
