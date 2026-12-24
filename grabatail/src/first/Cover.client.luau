--!strict
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Pictures: { [string]: string } = require(script.Parent:WaitForChild("Pictures")) :: any
local player = Players.LocalPlayer
local INK, WHITE = Color3.fromHex("0e0c16"), Color3.new(1, 1, 1)
local SKY, HAZE, HILL, GRASS, ROAD, DUST = Color3.fromHex("5fc4ff"), Color3.fromHex("d3f3ff"), Color3.fromHex("79cf6a"), Color3.fromHex("6fd44c"), Color3.fromHex("f0c078"), Color3.fromHex("fff0cd")
local HAY = { Color3.fromHex("f2c53a"), Color3.fromHex("ffdf6b"), Color3.fromHex("d9a11f") }

type Runner = { Picture: string, Size: number, Tail: Vector2, Foot: Vector2, Colors: { Color3 }, Beat: number }
local RUNNERS: { Runner } = {
	{ Picture = "CoverPig", Size = 0.56, Tail = Vector2.new(0.185, 0.45), Foot = Vector2.new(0.45, 0.8), Colors = { Color3.fromHex("ff9db0"), Color3.fromHex("ff6f92") }, Beat = 13 },
	{ Picture = "CoverZebra", Size = 0.62, Tail = Vector2.new(0.255, 0.55), Foot = Vector2.new(0.45, 0.96), Colors = { Color3.fromHex("fbf7ee"), Color3.fromHex("2b2836") }, Beat = 11 },
	{ Picture = "CoverTRex", Size = 0.82, Tail = Vector2.new(0.285, 0.55), Foot = Vector2.new(0.41, 0.95), Colors = { Color3.fromHex("e8502c"), Color3.fromHex("ffb13c") }, Beat = 9 },
}
local HAND, MAN = Vector2.new(0.895, 0.445), 0.37
local LINKS, GROUND, SPEED = 14, 0.8, 1.5
local GAG, BITS = 4.4, 9
local BRICKS = { "ff5a4f", "ff9a2e", "ffd42e", "7fe03a", "35c7f0", "5f86ff", "b065ff", "ff6fb5" }
local COUNT = 16
local THINGS = { { 0, 0, 0.5 }, { 2, 0, 0.46 }, { 1, 0, 0.52 }, { 1, 1, 0.58 }, { 0, 1, 0.66 }, { 0, 0, 0.44 }, { 1, 1, 0.5 } }
local TIPS = {
	"Leap to a rarer animal before your grip runs out",
	"The animal you hold last comes home with you",
	"Animals in your pen earn coins, even while you ride",
	"Press Home to bring your catch back safely",
	"The farther you ride, the luckier your crate",
	"Wear your best tails: worn tails give extra grip",
}

local function make(class: string, props: { [string]: any }): any
	local item = Instance.new(class)
	for key, value in props do
		(item :: any)[key] = value
	end
	return item
end

local gui = make("ScreenGui", { Name = "Cover", IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 100, ResetOnSpawn = false })
local stage = make("Frame", { Name = "Stage", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = WHITE, ClipsDescendants = true, Parent = gui })
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(SKY, HAZE), Parent = stage })

local arts: { ImageLabel } = {}
local function picture(name: string, z: number, props: { [string]: any }?): ImageLabel
	local item = make("ImageLabel", { Name = name, BackgroundTransparency = 1, ImageTransparency = 1, Image = Pictures[name] or "", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z, Parent = stage })
	for key, value in props or {} do
		(item :: any)[key] = value
	end
	table.insert(arts, item)
	return item
end

local function plain(name: string, z: number, color: Color3, round: number?): Frame
	local item = make("Frame", { Name = name, BorderSizePixel = 0, BackgroundColor3 = color, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z, Parent = stage })
	if round then
		make("UICorner", { CornerRadius = UDim.new(round, 0), Parent = item })
	end
	return item
end

local clouds: { ImageLabel }, hills: { Frame }, things: { ImageLabel } = {}, {}, {}
for index = 1, 9 do
	clouds[index] = picture("Puff", 2)
end
for index = 1, 5 do
	hills[index] = plain("Hill", 3, HILL:Lerp(HAZE, 0.25 + index % 2 * 0.2), 0.5)
end
local function strip(z: number, color: Color3): (Frame, ImageLabel)
	local band = plain("Band", z, color)
	band.AnchorPoint = Vector2.zero
	band.ClipsDescendants = true
	local tile = picture("CoverRoad", z, { AnchorPoint = Vector2.zero, ImageColor3 = color, ScaleType = Enum.ScaleType.Tile, Parent = band })
	return band, tile
end
local grass, grassTile = strip(4, GRASS)
for index, thing in THINGS do
	things[index] = picture("CoverSet", 5, { AnchorPoint = Vector2.new(0.5, 0.98), ImageRectOffset = Vector2.new(thing[1] * 341, thing[2] * 512), ImageRectSize = Vector2.new(341, 512) })
end
local road, roadTile = strip(6, ROAD)

local runner = RUNNERS[math.random(#RUNNERS)]
local bale = picture("CoverSet", 8, { ImageRectOffset = Vector2.new(682, 512), ImageRectSize = Vector2.new(341, 512), AnchorPoint = Vector2.new(0.5, 0.98) })
local shadows = { plain("Shadow", 7, INK, 0.5), plain("Shadow", 7, INK, 0.5) }
for _, item in shadows do
	item.BackgroundTransparency = 0.72
end
local rims: { Frame }, links: { Frame } = {}, {}
for index = 1, LINKS do
	rims[index] = plain("Rim", 9, INK, 0.5)
	links[index] = plain("Link", 10, runner.Colors[index % 2 + 1], 0.35)
end
local beast = picture(runner.Picture, 11, { ImageRectSize = Vector2.new(512, 512), AnchorPoint = runner.Foot })
local man = picture("CoverMan", 12, { ImageRectSize = Vector2.new(512, 512), AnchorPoint = HAND })
local puffs: { ImageLabel }, bits: { Frame } = {}, {}
for index = 1, 10 do
	puffs[index] = picture("Puff", 13, { ImageColor3 = DUST })
end
for index = 1, BITS do
	bits[index] = plain("Bit", 14, HAY[index % #HAY + 1], 0.2)
end
local logo = picture("Logo", 15)

local bricks: { Frame } = {}
local tray = plain("Tray", 16, INK, 0.3)
for index = 1, COUNT do
	local color = Color3.fromHex(BRICKS[(index - 1) % #BRICKS + 1])
	local brick = make("Frame", { Name = "Brick", BorderSizePixel = 0, BackgroundColor3 = color, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.new(), ZIndex = 18, Parent = tray })
	make("UICorner", { CornerRadius = UDim.new(0.16, 0), Parent = brick })
	make("Frame", { Name = "Low", BorderSizePixel = 0, BackgroundColor3 = color:Lerp(INK, 0.28), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.2), ZIndex = 19, Parent = brick })
	local stud = make("Frame", { Name = "Stud", BorderSizePixel = 0, BackgroundColor3 = color:Lerp(WHITE, 0.3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.5, 0.42), ZIndex = 19, Parent = brick })
	make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = stud })
	bricks[index] = brick
end

local function line(name: string): (TextLabel, UIStroke)
	local label = make("TextLabel", { Name = name, BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Text = "", ZIndex = 20, Parent = stage })
	return label, make("UIStroke", { Color = INK, LineJoinMode = Enum.LineJoinMode.Round, Parent = label })
end
local tip, tipRing = line("Tip")
local percent, percentRing = line("Percent")

gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local shownArt = false
task.spawn(function()
	ContentProvider:PreloadAsync(arts :: { any })
	shownArt = true
	local slow = TweenInfo.new(0.25)
	for _, item in arts do
		if item.ZIndex ~= 13 then
			TweenService:Create(item, slow, { ImageTransparency = 0 }):Play()
		end
	end
end)

local function loaded(): number
	local value = player:GetAttribute("Loaded")
	return if type(value) == "number" then value else 0
end

local function box(item: GuiObject, x: number, y: number, w: number, h: number)
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(w, h)
end

local function loop(x: number, wide: number, edge: number): number
	return (x + edge) % (wide + edge * 2) - edge
end

local function hop(t: number, at: number, long: number): number
	local k = (t - at) / long
	return if k > 0 and k < 1 then 4 * k * (1 - k) else 0
end

local started = os.clock()
local shown = 0.06
local turn = math.random(#TIPS)
local leaving = 0
local born: { number } = table.create(COUNT, -1)

local function scenery(t: number, w: number, h: number, u: number, way: number)
	local line0 = h * 0.62
	for index, cloud in clouds do
		local group, part = (index - 1) // 3, (index - 1) % 3
		local size = h * (if part == 1 then 0.19 else 0.13)
		box(cloud, loop(w * (group * 0.42 + 0.15) + (part - 1) * h * 0.09 - way * 0.04, w, h * 0.3), h * (0.12 + group % 2 * 0.13) + (if part == 1 then -h * 0.02 else h * 0.012), size, size)
	end
	for index, hill in hills do
		local size = h * (0.8 + index % 3 * 0.18)
		box(hill, loop(w * index * 0.27 - way * 0.1, w, size * 0.7), line0 + size * 0.24, size * 1.3, size)
	end
	box(grass, 0, line0, w, h - line0)
	box(road, 0, h * 0.72, w, h * 0.28)
	for index, pair in { { grassTile, 0.4, h * 0.11 }, { roadTile, 1, h * 0.17 } } :: { { any } } do
		local tile, share, tall = pair[1], pair[2], pair[3]
		local wide = tall * 2
		tile.TileSize = UDim2.fromOffset(wide, tall)
		box(tile, -(way * share) % wide - wide, if index == 1 then 0 else h * 0.012, w + wide * 2, h * 0.4)
	end
	for index, thing in things do
		local tall = h * THINGS[index][3]
		box(thing, loop(index * (w + h) / #THINGS - way * 0.4, w, h * 0.35), line0 + h * (0.03 + index % 2 * 0.03), tall * 341 / 512, tall)
	end
end

local function chase(t: number, w: number, h: number, u: number, way: number, out: number)
	local base = h * GROUND
	local ax, mx = w * 0.5 + u * 0.4 + out * w * 1.2, w * 0.5 - u * 0.2 + out * w * 1.2
	local round = t % GAG
	local bx = w * 0.5 + u * 0.4 + (1.5 - round) * SPEED * u
	local over, hit = 1.5, 1.5 + (ax - mx) / (SPEED * u)
	local leap = hop(round, over - 0.34, 0.68)
	local toss = hop(round, hit, 0.75)
	local beat = t * runner.Beat
	local frame = math.floor(beat * 4 / (math.pi * 2)) % 4
	local size = runner.Size * u
	local ay = base - math.abs(math.sin(beat)) * u * 0.02 - leap * u * 0.2
	box(beast, ax, ay, size, size)
	beast.ImageRectOffset = Vector2.new(frame % 2 * 512, frame // 2 * 512)
	beast.Rotation = math.sin(beat) * 2 - (if leap > 0 then math.cos((round - over + 0.34) / 0.68 * math.pi) * 13 else 0)
	local bump = math.abs(math.sin(t * 6.3)) * 0.035 + math.abs(math.sin(t * 9.1 + 1)) * 0.015
	local my = base - u * (0.09 + bump + toss * 0.24)
	box(man, mx, my, MAN * u, MAN * u)
	local flap = math.floor(t * 13) % 4
	man.ImageRectOffset = Vector2.new(flap % 2 * 512, flap // 2 * 512)
	man.Rotation = math.sin(t * 6.3) * 5 - toss * 26
	box(shadows[1], ax, base + u * 0.004, size * 0.62 * (1 - leap * 0.3), u * 0.045)
	box(shadows[2], mx - u * 0.17, base + u * 0.01, u * 0.33 * (1 - toss * 0.35), u * 0.035)
	bale.Visible = round < hit
	box(bale, bx, base + u * 0.012, u * 0.27, u * 0.27 * 512 / 341)
	for index, bit in bits do
		local k = (round - hit) / 0.8
		bit.Visible = k > 0 and k < 1 and shownArt
		if bit.Visible then
			local angle = index / BITS * math.pi * 1.5 - 0.3
			local far = u * (0.16 + index % 3 * 0.07) * (1 - (1 - k) ^ 2)
			local small = u * (0.022 + index % 3 * 0.009) * (1 - k * 0.6)
			box(bit, mx - k * u * 0.4 + math.cos(angle) * far, base - u * 0.08 - math.sin(angle) * far + k * k * u * 0.22, small * 1.7, small)
			bit.Rotation = index * 40 + k * 400
		end
	end
	local spin = math.rad(beast.Rotation)
	local arm = (runner.Tail - runner.Foot) * size
	local from = Vector2.new(ax + arm.X * math.cos(spin) - arm.Y * math.sin(spin), ay + arm.X * math.sin(spin) + arm.Y * math.cos(spin))
	local to = Vector2.new(mx + u * 0.012, my)
	local middle = (from + to) / 2 + Vector2.new(0, math.sin(t * 11) * u * 0.035 - leap * u * 0.05 - u * 0.02)
	local before = from
	for index = 1, LINKS do
		local k = index / LINKS
		local at = from:Lerp(middle, k):Lerp(middle:Lerp(to, k), k)
		local gap = at - before
		local thick = u * (0.05 - 0.018 * k)
		local center, long = (at + before) / 2, gap.Magnitude + thick * 0.55
		local angle = math.deg(math.atan2(gap.Y, gap.X))
		box(links[index], center.X, center.Y, long, thick)
		box(rims[index], center.X, center.Y, long + u * 0.018, thick + u * 0.018)
		links[index].Rotation, rims[index].Rotation = angle, angle
		links[index].BackgroundTransparency = if shownArt then 0 else 1
		rims[index].BackgroundTransparency = if shownArt then 0 else 1
		before = at
	end
	for index, puff in puffs do
		local life = (t * 1.7 + index * 0.31) % 1
		local near = index % 3 == 0
		local wide = u * (0.07 + life * 0.12) * (if near then 0.8 else 1)
		local x = if near then ax - size * 0.2 else mx - u * (0.12 + index % 4 * 0.05)
		box(puff, x - life * u * 0.32, base - life * u * 0.05, wide, wide)
		puff.Rotation = index * 50 + life * 80
		puff.ImageTransparency = if shownArt and (if near then leap == 0 else toss < 0.15) then 0.08 + life * life * 0.92 else 1
	end
end

local function meter(t: number, w: number, h: number)
	local tall = math.max(20, h * 0.05)
	local wide = math.min(w * 0.56, h * 1.05)
	local pad = tall * 0.17
	box(tray, w * 0.5, h * 0.885, wide, tall)
	local each = (wide - pad * 2) / COUNT
	for index, brick in bricks do
		if born[index] < 0 and shown * COUNT >= index - 0.4 then
			born[index] = t
		end
		local age = if born[index] < 0 then 0 else math.clamp((t - born[index]) / 0.32, 0, 1)
		local drop = (1 - age) * (1 - age)
		local squash = 1 + math.sin(age * math.pi) * 0.16
		brick.Visible = age > 0
		brick.Position = UDim2.fromOffset(pad + each * (index - 0.5), tall - pad - drop * tall * 1.6)
		brick.Size = UDim2.fromOffset(math.max(1, each - 2) * (2 - squash), (tall - pad * 2) * squash)
	end
	percent.Text = math.floor(shown * 100 + 0.5) .. "%"
	percent.TextSize = tall * 0.78
	box(percent, w * 0.5 + wide / 2 + tall * 1.35, h * 0.885, tall * 4, tall)
	percentRing.Thickness = tall * 0.09
	tip.Text = TIPS[(turn + math.floor(t / 3.6)) % #TIPS + 1]
	tip.TextSize = math.max(13, h * 0.029)
	box(tip, w * 0.5, h * 0.95, w, tip.TextSize * 1.3)
	tipRing.Thickness = tip.TextSize * 0.12
end

local running = RunService.PreRender:Connect(function(dt)
	local t = os.clock() - started
	local camera = Workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local w, h = view.X, view.Y
	local u = math.min(h, w * 0.62)
	local out = leaving * leaving
	local way = t * SPEED * u
	shown += (math.max(loaded(), math.min(t * 0.04, 0.4)) - shown) * math.min(1, dt * 6)
	scenery(t, w, h, u, way)
	chase(t, w, h, u, way, math.min(out * 2, 1))
	meter(t, w, h)
	local sign = math.min(h * 0.33, w * 0.4 / 2.226)
	box(logo, w * 0.5 - u * 0.3, h * 0.03 + sign / 2 + math.sin(t * 2.2) * sign * 0.02, sign * 2.226, sign)
	logo.Rotation = math.sin(t * 1.6) * 1.2 - 2
	stage.Position = UDim2.fromScale(math.max(0, leaving - 0.4) ^ 2 * 2.9, 0)
end)

while loaded() < 1 and os.clock() - started < 25 do
	task.wait(0.05)
end
task.wait(0.3)
local go = os.clock()
while leaving < 1 do
	leaving = math.min(1, (os.clock() - go) / 0.8)
	task.wait()
end
running:Disconnect()
gui:Destroy()
