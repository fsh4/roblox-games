--!strict
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Bubbles)
local Util = require(Shared.Util)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local GymBar = require(script.Parent.GymBar)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Bubbles = { Popped = nil :: ((Rules.Kind) -> ())? }
local WIDE = 190
local SPOTS = { Vector2.new(0.24, 0.32), Vector2.new(0.77, 0.32), Vector2.new(0.21, 0.55), Vector2.new(0.83, 0.52), Vector2.new(0.32, 0.76), Vector2.new(0.7, 0.75) }

local home = Kit.group("Bubble", Vector2.new(0.5, 0.5), UDim2.new(), WIDE, WIDE)
home.ZIndex = 8
home.Visible = false
local rays = Kit.art(home, "Rays", WIDE * 1.9, UDim2.fromScale(0.5, 0.5), Theme.White, 0.25, 1)
local body = Kit.new("ImageButton", { Name = "Pop", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = home })
local words = Kit.text(body, { Text = "", Size = 88, At = UDim2.fromOffset(0, -6), Z = 5 })
local grip = Kit.icon(body, "Grip", 84, UDim2.fromScale(0.88, 0.84), nil, 6)
local stars: { ImageLabel } = {}
for index = 1, 3 do
	stars[index] = Kit.art(body, "Star", 44, UDim2.new(), Theme.White, 0, 7)
end

local sparks: { ImageLabel } = {}
for index = 1, 12 do
	local spark = Kit.art(Kit.Gui, "Star", 60, UDim2.new(), Theme.White, 0, 9)
	spark.Visible = false
	sparks[index] = spark
end

local chip = Kit.new("Frame", { Name = "Times", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, -44, 0.5, 0), Size = UDim2.fromOffset(132, 132), Visible = false, ZIndex = 8, Parent = GymBar.Root })
local chipArt = Kit.icon(chip, "Bubble1", 132, UDim2.fromScale(0.5, 0.5), nil, 8)
local chipWords = Kit.text(chip, { Text = "", Size = 60, At = UDim2.fromOffset(0, -4), Z = 9 })
local chipTime = Kit.text(chip, { Text = "", Size = 40, At = UDim2.new(0, -20, 1, -26), Box = UDim2.new(1, 40, 0, 40), Z = 9 })

local on = false
local id, kind, born = 0, 1, 0
local got, till = 0, 0

function Bubbles.kind(): Rules.Kind?
	return if got > 0 and os.clock() < till then Rules.Kinds[got] else nil
end

local function hide()
	home.Visible = false
	id = 0
end

local function appear(serial: number, step: number, spot: number)
	local info = Rules.Kinds[step]
	if not on or not info then
		return
	end
	id, kind, born = serial, step, os.clock()
	local at = SPOTS[(spot - 1) % #SPOTS + 1]
	home.Position = UDim2.fromScale(if GymBar.Leans and at.X > 0.5 then 1 - at.X else at.X, at.Y)
	home.Size = UDim2.fromOffset(WIDE, WIDE)
	Icons.set(body, "Bubble" .. step)
	words.Text = info.Times .. "x"
	rays.ImageColor3 = Util.hex(info.Color)
	rays.Visible = step >= 3
	for index, star in stars do
		star.Visible = index <= step - 2
	end
	home.Visible = true
	Kit.pop(home, 0.05, 0.42)
	Audio.play("Bubble", 0.9 + step * 0.09)
	if step >= 4 then
		Audio.play("Near", 1 + (step - 4) * 0.12, 0.8)
	end
end

local function fly(color: Color3, count: number)
	local scale = Kit.size("Hud")
	local start = home.Position
	local goal = UDim2.new(0.5, -230 * scale, 0, 100 * scale)
	for index = 1, math.min(count, #sparks) do
		local spark = sparks[index]
		local turn = index / count * math.pi * 2
		local far = (90 + index % 3 * 34) * scale
		spark.ImageColor3 = if index % 3 == 0 then Theme.White else color
		spark.Position = start
		spark.Size = UDim2.fromOffset(66 * scale, 66 * scale)
		spark.Rotation = index * 40
		spark.Visible = true
		Kit.tween(spark, 0.2, { Position = start + UDim2.fromOffset(math.cos(turn) * far, math.sin(turn) * far), Rotation = index * 40 + 120 })
		task.delay(0.2 + index * 0.018, function()
			Kit.tween(spark, 0.34, { Position = goal, Size = UDim2.fromOffset(26 * scale, 26 * scale) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.34)
			spark.Visible = false
		end)
	end
end

local function press()
	if id == 0 or not on then
		return
	end
	local info = Rules.Kinds[kind]
	Net.send("Pop", id)
	Audio.play("Pop", 0.85 + kind * 0.08)
	fly(Util.hex(info.Color), 5 + kind)
	hide()
end

local function popped(step: number)
	local info = Rules.Kinds[step]
	if not on or not info then
		return
	end
	got, till = step, os.clock() + Rules.Last
	Icons.set(chipArt, "Bubble" .. step)
	chipWords.Text = info.Times .. "x"
	chip.Visible = true
	Kit.pop(chip, 0.2, 0.4)
	Audio.play(if step >= 4 then "Jackpot" elseif step >= 3 then "Lucky" else "Power", 0.94 + step * 0.05, if step >= 3 then 0.8 else 0.7)
	local fn = Bubbles.Popped
	if fn then
		fn(info)
	end
end

local function step()
	if home.Visible then
		local info = Rules.Kinds[kind]
		local age = os.clock() - born
		local left = info.Life - age
		if left <= 0 then
			hide()
			return
		end
		local late = math.clamp(1 - left / 1.4, 0, 1)
		local calm = GuiService.ReducedMotionEnabled
		local size = 1 - 0.16 * age / info.Life + math.sin(age * (4 + late * 14)) * (0.035 + late * 0.03)
		body.Size = UDim2.fromScale(size, size * (1 + math.sin(age * 5.2) * 0.025))
		body.Rotation = if calm then 0 else math.sin(age * (3 + late * 16)) * (6 + late * 4)
		body.Position = UDim2.new(0.5, 0, 0.5, if calm then 0 else math.sin(age * 2.3) * 9)
		body.ImageTransparency = if late > 0.5 and age * 9 % 1 > 0.6 then 0.35 else 0
		grip.Rotation = math.sin(age * 6) * 8
		rays.Rotation = age * 38
		for index, star in stars do
			local turn = age * 2.1 + index * 2.1
			star.Position = UDim2.fromScale(0.5 + math.cos(turn) * 0.56, 0.5 + math.sin(turn) * 0.56)
			star.Rotation = age * 90
		end
	end
	if chip.Visible then
		local left = till - os.clock()
		if left <= 0 then
			chip.Visible = false
			got = 0
		else
			chipTime.Text = math.ceil(left) .. "s"
			chipArt.Rotation = math.sin(os.clock() * (if left < 3 then 16 else 4)) * 7
		end
	end
end

function Bubbles.begin()
	on = true
	got, till = 0, 0
end

function Bubbles.stop()
	on = false
	got, till = 0, 0
	chip.Visible = false
	hide()
end

body.Activated:Connect(press)
Net.on("Bubble", appear)
Net.on("Popped", popped)
RunService.PreRender:Connect(step)

return Bubbles
