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

local box = Kit.group("Result", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -26), 1420, 236)
box.Visible = false
box.Active = true
local card = Kit.card(box, Theme.White, 44, 8, { Size = UDim2.fromScale(1, 1) })
Kit.fade(card, Theme.Panel, Theme.Deep)
Kit.round(Kit.studs(card, 58, 0.93, 1), 44)
local left = Kit.new("Frame", { Name = "Left", Position = UDim2.fromOffset(36, 0), Size = UDim2.new(0, 780, 1, 0), ZIndex = 3, Parent = card })
local far = Kit.text(left, { Text = "", Size = 92, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(0, 12), Box = UDim2.fromOffset(420, 92), Drop = 6, Name = "Far" })
local farUnder = left:FindFirstChild("Under") :: TextLabel
local best = Kit.text(left, { Text = "", Size = 40, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(2, 104), Box = UDim2.fromOffset(420, 42) })
local track = Kit.bar(left, 400, 40, UDim2.fromOffset(4, 166), Theme.Gold)
local goal = Kit.text(track.Root, { Text = "", Size = 29, Z = 5 })
local gains = Kit.new("Frame", { Name = "Gains", Position = UDim2.fromOffset(440, 22), Size = UDim2.new(1, -440, 0, 130), ZIndex = 3, Parent = left })
Kit.row(gains, 8)
local _, coins = Cards.chip(gains, "Coin", "", Theme.Gold, 60, 1)
local _, grip = Cards.chip(gains, "Grip", "", Theme.White, 60, 2)
local tails = Kit.new("Frame", { Name = "Tails", Position = UDim2.fromOffset(440, 154), Size = UDim2.new(1, -440, 0, 70), ZIndex = 4, Parent = left })
Kit.row(tails, 2, true, nil, Enum.VerticalAlignment.Center)

local function leave(fn: (() -> ())?)
	if box.Visible then
		Result.hide()
		if fn then
			fn()
		end
	end
end
local again = Kit.button(card, { W = 368, H = 168, Paint = "Lime", Text = "GO AGAIN", TextSize = 62, At = UDim2.new(1, -30, 0.5, 0), Anchor = Vector2.new(1, 0.5), Name = "Again", Radius = 40, Lip = 15, Line = 7, Shine = 3 }, function()
	leave(function()
		if Result.Again then
			Result.Again(world)
		end
	end)
end)
Kit.button(card, { W = 158, H = 168, Paint = "Blue", Text = "PEN", TextSize = 44, TextAt = UDim2.new(0, 0, 1, -56), TextBox = UDim2.new(1, 0, 0, 50), Icon = "Fence", IconSize = 118, IconAt = UDim2.fromScale(0.5, 0.36), At = UDim2.new(1, -418, 0.5, 0), Anchor = Vector2.new(1, 0.5), Name = "Home", Radius = 36, Lip = 15, Line = 7 }, function()
	leave(Result.Home)
end)

function Result.hide()
	box.Visible = false
	GuiService.SelectedObject = nil
end

function Result.show(data: any, index: number, guest: boolean)
	world = index
	if again.Label then
		again.Label.Text = if guest then "MY TURN" else "GO AGAIN"
	end
	Kit.clear(tails)
	for i, row in data.New do
		if i <= 5 then
			local spot = Kit.new("Frame", { Size = UDim2.fromOffset(64, 70), LayoutOrder = i, ZIndex = 4, Parent = tails })
			Kit.icon(spot, Icons.animal(row[1], row[2]), 84, UDim2.fromScale(0.5, 0.5), nil, 5)
		end
	end
	if #data.New > 0 then
		local more = Kit.text(tails, { Text = if #data.New > 5 then "+" .. #data.New - 5 else "NEW", Size = 34, Color = Theme.Cash, Box = UDim2.fromOffset(80, 50) })
		more.LayoutOrder = 9
	end
	local record = data.Record and data.Before > 0
	best.Text = if record then "NEW BEST!" else "Best " .. Util.comma(data.Best) .. " m"
	best.TextColor3 = if record then Theme.Gold else Theme.Soft
	Kit.count(far, 0, data.Top, 0.7, function(value)
		local text = Util.comma(math.floor(value)) .. " m"
		farUnder.Text = text
		return text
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
		goal.Text = "THE MOON IS YOURS"
		track.Set(1)
	end
	Audio.play(if record then "Record" else "Count")
	box.Visible = true
	Kit.pop(box, 0.8)
	if Input.Kind == "Pad" then
		GuiService.SelectedObject = again.Root
	end
end

return Result
