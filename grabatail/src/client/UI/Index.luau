--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Grip = require(Shared.Grip)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Cards = require(script.Parent.Cards)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Tabs = require(script.Parent.Tabs)
local Theme = require(script.Parent.Theme)

local Index = {}
local panel = Modal.new("Index", "TAIL INDEX", "Book", "Blue", 1240, 820)
local body = panel.Body
local world = "Meadow"
local chosen = "Pig"
local skin = 1

local list: ScrollingFrame = Kit.scroll(body, { Name = "List", Position = UDim2.fromOffset(0, 88), Size = UDim2.new(0, 776, 1, -164) })
local side = Kit.new("Frame", { Name = "Side", Position = UDim2.new(1, -374, 0, 94), Size = UDim2.new(0, 370, 1, -174), ZIndex = 4, Parent = body })
local foot = Kit.new("Frame", { Name = "Foot", Position = UDim2.new(0, 4, 1, -62), Size = UDim2.new(1, -8, 0, 58), ZIndex = 4, Parent = body })
local bar = Kit.bar(foot, 768, 52, UDim2.fromOffset(4, 3), Theme.Sky)
local barText = Kit.text(bar.Root, { Text = "", Size = 34, Z = 5 })
local bonus = Kit.text(foot, { Text = "", Size = 46, Color = Theme.Gold, X = Enum.TextXAlignment.Right, Box = UDim2.new(1, -6, 1, 0) })

local function percent(value: number): string
	return "+" .. string.format("%.4g", value) .. "%"
end

local fill: () -> ()

local function detail(profile: any)
	Kit.clear(side)
	local info = Animals.ByName[chosen]
	local rank = Cards.rank(chosen)
	local known = (profile.Tails[chosen] or 0) ~= 0
	local own = Grip.owns(profile.Tails, chosen, skin)
	local card = Cards.plate(side, rank, 32, { Size = UDim2.fromScale(1, 1), Line = 7 })
	Kit.art(card, "Rays", 400, UDim2.new(0.5, 0, 0, 106), Theme.White, 0.72, 1)
	Cards.animal(card, chosen, skin, 206, UDim2.new(0.5, 0, 0, 100), own, 4)
	Kit.text(card, { Text = if known then info.Show else "???", Size = 48, At = UDim2.fromOffset(8, 188), Box = UDim2.new(1, -16, 0, 50), Z = 5 })
	Kit.text(card, { Text = percent(Animals.bonus(chosen, skin) / 4) .. " GRIP", Size = 34, Color = Theme.Gold, At = UDim2.fromOffset(8, 236), Box = UDim2.new(1, -16, 0, 36), Z = 5 })
	local row = Kit.new("Frame", { Position = UDim2.fromOffset(0, 284), Size = UDim2.new(1, 0, 0, 78), ZIndex = 4, Parent = card })
	Kit.row(row, 8, true, Enum.HorizontalAlignment.Center)
	for variant, kind in Animals.Variants do
		local has = Grip.owns(profile.Tails, chosen, variant)
		local spot = Kit.new("TextButton", { Name = kind.Id, Text = "", AutoButtonColor = false, BackgroundColor3 = if variant == 1 then Theme.Card else Util.hex(kind.Color):Lerp(Theme.Ink, 0.25), Size = UDim2.fromOffset(78, 78), LayoutOrder = variant, ZIndex = 4, Parent = row })
		Kit.round(spot, 18)
		Kit.stroke(spot, 5, if variant == skin then Theme.White else nil, true)
		Cards.animal(spot, chosen, variant, 76, UDim2.fromScale(0.5, 0.48), has, 5)
		spot.Activated:Connect(function()
			skin = variant
			Audio.play("Click")
			detail(Store.Profile)
		end)
	end
	local worn = table.find(profile.Worn, chosen .. ":" .. skin) ~= nil
	Kit.button(card, { W = 300, H = 84, Paint = if not own then "Grey" elseif worn then "Orange" else "Lime", Text = if not own then "NOT FOUND" elseif worn then "TAKE OFF" else "WEAR TAIL", TextSize = 38, At = UDim2.new(0.5, 0, 1, -16), Anchor = Vector2.new(0.5, 1), Name = "Wear" }, function()
		if own then
			Net.send("Wear", chosen .. ":" .. skin)
		end
	end)
end

fill = function()
	local profile = Store.Profile
	Kit.clear(list)
	local order = 0
	for index, info in Animals.List do
		if info.World == world then
			order += 1
			local rank = Cards.rank(info.Name)
			local mask = profile.Tails[info.Name] or 0
			local spot = Kit.new("TextButton", { Name = info.Name, Text = "", AutoButtonColor = false, LayoutOrder = info.Rarity * 100 + index, ZIndex = 4, Parent = list })
			local plate = Cards.plate(spot, rank, 26, { Size = UDim2.fromScale(1, 1) })
			if chosen == info.Name then
				Kit.stroke(spot, 5, Theme.White, true)
				Kit.round(spot, 26)
			end
			Cards.animal(plate, info.Name, 1, 176, UDim2.new(0.5, 0, 0, 80), mask ~= 0, 4)
			Kit.text(plate, { Text = if mask ~= 0 then info.Show else "???", Size = math.min(32, 270 / #info.Show), At = UDim2.new(0, 2, 1, -66), Box = UDim2.new(1, -4, 0, 34), Z = 5 })
			local dots = Kit.new("Frame", { Position = UDim2.new(0, 0, 1, -30), Size = UDim2.new(1, 0, 0, 20), ZIndex = 5, Parent = plate })
			Kit.row(dots, 8, true, Enum.HorizontalAlignment.Center)
			for variant, kind in Animals.Variants do
				local has = Grip.owns(profile.Tails, info.Name, variant)
				Kit.card(dots, if has then Util.hex(kind.Color) else Theme.Slot, 9, 3, { Size = UDim2.fromOffset(18, 18), LayoutOrder = variant, ZIndex = 5 })
			end
			spot.Activated:Connect(function()
				chosen, skin = info.Name, 1
				Audio.play("Click")
				fill()
			end)
		end
	end
	local count = Grip.count(profile.Tails)
	bar.Set(count / (#Animals.List * 4))
	barText.Text = count .. " / " .. #Animals.List * 4 .. " tails"
	bonus.Text = percent(Grip.bonus(profile.Tails) * 100) .. " GRIP"
	detail(profile)
end

local rows = {}
local faces: { [string]: string } = { Meadow = "Pig", Savanna = "Lion", Jungle = "Tiger", Snow = "Penguin", Dino = "TRex", Moon = "StarWhale" }
for _, info in Worlds.List do
	if faces[info.Name] then
		table.insert(rows, { info.Name, string.upper(info.Name), faces[info.Name] .. ":N" })
	end
end
table.insert(rows, { "Any", "SECRET", "Clover" })
Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(172, 210), CellPadding = UDim2.fromOffset(16, 18), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
Kit.pad(list, 8, 10, 16, 16)

local function first(name: string)
	for _, info in Animals.List do
		if info.World == name then
			chosen, skin = info.Name, 1
			return
		end
	end
end
local tabs = Tabs.new(body, rows, 318, 76, function(key)
	world = key
	first(key)
	list.CanvasPosition = Vector2.zero
	fill()
end, "Blue", 126)

function Index.open()
	tabs.Set(world)
	fill()
	panel.Open()
	Kit.cascade(list)
end

function Index.start()
	Store.watch(function(_, keys)
		if panel.Shown and (keys.Tails or keys.Worn) then
			fill()
		end
	end)
end

return Index
