--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Race = require(Shared.Race)
local Util = require(Shared.Util)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local RaceBar = { Leave = nil :: (() -> ())? }
local WIDE = 860
local PLACES = { "1st", "2nd", "3rd", "4th", "5th", "6th" }
local HUES = { "ffd23c", "e2ecff", "ffab6b", "ffffff" }
local top = Kit.group("RaceTop", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 14), WIDE, 90)
local lane = Kit.card(top, Theme.Empty, 16, 6, { Name = "Lane", Size = UDim2.fromOffset(WIDE, 32), Position = UDim2.fromOffset(0, 38), ZIndex = 3 })
Kit.round(Kit.studs(lane, 32, 0.8, 3), 16)
Kit.icon(top, "Flag", 74, UDim2.fromOffset(WIDE + 6, 40), nil, 7)
local spot = Kit.group("RacePlace", Vector2.new(0, 0), UDim2.new(0, 26, 0.17, 0), 300, 130)
local place = Kit.text(spot, { Text = "", Size = 112, X = Enum.TextXAlignment.Left, Color = Theme.Gold })
local quit = Kit.group("RaceQuit", Vector2.new(1, 0), UDim2.new(1, -26, 0.17, 0), 190, 80)
Kit.button(quit, { W = 186, H = 78, Paint = "Red", Text = "Leave", TextSize = 48, Name = "Leave", Radius = 18, Quiet = true }, function()
	if RaceBar.Leave then
		RaceBar.Leave()
	end
end)
local mid = Kit.group("RaceMid", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.38), 900, 240)
local big = Kit.text(mid, { Text = "", Size = 170, Box = UDim2.new(1, 0, 0, 180), Z = 8 })
local small = Kit.text(mid, { Text = "", Size = 50, At = UDim2.fromOffset(0, 172), Box = UDim2.new(1, 0, 0, 60), Z = 8 })
local touch = Kit.group("RaceTouch", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -30), 10, 10)
local arrows = {}
for index, side in { -1, 1 } do
	local item = Kit.group("Arrow" .. index, Vector2.new(if side < 0 then 0 else 1, 1), UDim2.new(if side < 0 then 0 else 1, -side * 60, 1, -50), 150, 150)
	Kit.card(item, Theme.White, 75, 6, { Name = "Disc", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.45, ZIndex = 3 })
	Kit.text(item, { Text = if side < 0 then "<" else ">", Size = 120, At = UDim2.fromOffset(0, -8), Z = 5 })
	arrows[index] = item
end
touch.Visible = false
local sheet = Kit.group("RaceEnd", Vector2.new(0.5, 0.5), UDim2.fromScale(0.68, 0.52), 760, 560)
local paper = Kit.card(sheet, Theme.Sheet, 24, 6, { Name = "Sheet", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
Kit.round(Kit.studs(paper, 40, 0.86, 3), 24)
local head = Kit.text(sheet, { Text = "", Size = 84, At = UDim2.fromOffset(0, -46), Box = UDim2.new(1, 0, 0, 92), Z = 7 })
local list = Kit.new("Frame", { Name = "List", BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 58), Size = UDim2.new(1, -48, 0, 320), ZIndex = 4, Parent = sheet })
Kit.row(list, 8)
local gift = Kit.text(sheet, { Text = "", Size = 44, Color = Theme.Clover, At = UDim2.new(0, 0, 1, -172), Box = UDim2.new(1, 0, 0, 50), Z = 6 })
local bar = Kit.bar(sheet, 640, 54, UDim2.new(0, 60, 1, -112), Theme.Gold)
local points = Kit.text(bar.Root, { Text = "", Size = 36, Z = 6 })
Kit.icon(sheet, "EggGolden", 96, UDim2.new(0, 704, 1, -88), nil, 8)
local groups: { any } = { top, spot, quit, mid, arrows[1], arrows[2], sheet }
local heads: { [number]: ImageLabel } = {}
for _, item in groups do
	item.Visible = false
end

function RaceBar.show(rows: { Race.Row }?)
	local on = rows ~= nil
	for _, item in groups do
		item.Visible = on and item ~= sheet
	end
	if not UserInputService.TouchEnabled then
		arrows[1].Visible, arrows[2].Visible = false, false
	end
	for _, item in heads do
		item:Destroy()
	end
	table.clear(heads)
	big.Text, small.Text, place.Text = "", "", ""
	for _, row in rows or {} do
		local mine = row.Id == Players.LocalPlayer.UserId
		heads[row.Seat] = Kit.icon(top, Icons.animal(row.Name, row.Variant), if mine then 96 else 66, UDim2.fromOffset(0, 50), nil, if mine then 9 else 5)
	end
end

function RaceBar.far(seat: number, share: number)
	local item = heads[seat]
	if item then
		item.Position = UDim2.fromOffset(math.clamp(share, 0, 1) * WIDE, 50)
	end
end

function RaceBar.place(index: number)
	local text = PLACES[index] or ""
	if place.Text ~= text then
		place.Text = text
		place.TextColor3 = Util.hex(HUES[math.min(index, #HUES)])
		Kit.pop(place, 1.3, 0.25)
	end
end

function RaceBar.say(text: string, line: string, color: string?)
	if big.Text ~= text then
		big.Text = text
		big.TextColor3 = Util.hex(color or "ffffff")
		if text ~= "" then
			Kit.pop(big, 0.4, 0.26)
		end
	end
	small.Text = line
end

function RaceBar.finish(rows: { Race.Row }, order: { number }, paid: boolean, total: number, egg: boolean)
	for _, item in groups do
		item.Visible = item == sheet
	end
	Kit.clear(list)
	local mine = 1
	for index, seat in order do
		local row = rows[seat]
		local own = row.Id == Players.LocalPlayer.UserId
		mine = if own then index else mine
		local card = Kit.card(list, if own then Theme.Gold else Theme.Empty, 14, 4, { Name = "Row" .. index, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = index, ZIndex = 4 })
		local player = if row.Id > 0 then Players:GetPlayerByUserId(row.Id) else nil
		Kit.text(card, { Text = PLACES[index], Size = 36, X = Enum.TextXAlignment.Left, Color = Util.hex(HUES[math.min(index, #HUES)]), At = UDim2.fromOffset(16, 0), Box = UDim2.fromOffset(90, 44), Z = 6 })
		Kit.icon(card, Icons.animal(row.Name, row.Variant), 62, UDim2.fromOffset(140, 21), nil, 6)
		Kit.text(card, { Text = if own then "You" elseif player then player.DisplayName else "Wild " .. row.Name, Size = 34, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(186, 0), Box = UDim2.new(1, -200, 0, 44), Z = 6 })
	end
	local prize = Race.prize(mine)
	head.Text = if mine == 1 then "You won!" else PLACES[mine] .. " place!"
	gift.Text = if paid then string.format("2x %s %d min%s", prize.Boost, prize.Minutes, if prize.Egg then " + an egg!" else "") else "Change lanes a few times to earn a prize"
	local into = total % Race.Track
	bar.Set(math.max(if egg then 1 else into / Race.Track, 0.03))
	points.Text = if egg then "Race egg!" elseif paid then string.format("+%d  (%d of %d points)", prize.Points, into, Race.Track) else string.format("%d of %d points", into, Race.Track)
	Kit.pop(sheet, 0.6, 0.3)
end

return RaceBar
