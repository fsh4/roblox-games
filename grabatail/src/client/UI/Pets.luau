--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Fuse = require(Shared.Fuse)
local Layout = require(Shared.Pens)
local Util = require(Shared.Util)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Cards = require(script.Parent.Cards)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Shine = require(script.Parent.Shine)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Pets = {}
local panel = Modal.new("Pets", "My Pets", "PawHeart", 1240, 800)
local body = panel.Body
local chosen = 0
local selling = false
local sure = 0
Modal.purse(panel)

local head = Kit.new("Frame", { Name = "Head", Size = UDim2.new(1, 0, 0, 84), ZIndex = 5, Parent = body })
local count = Kit.text(head, { Text = "", Size = 60, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(8, 0), Box = UDim2.fromOffset(330, 80) })
local rate = Kit.text(head, { Text = "", Size = 50, Color = Theme.Cash, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(330, 0), Box = UDim2.fromOffset(250, 80) })
local spotButton = Kit.button(head, { W = 350, H = 84, Paint = "Lime", Text = "", TextSize = 40, Icon = "Up", IconSize = 84, IconAt = UDim2.fromOffset(42, 38), TextAt = UDim2.fromOffset(76, -1), TextBox = UDim2.new(1, -84, 1, 0), At = UDim2.new(1, -2, 0, 0), Anchor = Vector2.new(1, 0), Name = "Spot", Quiet = true }, function()
	Pets.build()
end)
local bestButton = Kit.button(head, { W = 250, H = 84, Paint = "Blue", Text = "Equip Best", TextSize = 46, At = UDim2.new(1, -370, 0, 0), Anchor = Vector2.new(1, 0), Name = "Best" }, function()
	Pets.best()
end)
local sweepButton = Kit.button(head, { W = 480, H = 84, Paint = "Lime", Text = "", TextSize = 42, Icon = "Barn", IconSize = 88, IconAt = UDim2.fromOffset(46, 36), TextAt = UDim2.fromOffset(84, -1), TextBox = UDim2.new(1, -92, 1, 0), At = UDim2.new(1, -2, 0, 0), Anchor = Vector2.new(1, 0), Name = "SellBarn", Quiet = true }, function()
	Net.send("SellBarn", 99)
	Audio.play("Sell")
	Audio.play("Coins")
end)

local list: ScrollingFrame = Kit.scroll(body, { Name = "List", Position = UDim2.fromOffset(0, 98), Size = UDim2.new(0, 798, 1, -98) })
Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(176, 194), CellPadding = UDim2.fromOffset(16, 17), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
Kit.pad(list, 7, 8, 16, 14)
local side = Kit.new("Frame", { Name = "Side", Position = UDim2.new(1, -372, 0, 106), Size = UDim2.new(0, 368, 1, -110), ZIndex = 4, Parent = body })

local function plain(pet: any): boolean
	return pet.Barn == true and pet.Variant == 1 and pet.Size == 1 and Cards.rank(pet.Name).Pay <= 3
end

function Pets.build()
	local profile = Store.Profile
	local price = Layout.price(profile.Slots)
	if not price then
		return
	end
	if Store.coins() < price then
		Audio.play("No")
		Toast.say("You need " .. Util.short(price - Store.coins()) .. " more coins", true)
		return
	end
	Net.send("Slot")
end

function Pets.best()
	local profile = Store.Profile
	local rows: { Catch.Pet } = table.clone(profile.Pets)
	table.sort(rows, function(a, b)
		local x, y = Catch.income(a), Catch.income(b)
		return if x == y then a.Id < b.Id else x > y
	end)
	local moved, income = 0, 0
	for index, pet in rows do
		if index > profile.Slots then
			break
		end
		income += Catch.income(pet)
		if pet.Barn then
			moved += 1
		end
	end
	if #rows == 0 then
		Audio.play("No")
		Toast.say("Bring an animal home first", true)
	elseif moved == 0 then
		Audio.play("Click")
		Toast.say("Your best animals are already in the pen")
	else
		Net.send("Best")
		Audio.play("Quest")
		Toast.say(moved .. (if moved == 1 then " animal" else " animals") .. " moved into your pen!")
	end
end

local fill: () -> ()

local function find(profile: any): Catch.Pet?
	for _, pet in profile.Pets do
		if pet.Id == chosen then
			return pet
		end
	end
	return nil
end

local function empty(profile: any)
	local card = Kit.card(side, Theme.White, 20, 5, { Size = UDim2.fromScale(1, 1) })
	Kit.fade(card, Theme.Paint.Grey.Top, Theme.Paint.Grey.Face)
	Kit.icon(card, "Paw", 230, UDim2.new(0.5, 0, 0, 180))
	Kit.text(card, { Text = if #profile.Pets == 0 then "Go for a ride! The animal you bring home lives here." else "Pick an animal", Size = 42, Wrap = true, Y = Enum.TextYAlignment.Top, At = UDim2.fromOffset(20, 310), Box = UDim2.new(1, -40, 0, 220) })
end

local function detail(profile: any)
	Kit.clear(side)
	local pet = find(profile)
	if not pet then
		empty(profile)
		return
	end
	local rank = Cards.rank(pet.Name)
	local card = Cards.plate(side, rank, 20, { Size = UDim2.fromScale(1, 1) })
	Shine.spin(Kit.art(card, "Rays", 360, UDim2.new(0.5, 0, 0, 132), Theme.White, 0.5, 2), 0)
	local title = Catch.title(pet)
	local long = #title > 15
	Cards.animal(card, pet.Name, pet.Variant, 226, UDim2.new(0.5, 0, 0, 126), true, 4)
	Kit.text(card, { Text = rank.Name, Size = 36, Color = Util.hex(rank.Top), X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(14, 8), Box = UDim2.new(1, -20, 0, 38), Z = 6 })
	local label = Cards.title(card, pet, if long then 42 else math.min(54, 640 / #title), UDim2.fromOffset(6, 232), UDim2.new(1, -12, 0, if long then 88 else 56), nil, 5)
	label.TextWrapped = long
	local y = if long then 322 else 292
	Kit.text(card, { Text = Cards.odds(pet.Odds), Size = 40, At = UDim2.fromOffset(6, y), Box = UDim2.new(1, -12, 0, 42), Z = 5 })
	Kit.text(card, { Text = Cards.rate(Catch.income(pet)), Size = 60, Color = Theme.Cash, At = UDim2.fromOffset(6, y + 40), Box = UDim2.new(1, -12, 0, 62), Z = 5 })
	Kit.button(card, { W = 128, H = 82, Paint = "Purple", Text = if pet.Barn then "Pen" else "Barn", TextSize = 46, At = UDim2.new(0, 18, 1, -18), Anchor = Vector2.new(0, 1), Name = "Move" }, function()
		Net.send("Place", pet.Id)
	end)
	if not selling then
		local next = Fuse.next(pet.Variant)
		local mates = #Fuse.mates(profile.Pets, pet)
		local able = mates >= Fuse.Need
		Kit.button(card, { W = 330, H = 76, Paint = if able then "Yellow" else "Grey", Text = if not next then "Best skin!" elseif able then "Mix 3 pets" else "Mix " .. mates .. "/" .. Fuse.Need, TextSize = 46, Icon = "CrateMix", IconSize = 92, IconAt = UDim2.fromOffset(46, 34), TextAt = UDim2.fromOffset(84, -1), TextBox = UDim2.new(1, -96, 1, 0), At = UDim2.new(0.5, 0, 1, -110), Anchor = Vector2.new(0.5, 1), Name = "Mix" }, function()
			if able and next then
				panel.Close()
				Net.send("Fuse", pet.Id)
			else
				Audio.play("No")
				Toast.say(if next then "Get 3 " .. title .. " to make it " .. Animals.Variants[next].Name else "This is the best skin", true)
			end
		end)
	end
	local sell: Kit.Button
	sell = Kit.button(card, { W = 194, H = 82, Paint = "Lime", Text = if sure == pet.Id then "Sure?" else "Sell " .. Util.short(Catch.price(pet)), TextSize = 44, At = UDim2.new(1, -18, 1, -18), Anchor = Vector2.new(1, 1), Name = "Sell", Quiet = true }, function()
		if sure ~= pet.Id and (rank.Name ~= "Common" or pet.Size > 2 or pet.Variant > 1) then
			sure = pet.Id
			sell.Say("Sure?")
			sell.Paint("Orange")
			Audio.play("Click")
			return
		end
		Net.send("Sell", pet.Id)
		Audio.play("Sell")
		Audio.play("Coins")
		chosen = 0
	end)
end

fill = function()
	local profile = Store.Profile
	Kit.clear(list)
	local placed = 0
	for _, pet: Catch.Pet in profile.Pets do
		if not pet.Barn then
			placed += 1
		end
	end
	local rows: { any } = table.clone(profile.Pets)
	table.sort(rows, function(a: any, b: any)
		if (a.Barn == true) ~= (b.Barn == true) then
			return (a.Barn == true) == selling
		end
		local x, y = Catch.income(a), Catch.income(b)
		return if x == y then (a.Id :: number) < (b.Id :: number) else x > y
	end)
	if chosen == 0 and rows[1] then
		chosen = rows[1].Id
	end
	local able: { [string]: number } = {}
	for _, pet in rows do
		local key = pet.Name .. pet.Variant
		able[key] = (able[key] or 0) + 1
	end
	for index, pet in rows do
		local spot = Kit.new("TextButton", { Name = "Pet" .. pet.Id, Text = "", AutoButtonColor = false, LayoutOrder = index, ZIndex = 4, Parent = list })
		local plate = Cards.plate(spot, Cards.rank(pet.Name), 18, { Size = UDim2.fromScale(1, 1), Lip = 7 })
		if chosen == pet.Id then
			Kit.round(spot, 18)
			Kit.stroke(spot, 11, Theme.Gold, true)
		end
		Cards.animal(plate, pet.Name, pet.Variant, 158, UDim2.new(0.5, 0, 0, 78), true, 4)
		if not selling and able[pet.Name .. pet.Variant] >= Fuse.Need and Fuse.next(pet.Variant) then
			Kit.icon(plate, "CrateMix", 70, UDim2.new(0, 30, 1, -66), nil, 7)
		end
		if pet.Size > 1 then
			local size = Catch.Sizes[pet.Size]
			Kit.text(plate, { Text = size.Name, Size = 32, Color = Util.hex(size.Color), X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(9, 2), Box = UDim2.new(1, -12, 0, 34), Z = 6 })
		end
		if pet.Barn then
			Kit.icon(plate, "Barn", 58, UDim2.new(1, -24, 0, 24), nil, 6)
		else
			local mark = Kit.card(plate, Theme.Paint.Lime.Face, 14, 4, { Name = "InPen", Size = UDim2.fromOffset(92, 34), Position = UDim2.new(1, -98, 0, 6), ZIndex = 6 })
			Kit.text(mark, { Text = "In pen", Size = 27, Z = 7 })
		end
		Kit.text(plate, { Text = if selling then Util.short(Catch.price(pet)) else Cards.rate(Catch.income(pet)), Size = 42, Color = if selling then Theme.Gold elseif pet.Barn then Theme.Soft else Theme.Cash, At = UDim2.new(0, 2, 1, -54), Box = UDim2.new(1, -4, 0, 44), Z = 5 })
		spot.Activated:Connect(function()
			chosen, sure = pet.Id, 0
			Audio.play("Click")
			fill()
		end)
	end
	count.Text = "Pets " .. placed .. "/" .. profile.Slots
	rate.Text = Cards.rate(profile.Income)
	local price = Layout.price(profile.Slots)
	spotButton.Root.Visible = price ~= nil and not selling
	bestButton.Root.Visible = not selling
	sweepButton.Root.Visible = selling
	if price then
		spotButton.Say("Max " .. Layout.grow(profile.Slots) .. " for " .. Util.short(price))
		spotButton.Paint(if Store.coins() >= price then "Lime" else "Grey")
	end
	local sum = 0
	for _, pet in rows do
		if plain(pet) then
			sum += Catch.price(pet)
		end
	end
	sweepButton.Say(if sum > 0 then "Sell barn " .. Util.short(sum) else "Barn is empty")
	sweepButton.Paint(if sum > 0 then "Lime" else "Grey")
	detail(profile)
end

local function show(sell: boolean, id: number?)
	if not Store.Profile then
		return
	end
	local mix = if sell then nil else Fuse.first(Store.Profile.Pets)
	chosen, sure, selling = id or (if mix then mix.Id else 0), 0, sell
	panel.Title(if sell then "Sell Pets" else "My Pets")
	list.CanvasPosition = Vector2.zero
	fill()
	panel.Open()
	Kit.cascade(list)
end

function Pets.open(id: number?)
	show(false, id)
end

function Pets.sell()
	show(true)
end

function Pets.start()
	Store.watch(function(_, keys)
		if panel.Shown and (keys.Pets or keys.Slots) then
			fill()
		end
	end)
end

return Pets
