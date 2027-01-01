--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Album)
local Animals = require(Shared.Animals)
local Config = require(Shared.Config)
local Grip = require(Shared.Grip)
local Intro = require(Shared.Intro)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Album = require(script.Parent.Album)
local Cards = require(script.Parent.Cards)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Odds = require(script.Parent.Odds)
local Faces = require(script.Parent.Faces)
local Tabs = require(script.Parent.Tabs)
local Shine = require(script.Parent.Shine)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Index = {}
local panel = Modal.new("Index", "Tail Index", "Book", 1240, 800)
local body = panel.Body
local world = "Meadow"
local chosen = "Pig"
local skin = 1

local worn = Kit.new("Frame", { Name = "Worn", Position = UDim2.fromOffset(6, 4), Size = UDim2.new(0, 786, 0, 98), ZIndex = 4, Parent = body })
local list: ScrollingFrame = Kit.scroll(body, { Name = "List", Position = UDim2.fromOffset(0, 178), Size = UDim2.new(0, 798, 1, -262) })
local side = Kit.new("Frame", { Name = "Side", Position = UDim2.new(1, -372, 0, 8), Size = UDim2.new(0, 368, 1, -94), ZIndex = 4, Parent = body })
local foot = Kit.new("Frame", { Name = "Foot", Position = UDim2.new(0, 6, 1, -68), Size = UDim2.new(1, -8, 0, 64), ZIndex = 4, Parent = body })
local zone = Album.strip(body, "Zone", UDim2.fromOffset(6, 108), 470)
local total = Album.strip(foot, "Total", UDim2.fromOffset(0, 0), 390)
Kit.button(foot, { W = 150, H = 62, Paint = "Purple", Text = "Odds", TextSize = 42, At = UDim2.new(1, -4, 0, 0), Anchor = Vector2.new(1, 0), Name = "Odds" }, function()
	Odds.open()
end)
local bonus = Kit.text(foot, { Text = "", Size = 44, Color = Theme.Gold, X = Enum.TextXAlignment.Right, Box = UDim2.new(1, -172, 1, 0) })

local function percent(value: number): string
	return "+" .. Util.brief(value, 4) .. "%"
end

local fill: () -> ()

local function dressed(profile: any)
	Kit.clear(worn)
	if not Intro.on(profile, "Wear") then
		local shut = Kit.card(worn, Theme.Empty, 18, 4, { Name = "Shut", Size = UDim2.new(1, -4, 0, 84), Position = UDim2.fromOffset(2, 6), ZIndex = 4 })
		Kit.icon(shut, "Lock", 70, UDim2.fromOffset(52, 42), nil, 5)
		Kit.text(shut, { Text = "Wear your tails after Rebirth " .. Intro.births("Wear"), Size = 44, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(98, 0), Box = UDim2.new(1, -110, 1, 0), Z = 5 })
		return
	end
	local _, species = Grip.count(profile.Tails)
	local open = Grip.slots(species)
	local power = Grip.worn(profile.Tails, profile.Worn) * 100
	Kit.text(worn, { Text = "Wearing", Size = 34, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(2, 8), Box = UDim2.fromOffset(140, 36) })
	Kit.text(worn, { Text = "+" .. Util.brief(power, 3) .. "%", Size = 38, Color = Theme.Gold, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(2, 46), Box = UDim2.fromOffset(140, 42), Name = "Power" })
	local best = Grip.best(profile.Tails)
	local better = Grip.worn(profile.Tails, best) * 100 > power + 0.001
	for index = 1, Config.Wear do
		local key = profile.Worn[index]
		local spot = Kit.new("TextButton", { Name = "Slot" .. index, Text = "", AutoButtonColor = false, BackgroundColor3 = Theme.Empty, BackgroundTransparency = if index <= open then 0 else 0.55, Position = UDim2.fromOffset(146 + (index - 1) * 55, 10), Size = UDim2.fromOffset(50, 78), ZIndex = 4, Parent = worn })
		Kit.round(spot, 13)
		Kit.stroke(spot, 4, nil, true)
		if key then
			local name, variant = Grip.key(key)
			spot.BackgroundColor3 = if variant == 1 then Util.hex(Cards.rank(name).Low) else Util.hex(Animals.Variants[variant].Color)
			Cards.animal(spot, name, variant, 52, UDim2.fromOffset(25, 27), true, 5)
			Kit.text(spot, { Text = Util.brief(Grip.power(name, variant) * 100, 2) .. "%", Size = 25, Color = Theme.Gold, At = UDim2.new(0, -3, 1, -26), Box = UDim2.new(1, 6, 0, 24), Z = 6 })
			spot.Activated:Connect(function()
				Audio.play("Click")
				Net.send("Wear", key)
			end)
		elseif index > open then
			Kit.icon(spot, if index == open + 1 then "Tails" else "Lock", 40, UDim2.fromScale(0.5, if index == open + 1 then 0.32 else 0.5), nil, 5)
			if index == open + 1 then
				Kit.text(spot, { Text = species .. "/" .. (index - 1) * 3, Size = 27, Color = Theme.Gold, At = UDim2.new(0, -4, 1, -30), Box = UDim2.new(1, 8, 0, 28), Z = 6 })
			end
		end
	end
	Kit.button(worn, { W = 140, H = 74, Paint = if better then "Lime" else "Grey", Text = "Best", TextSize = 42, At = UDim2.new(1, -2, 0, 10), Anchor = Vector2.new(1, 0), Name = "WearBest" }, function()
		if better then
			Net.send("WearBest")
			Audio.play("Quest")
			Toast.say("Best tails on!")
		else
			Toast.say("You already wear your best tails")
		end
	end)
end

local function detail(profile: any)
	Kit.clear(side)
	local info = Animals.ByName[chosen]
	local rank = Cards.rank(chosen)
	local known = (profile.Tails[chosen] or 0) ~= 0
	local own = Grip.owns(profile.Tails, chosen, skin)
	local card = Cards.plate(side, rank, 20, { Size = UDim2.fromScale(1, 1) })
	Shine.spin(Kit.art(card, "Rays", 290, UDim2.new(0.5, 0, 0, 100), Theme.White, 0.5, 2), 0)
	Kit.text(card, { Text = rank.Name, Size = 36, Color = Util.hex(rank.Top), X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(14, 8), Box = UDim2.new(1, -20, 0, 38), Z = 6 })
	Cards.animal(card, chosen, skin, 160, UDim2.new(0.5, 0, 0, 98), own, 4)
	Kit.text(card, { Text = if known then info.Show else "???", Size = math.min(54, 640 / #info.Show), At = UDim2.fromOffset(8, 174), Box = UDim2.new(1, -16, 0, 54), Z = 5 })
	Kit.text(card, { Text = percent(Animals.bonus(chosen, skin) / 4) .. " Grip", Size = 40, Color = Theme.Gold, At = UDim2.fromOffset(8, 222), Box = UDim2.new(1, -16, 0, 42), Z = 5 })
	local rows = {}
	for index = 1, 3 do
		rows[index] = Kit.new("Frame", { Position = UDim2.fromOffset(0, 270 + (index - 1) * 69), Size = UDim2.new(1, 0, 0, 62), ZIndex = 4, Parent = card })
		Kit.row(rows[index], 9, true, Enum.HorizontalAlignment.Center)
	end
	for step, variant in Animals.Ladder do
		local kind = Animals.Variants[variant]
		local has = Grip.owns(profile.Tails, chosen, variant)
		local spot = Kit.new("TextButton", { Name = kind.Id, Text = "", AutoButtonColor = false, BackgroundColor3 = if variant == 1 then Theme.Empty else Util.hex(kind.Color), Size = UDim2.fromOffset(74, 62), LayoutOrder = step, ZIndex = 4, Parent = rows[(step + 3) // 4] })
		Kit.round(spot, 16)
		Kit.stroke(spot, if variant == skin then 7 else 5, if variant == skin then Theme.White else nil, true)
		Cards.animal(spot, chosen, variant, 60, UDim2.fromScale(0.5, 0.48), has, 5)
		spot.Activated:Connect(function()
			skin = variant
			Audio.play("Click")
			detail(Store.Profile)
		end)
	end
	local free = Intro.on(profile, "Wear")
	local on = free and table.find(profile.Worn, chosen .. ":" .. skin) ~= nil
	Kit.text(card, { Text = percent(Grip.power(chosen, skin) * 100) .. " total while worn", Size = 30, At = UDim2.new(0, 8, 1, -134), Box = UDim2.new(1, -16, 0, 32), Z = 5 })
	Kit.button(card, { W = 330, H = 82, Paint = if not own or not free then "Grey" elseif on then "Orange" else "Lime", Text = if not own then "Not found" elseif not free then "Rebirth " .. Intro.births("Wear") elseif on then "Take off" else "Wear tail", TextSize = 52, At = UDim2.new(0.5, 0, 1, -16), Anchor = Vector2.new(0.5, 1), Name = "Wear" }, function()
		if own and not free then
			Audio.play("No")
			Toast.say("Rebirth once to wear tails!")
		elseif own then
			Net.send("Wear", chosen .. ":" .. skin)
			Audio.play(if on then "Swipe" else "Put")
		end
	end)
end

local zones: { Tabs.Row } = {}
local tabs: Tabs.Tabs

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
			local plate = Cards.plate(spot, rank, 18, { Size = UDim2.fromScale(1, 1), Lip = 7 })
			if chosen == info.Name then
				Kit.stroke(spot, 11, Theme.Gold, true)
				Kit.round(spot, 18)
			end
			Cards.animal(plate, info.Name, 1, 170, UDim2.new(0.5, 0, 0, 78), mask ~= 0, 4)
			Kit.text(plate, { Text = if mask ~= 0 then info.Show else "???", Size = if mask ~= 0 then math.min(38, 290 / #info.Show) else 40, At = UDim2.new(0, 2, 1, -78), Box = UDim2.new(1, -4, 0, 40), Z = 5 })
			local dots = Kit.new("Frame", { Position = UDim2.new(0, 0, 1, -36), Size = UDim2.new(1, 0, 0, 20), ZIndex = 5, Parent = plate })
			Kit.row(dots, 3, true, Enum.HorizontalAlignment.Center)
			for step, variant in Animals.Ladder do
				local kind = Animals.Variants[variant]
				local has = Grip.owns(profile.Tails, info.Name, variant)
				Kit.card(dots, if has then Util.hex(kind.Color) else Theme.Ink, 4, 2, { Size = UDim2.fromOffset(13, 13), LayoutOrder = step, ZIndex = 5 })
			end
			spot.Activated:Connect(function()
				chosen, skin = info.Name, 1
				Audio.play("Click")
				fill()
			end)
		end
	end
	zone.Fill(profile, world)
	total.Fill(profile, "All")
	for _, row in zones do
		tabs.Dot(row.Key, Rules.ripe(profile.Tails, profile.Album, row.Key))
	end
	local times = (1 + Grip.bonus(profile.Tails)) * (1 + Grip.worn(profile.Tails, Intro.worn(profile)))
	bonus.Text = (if times >= 10 then "x" .. Util.short(math.floor(times)) else percent((times - 1) * 100)) .. " Grip"
	dressed(profile)
	detail(profile)
end

for _, info in Worlds.List do
	local face = Faces[info.Name]
	if face then
		table.insert(zones, { Key = info.Name, Text = info.Name, Icon = face.Pet .. ":N", Paint = face.Paint })
	end
end
table.insert(zones, { Key = "Any", Text = "Secret", Icon = "Clover", Paint = "Yellow" })
Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(176, 206), CellPadding = UDim2.fromOffset(16, 17), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
Kit.pad(list, 7, 8, 16, 14)

local function first(name: string)
	for _, info in Animals.List do
		if info.World == name then
			chosen, skin = info.Name, 1
			return
		end
	end
end
tabs = Tabs.new(panel.Root, zones, function(key)
	world = key
	first(key)
	list.CanvasPosition = Vector2.zero
	fill()
end)

function Index.open()
	tabs.Set(world)
	fill()
	panel.Open()
	Kit.cascade(list)
end

function Index.start()
	Store.watch(function(profile, keys)
		Album.watch(profile, keys)
		if panel.Shown and (keys.Tails or keys.Worn or keys.Album) then
			fill()
		end
	end)
end

return Index
