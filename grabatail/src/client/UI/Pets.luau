--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Fuse = require(Shared.Fuse)
local Grip = require(Shared.Grip)
local Intro = require(Shared.Intro)
local Layout = require(Shared.Pens)
local Util = require(Shared.Util)
local Worth = require(Shared.Worth)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Cards = require(script.Parent.Cards)
local Kit = require(script.Parent.Kit)
local Lab = require(script.Parent.Lab)
local Modal = require(script.Parent.Modal)
local PetCard = require(script.Parent.PetCard)
local PetSide = require(script.Parent.PetSide)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Pets = {}
local panel = Modal.new("Pets", "My Pets", "PawHeart", 1240, 800)
local body = panel.Body
local chosen = 0
local selling, sure, many = false, false, false
local picks: { [number]: boolean } = {}
local cards: { [number]: PetCard.Card } = {}
local moving: { [number]: number } = {}
local HOT = Util.hex("ff7a5c")
Modal.purse(panel)

local head = Kit.new("Frame", { Name = "Head", Size = UDim2.new(1, 0, 0, 84), ZIndex = 5, Parent = body })
local penText = Kit.text(head, { Text = "", Size = 46, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(8, -2), Box = UDim2.fromOffset(224, 46) })
local barnText = Kit.text(head, { Text = "", Size = 46, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(236, -2), Box = UDim2.fromOffset(280, 46) })
local rate = Kit.text(head, { Text = "", Size = 46, Color = Theme.Cash, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(8, 42), Box = UDim2.fromOffset(460, 46) })
local spotButton = Kit.button(head, { W = 350, H = 84, Paint = "Lime", Text = "", TextSize = 40, Icon = "Upgrade", IconSize = 78, IconAt = UDim2.fromOffset(42, 38), TextAt = UDim2.fromOffset(76, -1), TextBox = UDim2.new(1, -84, 1, 0), At = UDim2.new(1, -2, 0, 0), Anchor = Vector2.new(1, 0), Name = "Spot", Quiet = true }, function()
	Pets.build()
end)
local bestButton = Kit.button(head, { W = 250, H = 84, Paint = "Blue", Text = "Equip Best", TextSize = 46, At = UDim2.new(1, -370, 0, 0), Anchor = Vector2.new(1, 0), Name = "Best" }, function()
	Pets.best()
end)
local weakButton = Kit.button(head, { W = 372, H = 84, Paint = "Blue", Text = "", TextSize = 42, Icon = "Barn", IconSize = 84, IconAt = UDim2.fromOffset(46, 36), TextAt = UDim2.fromOffset(84, -1), TextBox = UDim2.new(1, -92, 1, 0), At = UDim2.new(1, -2, 0, 0), Anchor = Vector2.new(1, 0), Name = "Weak" }, function()
	Pets.weak()
end)

local manyButton = Kit.button(head, { W = 250, H = 84, Paint = "Grey", Text = "", TextSize = 42, At = UDim2.new(1, -392, 0, 0), Anchor = Vector2.new(1, 0), Name = "Multi" }, function()
	Pets.multi()
end)

local list: ScrollingFrame = Kit.scroll(body, { Name = "List", Position = UDim2.fromOffset(0, 98), Size = UDim2.new(0, 798, 1, -98) })
Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(176, 194), CellPadding = UDim2.fromOffset(16, 17), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
Kit.pad(list, 7, 8, 16, 14)
local side = Kit.new("Frame", { Name = "Side", Position = UDim2.new(1, -372, 0, 106), Size = UDim2.new(0, 368, 1, -110), ZIndex = 4, Parent = body })

local fill: () -> ()

local function power(profile: any): number
	return Grip.max(profile.Trained, profile.Tails, Players.LocalPlayer:GetAttribute("Grip") == true, Intro.worn(profile))
end

local function counts(profile: any): (number, number)
	return Layout.placed(profile.Pets), Layout.stored(profile.Pets)
end

local function find(profile: any, id: number): Catch.Pet?
	for _, pet in profile.Pets do
		if pet.Id == id then
			return pet
		end
	end
	return nil
end

local function picked(profile: any): { Catch.Pet }
	local rows = {}
	for _, pet in profile.Pets do
		if picks[pet.Id] then
			table.insert(rows, pet)
		end
	end
	return rows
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
	local rows: { Catch.Pet } = Layout.known(profile.Pets)
	table.sort(rows, function(a, b)
		local x, y = Catch.income(a), Catch.income(b)
		return if x == y then a.Id < b.Id else x > y
	end)
	local moved = 0
	for index, pet in rows do
		if index > profile.Slots then
			break
		end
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

function Pets.spare(): number
	return #Worth.weak(Store.Profile.Pets, power(Store.Profile))
end

function Pets.weak()
	local profile = Store.Profile
	local weak = Worth.weak(profile.Pets, power(profile))
	if #weak == 0 then
		Audio.play("No")
		Toast.say("No weak animals in your barn", true)
		return
	end
	local all = true
	for _, pet in weak do
		all = all and picks[pet.Id] == true
	end
	table.clear(picks)
	if not all then
		for _, pet in weak do
			picks[pet.Id] = true
		end
		many = many or #weak > 1
	end
	sure = false
	fill()
end

function Pets.multi()
	many = not many
	if not many then
		local keep = picks[chosen] == true
		table.clear(picks)
		if keep then
			picks[chosen] = true
		end
	end
	sure = false
	fill()
end

local function move(pet: Catch.Pet)
	local profile = Store.Profile
	local now = os.clock()
	if now < (moving[pet.Id] or 0) then
		return
	end
	local placed, barn = counts(profile)
	local secret = Animals.hidden(pet.Name)
	if pet.Barn then
		if not secret and placed >= profile.Slots then
			local low: Catch.Pet?
			for _, other in Layout.known(profile.Pets) do
				if not other.Barn and (not low or Catch.income(other) < Catch.income(low)) then
					low = other
				end
			end
			if low then
				Toast.say(Catch.title(low) .. " went to the barn")
			end
		end
	elseif not secret and barn >= Layout.hold(profile.Slots) then
		Audio.play("No")
		Toast.say("Your barn is full! Sell some animals", true)
		return
	end
	moving[pet.Id] = now + 0.6
	Audio.play("Trade")
	Net.send("Place", pet.Id, pet.Barn ~= true)
end

local function sell(rows: { Catch.Pet })
	local profile = Store.Profile
	local might = power(profile)
	local dear = 0
	for _, pet in rows do
		dear += if Worth.dear(pet, might) then 1 else 0
	end
	if dear > 0 and not sure then
		sure = true
		Audio.play("Click")
		fill()
		return
	end
	local ids = {}
	for _, pet in rows do
		table.insert(ids, pet.Id)
		picks[pet.Id] = nil
	end
	sure = false
	Net.send("Sell", ids)
	Audio.play("Sell")
	Audio.play("Coins")
	if #ids > 1 then
		Toast.say("Sold " .. #ids .. " animals for " .. Util.short(Worth.sum(rows)))
	end
end

local function mix(pet: Catch.Pet)
	panel.Close()
	Net.send("Fuse", pet.Id)
end

local function potion(pet: Catch.Pet)
	panel.Close()
	Lab.open(pet.Id)
end

local function tap(id: number)
	chosen, sure = id, false
	if selling then
		local on = not picks[id]
		if not many then
			table.clear(picks)
		end
		picks[id] = if on then true else nil
	end
	Audio.play("Click")
	fill()
end

local function order(rows: { any })
	table.sort(rows, function(a: any, b: any)
		if (a.Barn == true) ~= (b.Barn == true) then
			return (a.Barn == true) == selling
		end
		local x, y = Catch.income(a), Catch.income(b)
		if x ~= y then
			return (x > y) ~= selling
		end
		return (a.Id :: number) < (b.Id :: number)
	end)
end

fill = function()
	local profile = Store.Profile
	local placed, barn = counts(profile)
	local rows: { any } = table.clone(profile.Pets)
	order(rows)
	local alive: { [number]: boolean } = {}
	local able: { [string]: number } = {}
	for _, pet in rows do
		alive[pet.Id] = true
		local key = pet.Name .. pet.Variant
		able[key] = (able[key] or 0) + 1
	end
	for id, card in cards do
		if not alive[id] then
			card.Root:Destroy()
			cards[id], picks[id], moving[id] = nil, nil, nil
		end
	end
	if not alive[chosen] then
		chosen = if rows[1] and not selling then rows[1].Id else 0
	end
	for index, pet in rows do
		local card = cards[pet.Id]
		if not card or card.Key ~= PetCard.key(pet) then
			if card then
				card.Root:Destroy()
			end
			card = PetCard.new(list, pet, tap)
			cards[pet.Id] = card
		end
		PetCard.show(card, pet, {
			Order = index,
			Chosen = chosen == pet.Id,
			Selling = selling,
			Picked = picks[pet.Id] == true,
			Mix = not selling and able[pet.Name .. pet.Variant] >= Fuse.Need and Fuse.next(pet.Variant) ~= nil,
		})
	end
	penText.Text = "Pen " .. placed .. "/" .. profile.Slots
	local most = Layout.hold(profile.Slots)
	barnText.Text = "Barn " .. barn .. "/" .. most
	barnText.TextColor3 = if barn >= most then HOT elseif barn >= most * 0.8 then Theme.Gold else Theme.White
	rate.Text = Cards.rate(profile.Income)
	local price = Layout.price(profile.Slots)
	spotButton.Root.Visible = price ~= nil and not selling
	bestButton.Root.Visible = not selling
	weakButton.Root.Visible = selling
	manyButton.Root.Visible = selling
	manyButton.Say(if many then "Multi: On" else "Multi: Off")
	manyButton.Paint(if many then "Lime" else "Grey")
	if price then
		spotButton.Say("+" .. Layout.grow(profile.Slots) - profile.Slots .. " pets  " .. Util.short(price))
		spotButton.Paint(if Store.coins() >= price then "Lime" else "Grey")
	end
	if selling then
		local weak = Worth.weak(profile.Pets, power(profile))
		weakButton.Say(if #weak > 0 then "Pick " .. #weak .. " weak" else "No weak pets")
		weakButton.Paint(if #weak > 0 then "Blue" else "Grey")
		PetSide.sell(side, find(profile, chosen), picked(profile), sure, #rows, sell)
	else
		PetSide.show(side, find(profile, chosen), profile, sure, { Move = move, Sell = sell, Mix = mix, Potion = if Lab.can() then potion else nil })
	end
end

local function show(sell_: boolean, id: number?)
	if not Store.Profile then
		return
	end
	local mixer = if sell_ then nil else Fuse.first(Store.Profile.Pets)
	chosen, sure, selling = id or (if mixer then mixer.Id else 0), false, sell_
	many = false
	table.clear(picks)
	panel.Title(if sell_ then "Sell Pets" else "My Pets")
	fill()
	list.CanvasPosition = Vector2.zero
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
		if keys.Pets then
			table.clear(moving)
		end
		if panel.Shown and (keys.Pets or keys.Slots) then
			fill()
		end
	end)
end

return Pets
