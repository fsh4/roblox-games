--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Layout = require(Shared.Pens)
local Util = require(Shared.Util)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Cards = require(script.Parent.Cards)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Pets = {}
local panel = Modal.new("Pets", "MY PEN", "Fence", "Orange", 1240, 820)
local body = panel.Body
local chosen = 0
Modal.purse(panel)
local sure = 0

local head = Kit.new("Frame", { Name = "Head", Size = UDim2.new(1, 0, 0, 80), ZIndex = 5, Parent = body })
local count = Kit.text(head, { Text = "", Size = 44, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(6, 0), Box = UDim2.fromOffset(250, 78) })
local rate = Kit.text(head, { Text = "", Size = 44, Color = Theme.Cash, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(236, 0), Box = UDim2.fromOffset(300, 78) })
local spotButton = Kit.button(head, { W = 372, H = 80, Paint = "Lime", Text = "", TextSize = 34, Icon = "Fence", IconSize = 74, IconAt = UDim2.fromOffset(50, 36), TextAt = UDim2.fromOffset(86, -1), TextBox = UDim2.new(1, -94, 1, 0), At = UDim2.new(1, -4, 0, 0), Anchor = Vector2.new(1, 0), Name = "Spot", Radius = 22, Lip = 8, Quiet = true }, function()
	Pets.build()
end)
Kit.button(head, { W = 220, H = 80, Paint = "Blue", Text = "BEST", TextSize = 38, Icon = "Up", IconSize = 60, IconAt = UDim2.fromOffset(46, 36), TextAt = UDim2.fromOffset(74, -1), TextBox = UDim2.new(1, -84, 1, 0), At = UDim2.new(1, -392, 0, 0), Anchor = Vector2.new(1, 0), Name = "Best", Radius = 22, Lip = 8 }, function()
	Net.send("Best")
end)

local list: ScrollingFrame = Kit.scroll(body, { Name = "List", Position = UDim2.fromOffset(0, 90), Size = UDim2.new(0, 776, 1, -90) })
Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(172, 204), CellPadding = UDim2.fromOffset(16, 18), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
Kit.pad(list, 8, 10, 16, 16)
local side = Kit.new("Frame", { Name = "Side", Position = UDim2.new(1, -374, 0, 98), Size = UDim2.new(0, 370, 1, -104), ZIndex = 4, Parent = body })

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
	local card = Kit.card(side, Theme.Card, 32, 7, { Size = UDim2.fromScale(1, 1) })
	Kit.icon(card, "Crate", 220, UDim2.new(0.5, 0, 0, 170))
	Kit.text(card, { Text = if #profile.Pets == 0 then "Go for a ride. The animal you bring home lives here." else "Pick an animal", Size = 34, Font = Theme.Body, Wrap = true, Y = Enum.TextYAlignment.Top, At = UDim2.fromOffset(24, 300), Box = UDim2.new(1, -48, 0, 160) })
end

local function detail(profile: any)
	Kit.clear(side)
	local pet = find(profile)
	if not pet then
		empty(profile)
		return
	end
	local rank = Cards.rank(pet.Name)
	local card = Cards.plate(side, rank, 32, { Size = UDim2.fromScale(1, 1), Line = 7 })
	Kit.art(card, "Rays", 420, UDim2.new(0.5, 0, 0, 128), Theme.White, 0.72, 1)
	local title = Catch.title(pet)
	local long = #title > 17
	Cards.animal(card, pet.Name, pet.Variant, if long then 204 else 226, UDim2.new(0.5, 0, 0, if long then 104 else 118), true, 4)
	local label = Cards.title(card, pet, if long then 36 else math.min(44, 620 / #title), UDim2.fromOffset(6, if long then 198 else 224), UDim2.new(1, -12, 0, if long then 74 else 50), nil, 5)
	label.TextWrapped = long
	Kit.text(card, { Text = Cards.odds(pet.Odds), Size = 32, Color = Theme.White, At = UDim2.fromOffset(6, 270), Box = UDim2.new(1, -12, 0, 34), Z = 5 })
	Kit.text(card, { Text = Cards.rate(Catch.income(pet)), Size = 48, Color = Theme.Cash, At = UDim2.fromOffset(6, 306), Box = UDim2.new(1, -12, 0, 50), Z = 5 })
	Kit.button(card, { W = 320, H = 80, Paint = "Blue", Text = if pet.Barn then "PUT IN PEN" else "TO THE BARN", TextSize = 36, At = UDim2.new(0.5, 0, 1, -106), Anchor = Vector2.new(0.5, 1), Name = "Move" }, function()
		Net.send("Place", pet.Id)
	end)
	local sell: Kit.Button
	sell = Kit.button(card, { W = 320, H = 80, Paint = "Lime", Text = if sure == pet.Id then "SURE?" else "SELL " .. Util.short(Catch.price(pet)), TextSize = 36, At = UDim2.new(0.5, 0, 1, -16), Anchor = Vector2.new(0.5, 1), Name = "Sell", Quiet = true }, function()
		if sure ~= pet.Id and (rank.Name ~= "Common" or pet.Size > 2 or pet.Variant > 1) then
			sure = pet.Id
			sell.Say("SURE?")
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
			return not a.Barn
		end
		local x, y = Catch.income(a), Catch.income(b)
		return if x == y then (a.Id :: number) < (b.Id :: number) else x > y
	end)
	if chosen == 0 and rows[1] then
		chosen = rows[1].Id
	end
	for index, pet in rows do
		local spot = Kit.new("TextButton", { Name = "Pet" .. pet.Id, Text = "", AutoButtonColor = false, LayoutOrder = index, ZIndex = 4, Parent = list })
		local plate = Cards.plate(spot, Cards.rank(pet.Name), 26, { Size = UDim2.fromScale(1, 1) })
		if chosen == pet.Id then
			Kit.round(spot, 26)
			Kit.stroke(spot, 5, Theme.White, true)
		end
		Cards.animal(plate, pet.Name, pet.Variant, 160, UDim2.new(0.5, 0, 0, 82), true, 4)
		if pet.Size > 1 then
			local size = Catch.Sizes[pet.Size]
			Kit.text(plate, { Text = string.upper(size.Name), Size = 25, Color = Util.hex(size.Color), X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(10, 4), Box = UDim2.new(1, -12, 0, 32), Z = 6 })
		end
		Kit.icon(plate, if pet.Barn then "Barn" else "Fence", 48, UDim2.new(1, -24, 0, 24), nil, 6)
		Kit.text(plate, { Text = Cards.rate(Catch.income(pet)), Size = 34, Color = if pet.Barn then Theme.Soft else Theme.Cash, At = UDim2.new(0, 2, 1, -44), Box = UDim2.new(1, -4, 0, 38), Z = 5 })
		spot.Activated:Connect(function()
			chosen, sure = pet.Id, 0
			Audio.play("Click")
			fill()
		end)
	end
	count.Text = placed .. " / " .. profile.Slots
	rate.Text = Cards.rate(profile.Income)
	local price = Layout.price(profile.Slots)
	spotButton.Root.Visible = price ~= nil
	if price then
		spotButton.Say("LEVEL UP " .. Util.short(price))
		spotButton.Paint(if Store.coins() >= price then "Lime" else "Grey")
	end
	detail(profile)
end

function Pets.open(id: number?)
	chosen, sure = id or 0, 0
	fill()
	panel.Open()
	Kit.cascade(list)
end

function Pets.start()
	Store.watch(function(_, keys)
		if panel.Shown and (keys.Pets or keys.Slots) then
			fill()
		end
	end)
end

return Pets
