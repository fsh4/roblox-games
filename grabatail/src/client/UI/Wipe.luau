--!strict
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Guard = require(script.Parent.Parent.Guard)

local Wipe = { Busy = false, Since = 0 }
local gui = Instance.new("ScreenGui")
gui.Name = "Wipe"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 50
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local COUNT = 9
local INK = Color3.fromHex("000000")
local COLORS = { Color3.fromHex("ff8a3c"), Color3.fromHex("fff0d2") }
local sheet = Instance.new("Frame")
sheet.Name = "Tail"
sheet.AnchorPoint = Vector2.new(0.5, 0.5)
sheet.Position = UDim2.fromScale(0.5, 0.5)
sheet.Size = UDim2.fromScale(1.5, 2.2)
sheet.Rotation = 14
sheet.BackgroundTransparency = 1
sheet.Visible = false
sheet.Parent = gui

local bars: { Frame } = {}
for index = 1, COUNT do
	local bar = Instance.new("Frame")
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = COLORS[index % 2 + 1]
	bar.Size = UDim2.new(1 / COUNT, 2, 1, 0)
	bar.Parent = sheet
	local edge = Instance.new("UIStroke")
	edge.Color = INK
	edge.Thickness = 5
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = bar
	bars[index] = bar
end

local function slide(time: number, from: number, to: number, style: Enum.EasingDirection)
	for index, bar in bars do
		local x = (index - 1) / COUNT
		bar.Position = UDim2.new(x, -1, from, 0)
		TweenService:Create(bar, TweenInfo.new(time, Enum.EasingStyle.Quad, style, 0, false, (index - 1) * 0.018), { Position = UDim2.new(x, -1, to, 0) }):Play()
	end
end

function Wipe.close(middle: () -> ())
	if Wipe.Busy then
		Guard.run("Wipe", middle)
		return
	end
	Wipe.Busy, Wipe.Since = true, os.clock()
	sheet.Visible = true
	slide(0.24, -1.05, 0, Enum.EasingDirection.Out)
	local mine = Wipe.Since
	task.delay(1.6, function()
		if Wipe.Busy and Wipe.Since == mine then
			sheet.Visible, Wipe.Busy = false, false
		end
	end)
	task.delay(0.42, function()
		task.spawn(Guard.run, "Wipe", middle)
		task.wait(0.1)
		slide(0.28, 0, 1.05, Enum.EasingDirection.In)
		task.wait(0.46)
		sheet.Visible = false
		Wipe.Busy = false
	end)
end

function Wipe.mend()
	if Wipe.Busy and os.clock() - Wipe.Since > 4 then
		Guard.note("Tidy", "Wipe")
		sheet.Visible, Wipe.Busy = false, false
	end
end

return Wipe
