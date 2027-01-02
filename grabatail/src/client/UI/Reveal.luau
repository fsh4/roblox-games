--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Config = require(Shared.Config)
local Rarity = require(Shared.Rarity)
local Util = require(Shared.Util)
local Assets = require(script.Parent.Parent.Assets)
local Cards = require(script.Parent.Cards)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Reveal = {}
Reveal.Skip = nil :: (() -> ())?

local TENTH = Config.Cart.Tenth
local ASIDE = { "Goal", "Events", "News" }
local cover = Kit.new("TextButton", { Name = "SkipArea", Text = "", AutoButtonColor = false, Selectable = false, Size = UDim2.fromScale(1.2, 1.2), Position = UDim2.fromScale(-0.1, -0.1), ZIndex = 1, Visible = false, Parent = Kit.Gui })
cover.Activated:Connect(function()
	local fn = Reveal.Skip
	if fn then
		fn()
	end
end)
local white = Kit.new("Frame", { Name = "Flash", BackgroundColor3 = Theme.White, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromScale(-0.1, -0.1), Size = UDim2.fromScale(1.2, 1.2), ZIndex = 0, Parent = Kit.Wide })

local skipBox = Kit.group("SkipHint", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -34), 700, 56, "Show")
local skipText = Kit.text(skipBox, { Text = "", Size = 48 })
skipBox.Visible = false
local streaks = Kit.new("ImageLabel", { Name = "Streaks", BackgroundTransparency = 1, Image = Assets.Images.Lines, ImageTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.5, 1.5), SizeConstraint = Enum.SizeConstraint.RelativeXX, ZIndex = 0, Visible = false, Parent = Kit.Wide })
local filmBox = Kit.group("FilmSkip", Vector2.new(1, 0), UDim2.new(1, -28, 0, if Kit.Phone then 20 else 28), 190, 74)
local leave: (() -> ())? = nil
local filmKey = Kit.button(filmBox, { W = 190, H = 74, Paint = "Dark", Text = "SKIP", TextSize = 38, Name = "Skip" }, function()
	local fn = leave
	if fn then
		fn()
	end
end)
local filmFill = Kit.new("Frame", { Name = "Hold", BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0, 0, 0, 8), ZIndex = 6, Parent = filmKey.Face })
filmBox.Visible = false
local praiseBox = Kit.group("Praise", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -70), 1400, 130, "Show")
local praise = Kit.text(praiseBox, { Text = "", Size = 104, Line = 10 })
praise.Rotation = -3
praiseBox.Visible = false
local stepBox = Kit.group("Which", Vector2.new(0, 0), UDim2.new(0, 34, 0, if Kit.Phone then 58 else 66), 360, 76, "Show")
Kit.row(stepBox, 10, true, nil, Enum.VerticalAlignment.Center)
local stepIcon = Kit.icon(stepBox, "Crate", 84, UDim2.new(), nil, 4)
stepIcon.LayoutOrder = 1
local stepText = Kit.text(stepBox, { Text = "", Size = 52, X = Enum.TextXAlignment.Left, Box = UDim2.fromOffset(250, 60) })
stepText.LayoutOrder = 2
stepBox.Visible = false
local nailBox = Kit.group("Nails", Vector2.new(0, 0), UDim2.new(0, 34, 0, if Kit.Phone then 96 else 156), 460, 76, "Show")
local nailIcon = Kit.icon(nailBox, "GoldCrate", 84, UDim2.fromOffset(42, 38), nil, 4)
local nails: { Frame } = {}
for index = 1, TENTH do
	nails[index] = Kit.card(nailBox, Theme.Slot, 8, 4, { Size = UDim2.fromOffset(24, 34), Position = UDim2.fromOffset(64 + index * 32, 38), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 4 })
end
nailBox.Visible = false

local box = Kit.group("Catch", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.025, 0), 1300, 320, "Show")
local odds = Kit.text(box, { Text = "", Size = 136, Line = 11, Box = UDim2.new(1, 0, 0, 126), Name = "Odds" })
local name = Kit.text(box, { Text = "", Size = 90, Line = 8.5, At = UDim2.fromOffset(0, 128), Box = UDim2.new(1, 0, 0, 86), Name = "Title" })
local row = Kit.new("Frame", { Position = UDim2.fromOffset(0, 232), Size = UDim2.new(1, 0, 0, 80), ZIndex = 4, Parent = box })
Kit.row(row, 30, true, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
local badge = Kit.card(row, Theme.White, 20, 6, { Name = "Rank", Size = UDim2.fromOffset(240, 74), LayoutOrder = 1, ZIndex = 4 })
local paint = Kit.fade(badge, Theme.White, Theme.White)
local rank = Kit.text(badge, { Text = "", Size = 56, Z = 5 })
local _, rate = Cards.chip(row, "Coin", "", Theme.Cash, 70, 2)
local wentChip, went = Cards.chip(row, "Barn", "", Theme.Soft, 54, 3)
local wentIcon = wentChip:FindFirstChild("Icon") :: ImageLabel
box.Visible = false
local value, ticket = 1, 0

local function gild(number: number)
	odds.TextColor3 = if number >= 1000 then Theme.Gold else Theme.White
end

local function undye()
	local old = name:FindFirstChildOfClass("UIGradient")
	if old then
		old:Destroy()
	end
end

function Reveal.open()
	Kit.unpark()
	Kit.park(ASIDE)
	cover.Visible = true
end

function Reveal.film(fn: (() -> ())?)
	leave = fn
	filmBox.Visible = fn ~= nil
	Kit.unpark()
	filmFill.Size = UDim2.new(0, 0, 0, 8)
	if fn then
		Kit.park(ASIDE)
		cover.Visible = false
		skipBox.Visible = false
		Kit.pop(filmBox, 0.6, 0.3)
	end
end

function Reveal.fill(k: number)
	filmFill.Size = UDim2.new(math.clamp(k, 0, 1), 0, 0, 8)
end

function Reveal.shown(): boolean
	return filmBox.Visible or cover.Visible or box.Visible
end

function Reveal.wait(text: string?)
	skipText.Text = text or ""
	skipBox.Visible = text ~= nil
end

function Reveal.crate(index: number, count: number, gold: boolean)
	Icons.set(stepIcon, if gold then "GoldCrate" else "Crate")
	stepText.Text = if gold then "Gold crate" else index .. " / " .. count
	stepText.TextColor3 = if gold then Theme.Gold else Theme.White
	stepBox.Visible = gold or count > 1
	if stepBox.Visible then
		Kit.pop(stepBox, 0.6, 0.3)
	end
end

function Reveal.nails(count: number)
	nailBox.Visible = true
	for index, nail in nails do
		nail.BackgroundColor3 = if index <= count then Theme.Gold else Theme.Slot
	end
	if nails[count] then
		Kit.pop(nails[count], 1.8, 0.35)
	end
	if count == TENTH then
		Kit.pop(nailIcon, 1.7, 0.45)
	end
end

function Reveal.count(from: number?, to: number, time: number)
	ticket += 1
	local mine, start = ticket, from or value
	value = to
	box.Visible, odds.Visible, row.Visible = true, true, false
	Kit.pop(odds, 0.7, 0.3)
	task.spawn(function()
		local t = 0
		while t < time and ticket == mine do
			t += task.wait()
			local now = start * (to / start) ^ math.min(t / time, 1)
			odds.Text = Cards.odds(math.floor(now + 0.5))
			gild(now)
		end
		if ticket == mine then
			odds.Text = Cards.odds(to)
			gild(to)
		end
	end)
end

function Reveal.tag(text: string, color: Color3)
	undye()
	name.Text = text
	name.TextSize = 80
	name.TextColor3 = color
	Kit.pop(name, 0.45, 0.28)
end

function Reveal.flash(strong: number)
	white.BackgroundColor3 = Theme.White
	white.BackgroundTransparency = 1 - math.min(strong, 0.6)
	Kit.tween(white, 0.45, { BackgroundTransparency = 1 })
end

function Reveal.lines(k: number)
	streaks.Visible = k > 0.02
	if streaks.Visible then
		local beat = math.floor(os.clock() * 18)
		streaks.ImageTransparency = 1 - math.clamp(k, 0, 1) * 0.8
		streaks.Rotation = beat * 47 % 360
	end
end

function Reveal.wash(color: Color3, strong: number)
	white.BackgroundColor3 = color
	white.BackgroundTransparency = 1 - strong
end

function Reveal.title(top: string, topColor: Color3, text: string, color: Color3)
	ticket += 1
	undye()
	box.Visible, odds.Visible, row.Visible = true, true, false
	odds.Text, odds.TextColor3 = top, topColor
	name.Text, name.TextColor3 = text, color
	name.TextSize = if #text > 24 then 68 else 90
	Kit.pop(box, 0.35, 0.4)
end

function Reveal.praise(text: string, color: Color3)
	praise.Text = text
	praise.TextColor3 = color:Lerp(Theme.White, 0.25)
	praiseBox.Visible = true
	Kit.pop(praiseBox, 0.3, 0.4)
end

function Reveal.show(pet: Catch.Pet, how: string)
	ticket += 1
	value = pet.Odds
	local info = Cards.rank(pet.Name)
	odds.Text = Cards.odds(pet.Odds)
	gild(pet.Odds)
	undye()
	name.TextColor3 = Theme.White
	local title = Catch.title(pet)
	name.Text = title
	name.TextSize = if #title > 24 then 74 else 98
	Cards.dye(name, pet)
	badge.Visible = pet.Variant == 1 or info ~= Rarity.List[1]
	badge.Size = UDim2.fromOffset(70 + #info.Name * 31, 74)
	rank.Text = info.Name
	paint.Color = ColorSequence.new(Util.hex(info.Top), Util.hex(info.Low))
	rate.Text = Cards.rate(Catch.income(pet))
	wentChip.Visible = how ~= "Pen"
	Icons.set(wentIcon, if how == "Swap" then "Swap" else "Barn")
	went.Text = if how == "Swap" then "Swapped into your pen" else "Waits in your barn"
	box.Visible, odds.Visible, row.Visible = true, true, true
	Kit.pop(box, 0.3, 0.34)
end

function Reveal.hush(on: boolean)
	box.Visible = not on
end

function Reveal.clear()
	ticket += 1
	value = 1
	box.Visible, praiseBox.Visible = false, false
end

function Reveal.done()
	Reveal.film(nil)
	cover.Visible = false
	skipBox.Visible, stepBox.Visible, praiseBox.Visible = false, false, false
end

function Reveal.hide()
	Reveal.done()
	Reveal.clear()
	nailBox.Visible = false
	white.BackgroundTransparency = 1
	Reveal.lines(0)
end

return Reveal
