--!strict
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Wipe = {}
local gui = Instance.new("ScreenGui")
gui.Name = "Wipe"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 50
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local bars: { Frame } = {}
local COLORS = { Color3.fromHex("ff5fa2"), Color3.fromHex("fff4dc") }
for index = 1, 8 do
	local bar = Instance.new("Frame")
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = COLORS[index % 2 + 1]
	bar.Size = UDim2.new(1 / 8, 2, 1, 80)
	bar.Position = UDim2.new((index - 1) / 8, -1, -1.3, -80)
	bar.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = bar
	bar.Parent = gui
	bars[index] = bar
end

local busy = false

function Wipe.close(middle: () -> ())
	if busy then
		middle()
		return
	end
	busy = true
	for index, bar in bars do
		bar.Visible = true
		bar.Position = UDim2.new((index - 1) / 8, -1, -1.3, -80)
		TweenService:Create(bar, TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, (index % 2) * 0.05), { Position = UDim2.new((index - 1) / 8, -1, 0, -40) }):Play()
	end
	task.delay(0.36, function()
		middle()
		task.wait(0.12)
		for index, bar in bars do
			TweenService:Create(bar, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, (index % 2) * 0.05), { Position = UDim2.new((index - 1) / 8, -1, 1.3, 40) }):Play()
		end
		task.wait(0.4)
		for _, bar in bars do
			bar.Visible = false
		end
		busy = false
	end)
end

return Wipe
