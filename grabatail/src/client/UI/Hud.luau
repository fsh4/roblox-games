--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Config = require(Shared.Config)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Input = require(script.Parent.Parent.Input)
local Cards = require(script.Parent.Cards)
local Chance = require(script.Parent.Chance)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Powers = require(script.Parent.Powers)
local Shine = require(script.Parent.Shine)
local Slots = require(script.Parent.Slots)
local Theme = require(script.Parent.Theme)

local Hud = {}
Hud.Home = nil :: (() -> ())?

local FACES: { [string]: string } = { Meadow = "Cow", City = "Raccoon", Savanna = "Elephant", Jungle = "Gorilla", Reef = "Clownfish", Snow = "PolarBear", Dino = "TRex", Toy = "BalloonDog", Moon = "Unicorn", Myth = "Kitsune", Rift = "PrismFox", Story = "Chapterjaw" }

local function edge(name: string, at: UDim2, size: UDim2, turn: number): Frame
	local frame = Kit.new("Frame", { Name = name, BackgroundColor3 = Color3.fromHex("ff2338"), Position = at, Size = size, ZIndex = 1, Parent = Kit.Wide })
	Kit.new("UIGradient", { Rotation = turn, Transparency = NumberSequence.new(0, 1), Parent = frame })
	frame.BackgroundTransparency = 1
	return frame
end
local edges = {
	edge("HurtL", UDim2.fromScale(-0.05, -0.05), UDim2.fromScale(0.23, 1.1), 0),
	edge("HurtR", UDim2.fromScale(0.82, -0.05), UDim2.fromScale(0.23, 1.1), 180),
	edge("HurtT", UDim2.fromScale(-0.05, -0.05), UDim2.fromScale(1.1, 0.25), 90),
	edge("HurtD", UDim2.fromScale(-0.05, 0.76), UDim2.fromScale(1.1, 0.29), 270),
}

local top = Kit.group("Distance", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 6), 620, 150)
local far = Kit.text(top, { Text = "0 m", Size = 92, Box = UDim2.new(1, 0, 0, 88) })
local track = Kit.bar(top, 430, 40, UDim2.fromOffset(95, 94), Theme.Gold)
local flag = Kit.new("Frame", { Name = "Best", BackgroundColor3 = Color3.fromHex("ff3d8b"), Size = UDim2.new(0, 9, 1, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), ZIndex = 5, Visible = false, Parent = track.Root })
Kit.stroke(flag, 4, nil, true)
local hereIcon = Kit.icon(top, "Cow:N", 100, UDim2.fromOffset(76, 110), nil, 6)
local nextIcon = Kit.icon(top, "Lock", 100, UDim2.fromOffset(544, 110), nil, 6)
local nextText = Kit.text(track.Root, { Text = "", Size = 36, Z = 5 })

local held = Kit.group("Held", Vector2.new(1, 0), UDim2.new(1, -22, 0, 14), 470, 150, "Held")
local heldRays = Kit.art(held, "Rays", 190, UDim2.fromOffset(396, 76), Theme.White, 0.35, 2)
Shine.spin(heldRays, 0)
local heldIcon = Kit.icon(held, "Pig:N", 168, UDim2.fromOffset(396, 74), nil, 5)
local heldName = Kit.text(held, { Text = "", Size = 50, X = Enum.TextXAlignment.Right, At = UDim2.fromOffset(0, 12), Box = UDim2.fromOffset(312, 54) })
local heldRow = Kit.new("Frame", { Position = UDim2.fromOffset(0, 74), Size = UDim2.fromOffset(312, 54), ZIndex = 4, Parent = held })
Kit.row(heldRow, 16, true, Enum.HorizontalAlignment.Right)
local _, luckText = Cards.chip(heldRow, "Clover", "1.00x", Theme.Clover, 52, 1)
local _, coinText = Cards.chip(heldRow, "Coin", "0", Theme.Gold, 52, 2)

Slots.build(held, 160)

local bar = Kit.group("Grip", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -16), 660, 92)
local barBack = Kit.card(bar, Theme.Empty, 14, 6, { Position = UDim2.fromOffset(52, 18), Size = UDim2.fromOffset(596, 58) })
local barLag = Kit.card(barBack, Theme.White, 14, 0, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
local barFill = Kit.card(barBack, Theme.Cash, 14, 0, { Size = UDim2.fromScale(1, 1), ZIndex = 3 })
Kit.fade(barFill, Theme.White, Color3.fromHex("bfc2cf"))
Kit.new("Frame", { Name = "End", BackgroundColor3 = Theme.Ink, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 6, 1, 0), ZIndex = 4, Parent = barFill })
local barText = Kit.text(barBack, { Text = "", Size = 50, Z = 6 })
local barIcon = Kit.icon(bar, "Grip", 118, UDim2.fromOffset(50, 44), nil, 7)

Powers.build(bar)

local streak = Kit.group("Combo", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -108), 420, 50)
local streakText = Kit.text(streak, { Text = "", Size = 44, Color = Theme.Gold })

local WORD_AT = 152
local wordBox = Kit.group("Word", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 0), 900, 64)
local wordText = Kit.text(wordBox, { Text = "", Size = 52, Z = 6 })
wordBox.Visible = false
local hintBox = Kit.group("Hint", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 0), 1500, 72)
local hintText = Kit.text(hintBox, { Text = "", Size = 56, Rich = true })
hintBox.Visible = false

local function shelf(out: boolean): UDim2
	return UDim2.new(1, if out then 520 else -20, 0, 20 + 276 * Kit.size("Held"))
end
local news = Kit.group("NewTail", Vector2.new(1, 0), shelf(true), 430, 134)
local newsCard = Kit.card(news, Theme.White, 20, 6, { Size = UDim2.fromScale(1, 1) })
Kit.fade(newsCard, Theme.Paint.Lime.Top, Theme.Paint.Lime.Face)
Kit.round(Kit.studs(newsCard, 40, 0.72, 1), 20)
local newsIcon = Kit.icon(newsCard, "Trophy", 168, UDim2.fromOffset(62, 58), nil, 5)
local newsTop = Kit.text(newsCard, { Text = "New tail!", Size = 52, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(148, 14), Box = UDim2.fromOffset(270, 54) })
local newsLine = Kit.text(newsCard, { Text = "", Size = 42, Color = Theme.Gold, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(148, 70), Box = UDim2.fromOffset(270, 46) })

local leap = Kit.group("Leap", Vector2.new(1, 1), UDim2.new(1, -40, 1, -34), 220, 220)
local leapButton = Kit.button(leap, { W = 216, H = 216, Paint = "Grey", Radius = 108, Lip = 15, Icon = "Leap", IconSize = 158, IconAt = UDim2.fromScale(0.5, 0.46), Name = "LeapButton", Line = 7, Quiet = true }, function() end)
local veil = Kit.new("Frame", { Name = "Veil", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ClipsDescendants = true, ZIndex = 7, Parent = leapButton.Root })
local veilDisc = Kit.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(216, 216), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.45, Parent = veil })
Kit.circle(veilDisc)
local leapKey = Kit.text(leap, { Text = "SPACE", Size = 48, At = UDim2.new(0, 0, 1, -46), Box = UDim2.new(1, 0, 0, 46), Z = 9 })
local leapWhat = Kit.text(leap, { Text = "", Size = 46, At = UDim2.new(0, -60, 0, -50), Box = UDim2.new(1, 120, 0, 46), Z = 9 })
leapWhat.Visible = false
leapButton.Root.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		Input.press()
	end
end)

local home = Kit.group("GoHome", Vector2.new(0, 1), UDim2.new(0, 8, 1, -2), 112, 44, "Home", Kit.Bar)
local homeButton = Kit.button(home, { W = 112, H = 44, Paint = "Orange", Text = "Home", TextSize = 24, TextAt = UDim2.fromOffset(42, -1), TextBox = UDim2.new(1, -50, 1, 0), Icon = "Home", IconSize = 34, IconAt = UDim2.fromOffset(24, 20), Name = "Home", Lip = 4, Radius = 22, Line = 2.5, Plain = true }, function()
	local fn = Hud.Home
	if fn then
		fn()
	end
end)
local homeKey = Kit.card(homeButton.Root, Theme.White, 7, 2, { Name = "Key", Size = UDim2.fromOffset(22, 22), Position = UDim2.new(1, 8, 0.5, -2), AnchorPoint = Vector2.new(0, 0.5), ZIndex = 8 })
local homeLetter = Kit.text(homeKey, { Text = "H", Size = 18, Color = Theme.Ink, Line = 0, Z = 9 })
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
local gate: number? = nil
local flash = 0
local clock = 0
local leapOk: boolean? = nil

local function device(kind: string)
	local touch = kind == "Touch"
	leapKey.Visible = not touch
	leapKey.Text = if kind == "Pad" then "A" else "SPACE"
	homeKey.Visible = not touch
	homeLetter.Text = if kind == "Pad" then "Y" else "H"
	local scale = leap:FindFirstChildOfClass("UIScale") :: UIScale
	scale.Scale = Kit.size("Hud") * (if touch then 1 else 0.68)
	leap.Position = UDim2.new(1, if touch then -34 else -28, 1, if touch then -28 else -24)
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
	gate = sim.Gate
	best = profile.Best
	lag = 1
	shownFar, shownCoins, shownLuck, shownWorld, shownHeld = -1, -1, -1, 0, ""
	leapOk = nil
	leapWhat.Visible = false
	Icons.set(leapButton.Icon :: ImageLabel, "Leap")
	home.Visible = false
	Slots.reset()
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

function Hud.on(): boolean
	return bar.Visible
end

function Hud.stop()
	Hud.run(false)
	Hud.hint("", 0)
end

function Hud.held(mount: any)
	local key = mount.Name .. ":" .. mount.Variant .. ":" .. mount.Size
	if key == shownHeld then
		return
	end
	shownHeld = key
	local rank = Cards.rank(mount.Name)
	Icons.set(heldIcon, Icons.animal(mount.Name, mount.Variant))
	heldRays.ImageColor3 = Util.hex(rank.Top)
	local title = Animals.title(mount.Name, mount.Variant)
	if mount.Size > 1 then
		title = Catch.Sizes[mount.Size].Name .. " " .. title
	end
	heldName.Text = title
	heldName.TextSize = math.min(50, 560 / #title)
	Cards.dye(heldName, { Id = 0, Name = mount.Name, Variant = mount.Variant, Size = 1, Odds = 2 })
	Kit.pop(heldIcon, 0.5)
end

local function distance(s: number)
	local meters = math.max(0, math.floor(s))
	if meters == shownFar then
		return
	end
	shownFar = meters
	far.Text = Util.comma(meters) .. " m"
	far.TextColor3 = if meters > best and best > 0 then Theme.Gold else Theme.White
	local index = Worlds.at(meters)
	local here, after = Worlds.List[index], Worlds.List[index + 1]
	if index ~= shownWorld then
		shownWorld = index
		track.Paint(Util.hex(here.Color))
		Icons.set(hereIcon, FACES[here.Name] .. ":N")
		Icons.set(nextIcon, if not after then "Trophy" elseif best >= after.From then FACES[after.Name] .. ":N" else "Lock")
		flag.Visible = after ~= nil and best > here.From and best < after.From
		if flag.Visible and after then
			flag.Position = UDim2.fromScale((best - here.From) / (after.From - here.From), 0.5)
		end
	end
	if after then
		track.Set((meters - here.From) / (after.From - here.From))
		nextText.Text = (if gate == after.From then "Needs Rebirth " .. (after.Rebirth :: number) else after.Show) .. " " .. Util.comma(after.From - meters) .. " m"
	elseif here.Long and meters < here.From + here.Long then
		track.Set((meters - here.From) / here.Long)
		nextText.Text = (if here.Name == "Story" then "Last page " else "Rift heart ") .. Util.comma(here.From + here.Long - meters) .. " m"
	else
		track.Set(1)
		nextText.Text = "To infinity"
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
		luckText.Text = string.format("%.2fx", luck / 100)
	end
	local part = math.clamp(sim.Grip / sim.Max, 0, 1)
	lag = if lag > part then math.max(part, lag - dt * 0.55) else part
	barFill.Size = UDim2.fromScale(math.max(part, 0.001), 1)
	barLag.Size = UDim2.fromScale(math.max(lag, 0.001), 1)
	barText.Text = if sim.Rush then string.format("RUSH %.1f", sim.Boost) else Util.short(math.ceil(sim.Grip))
	barFill.BackgroundColor3 = if sim.Rush then Color3.fromHSV(clock * 0.7 % 1, 0.6, 1) elseif part > 0.5 then Theme.Gold:Lerp(Theme.Cash, (part - 0.5) * 2) else Theme.Bad:Lerp(Theme.Gold, part * 2)
	low = part < 0.28 and sim.Phase == "Drag" and not sim.Rush
	Slots.live(sim)
	Powers.live(sim)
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

function Hud.gate()
	Kit.pop(far, 1.45, 0.45)
end

local ITEMS = { Honey = { "Honey", "Snack" }, Magnet = { "PowerMagnet", "Magnet" }, Purse = { "PowerPurse", "2x coins" }, Helmet = { "PowerHelmet", "Helmet" } }
local loaded = ""
function Hud.guest(s: number, share: number, item: string, cool: number)
	distance(s)
	barFill.Size = UDim2.fromScale(math.max(share, 0.001), 1)
	barLag.Size = barFill.Size
	barFill.BackgroundColor3 = if share > 0.5 then Theme.Gold:Lerp(Theme.Cash, (share - 0.5) * 2) else Theme.Bad:Lerp(Theme.Gold, share * 2)
	veil.Size = UDim2.fromScale(1, cool)
	if loaded ~= item then
		loaded = item
		Icons.set(leapButton.Icon :: ImageLabel, (ITEMS :: any)[item][1])
		leapWhat.Text = (ITEMS :: any)[item][2]
	end
	if leapOk ~= (cool == 0) then
		leapOk = cool == 0
		leapButton.Paint(if leapOk then "Lime" else "Grey")
		if leapOk then
			Kit.pop(leapButton.Root, 1.2, 0.3)
		end
	end
end

function Hud.hurt()
	flash = 1
end

local combos = 0
function Hud.combo(multiplier: number, count: number)
	combos += 1
	local mine = combos
	streakText.Text = if count >= 2 then "x" .. string.format("%.1f", multiplier) .. " Combo" else ""
	if count >= 2 then
		Kit.pop(streak, 1.35)
		task.delay(1.5, function()
			local scale = streak:FindFirstChildOfClass("UIScale")
			if mine ~= combos or not scale then
				return
			end
			Kit.tween(scale, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			task.wait(0.22)
			if mine == combos then
				streakText.Text = ""
				scale.Scale = Kit.size("Hud")
			end
		end)
	end
end

local word = { At = 0, Rank = 0, Till = 0 }

local pushed = 0
local function under(rows: number): UDim2
	return UDim2.new(0.5, 0, 0, 6 + (WORD_AT + pushed + rows * 64) * Kit.size("Hud"))
end

function Hud.under(): number
	return under(1).Y.Offset
end

function Hud.push(down: number)
	pushed = down
	if wordBox.Visible and down > 0 then
		wordBox.Position = under(0)
	end
	hintBox.Position = under(1)
end

function Hud.word(text: string, color: string, rank: number?, time: number?)
	local weight, now = rank or 1, os.clock()
	if now < word.Till and weight < word.Rank or weight < 3 and now < word.Till + 0.6 then
		return
	end
	word.At += 1
	local mine, stay = word.At, time or 0.8
	word.Rank, word.Till = weight, now + stay
	wordText.Text = text
	wordText.TextColor3 = Util.hex(color)
	wordText.TextTransparency = 0
	wordBox.Position = under(0)
	wordBox.Visible = true
	Kit.pop(wordBox, 0.6, 0.16)
	task.delay(stay, function()
		if mine == word.At then
			wordBox.Visible = false
		end
	end)
end

local hintAt = 0
local hinted = ""

function Hud.hinting(name: string): boolean
	return hintBox.Visible and hinted == name
end

function Hud.saying(): boolean
	return hintBox.Visible
end

function Hud.named(name: string)
	hinted = name
end

function Hud.hint(text: string, time: number, high: boolean?)
	hintAt += 1
	local mine = hintAt
	if text == "" then
		hintBox.Visible = false
		return
	end
	hintText.Text = Theme.tint(text)
	hintBox.Position = if high then UDim2.fromScale(0.5, 0.05) else under(1)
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
		newsTop.Text = if variant > 1 then Animals.Variants[variant].Name .. "!" else "New tail!"
		newsLine.Text = "+" .. string.format("%.4g", Animals.bonus(name, variant) / 4) .. "% grip"
		Kit.tween(news, 0.3, { Position = shelf(false) }, Enum.EasingStyle.Back)
		task.wait(if #queue > 1 then 0.9 else 1.5)
		Kit.tween(news, 0.2, { Position = shelf(true) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.22)
	end
	showing = false
end

function Hud.tail(name: string, variant: number)
	table.insert(queue, { name, variant })
	task.spawn(showTail)
end

function Hud.world(index: number, need: number?, max: number?)
	local world = Worlds.List[index]
	if need and max and max < need then
		Hud.hint("<p>" .. Util.short(need) .. " grip</p> to ride well here", 3)
	end
	Hud.word(world.Show, Util.hex(world.Color):Lerp(Theme.White, 0.3):ToHex(), 4, 1.7)
	Kit.pop(hereIcon, 1.6, 0.4)
end

function Hud.second(name: string, variant: number, answer: (boolean) -> ())
	Chance.ask(name, variant, answer)
end

function Hud.follow(on: boolean)
	top.Visible = on
	leap.Visible = on
	bar.Visible = on
	leapWhat.Visible = on
	if on then
		loaded = ""
		barText.Text = "Their grip"
		Kit.pop(leap, 0.4)
		device(Input.Kind)
		shownFar, shownWorld = -1, 0
		leapOk = nil
		Hud.hint(if Input.Kind == "Touch" then "<y>Tap</y> to throw them a snack!" elseif Input.Kind == "Pad" then "<y>A</y> throws them a snack!" else "<y>Space</y> throws them a snack!", 5)
	else
		Icons.set(leapButton.Icon :: ImageLabel, "Leap")
		Hud.hint("", 0)
	end
end

function Hud.pull()
	Kit.pop(leapButton.Root, 0.8, 0.12)
end

function Hud.helped(name: string, item: string)
	Hud.word(name .. ": " .. (ITEMS :: any)[item][2] .. "!", "7fd6ff", 1, 1.1)
end

Hud.LeapButton, Hud.HomeButton, Hud.GripBar = leapButton.Root, homeButton.Root, bar

return Hud
