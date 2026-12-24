--!strict
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Audio = require(script.Parent.Parent.Sound)
local Input = require(script.Parent.Parent.Input)
local Cards = require(script.Parent.Cards)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Result = {}
Result.Again = nil :: ((number) -> ())?
Result.Home = nil :: (() -> ())?
local world = 1

local WAIT, IDLE = 0.7, 20
local turn = 0
local outside = Kit.new("TextButton", { Name = "Outside", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1.4, 1.4), Position = UDim2.fromScale(-0.2, -0.2), ZIndex = 0, Visible = false, Selectable = false, Parent = Kit.Gui })
local box = Kit.group("Result", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -26), 1420, 236)
box.Visible = false
box.Active = true
local card = Kit.card(box, Theme.Sheet, 24, 6, { Size = UDim2.fromScale(1, 1) })
Kit.round(Kit.studs(card, 40, 0.86, 1), 24)
local left = Kit.new("Frame", { Name = "Left", Position = UDim2.fromOffset(34, 0), Size = UDim2.new(0, 780, 1, 0), ZIndex = 3, Parent = card })
local far = Kit.text(left, { Text = "", Size = 108, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(0, 8), Box = UDim2.fromOffset(430, 104), Name = "Far" })
local best = Kit.text(left, { Text = "", Size = 48, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(2, 108), Box = UDim2.fromOffset(420, 50) })
local track = Kit.bar(left, 410, 46, UDim2.fromOffset(4, 168), Theme.Gold)
local goal = Kit.text(track.Root, { Text = "", Size = 38, Z = 5 })
local gains = Kit.new("Frame", { Name = "Gains", Position = UDim2.fromOffset(450, 20), Size = UDim2.new(1, -450, 0, 136), ZIndex = 3, Parent = left })
Kit.row(gains, 8)
local _, coins = Cards.chip(gains, "Coin", "", Theme.Gold, 64, 1)
local _, grip = Cards.chip(gains, "Grip", "", Theme.Hand, 64, 2)
local tails = Kit.new("Frame", { Name = "Tails", Position = UDim2.fromOffset(446, 158), Size = UDim2.new(1, -446, 0, 70), ZIndex = 4, Parent = left })
Kit.row(tails, 2, true, nil, Enum.VerticalAlignment.Center)

local function leave(fn: (() -> ())?)
	if box.Visible then
		Result.hide()
		if fn then
			fn()
		end
	end
end
local again = Kit.button(card, { W = 368, H = 168, Paint = "Lime", Text = "Go again", TextSize = 72, At = UDim2.new(1, -30, 0.5, 0), Anchor = Vector2.new(1, 0.5), Name = "Again", Radius = 24, Lip = 12, Line = 6, Shine = 3 }, function()
	leave(function()
		if Result.Again then
			Result.Again(world)
		end
	end)
end)
Kit.button(card, { W = 158, H = 168, Paint = "Blue", Text = "Pen", TextSize = 52, TextAt = UDim2.new(0, 0, 1, -60), TextBox = UDim2.new(1, 0, 0, 54), Icon = "Barn", IconSize = 134, IconAt = UDim2.fromScale(0.5, 0.36), At = UDim2.new(1, -418, 0.5, 0), Anchor = Vector2.new(1, 0.5), Name = "Home", Radius = 24, Lip = 12, Line = 6 }, function()
	leave(Result.Home)
end)

outside.Activated:Connect(function()
	leave(Result.Home)
end)

function Result.shown(): boolean
	return box.Visible
end

function Result.hide()
	turn += 1
	box.Visible = false
	outside.Visible = false
	GuiService.SelectedObject = nil
end

function Result.show(data: any, index: number, guest: boolean)
	world = index
	if again.Label then
		again.Label.Text = if guest then "My turn" else "Go again"
	end
	Kit.clear(tails)
	for i, row in data.New do
		if i <= 5 then
			local spot = Kit.new("Frame", { Size = UDim2.fromOffset(64, 70), LayoutOrder = i, ZIndex = 4, Parent = tails })
			Kit.icon(spot, Icons.animal(row[1], row[2]), 84, UDim2.fromScale(0.5, 0.5), nil, 5)
		end
	end
	if #data.New > 0 then
		local more = Kit.text(tails, { Text = if #data.New > 5 then "+" .. #data.New - 5 else "New", Size = 42, Color = Theme.Cash, Box = UDim2.fromOffset(96, 50) })
		more.LayoutOrder = 9
	end
	local record = data.Record and data.Before > 0
	best.Text = if record then "New best!" else "Best " .. Util.comma(data.Best) .. " m"
	best.TextColor3 = if record then Theme.Gold else Theme.White
	Kit.count(far, 0, data.Top, 0.7, function(value)
		return Util.comma(math.floor(value)) .. " m"
	end)
	Kit.count(coins, 0, data.Coins, 0.8, function(value)
		return "+" .. Util.short(math.floor(value))
	end)
	Kit.count(grip, data.Was, data.Grip, 1, function(value)
		return Util.short(math.floor(value))
	end)
	local at = Worlds.at(data.Best)
	local here, after = Worlds.List[at], Worlds.List[at + 1]
	if after then
		goal.Text = after.Show .. " " .. Util.comma(math.max(1, after.From - data.Best)) .. " m"
		track.Paint(Util.hex(after.Color))
		track.Set((data.Best - here.From) / (after.From - here.From))
	else
		local step = 10000
		local mark = (data.Best // step + 1) * step
		goal.Text = "Next mark " .. Util.comma(mark - data.Best) .. " m"
		track.Paint(Util.hex(here.Color))
		track.Set((data.Best % step) / step)
	end
	Audio.play(if record then "Record" else "Count")
	box.Visible = true
	Kit.pop(box, 0.8)
	turn += 1
	local mine = turn
	task.delay(WAIT, function()
		if turn == mine then
			outside.Visible = true
		end
	end)
	task.delay(IDLE, function()
		if turn == mine then
			leave(Result.Home)
		end
	end)
	if Input.Kind == "Pad" then
		GuiService.SelectedObject = again.Root
	end
end

return Result
