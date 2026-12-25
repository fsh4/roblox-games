--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Layout = require(Shared.Pens)
local Audio = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)
local Cards = require(script.Parent.Cards)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

type Card = { Root: Frame, Image: ImageLabel, Plate: Frame, Note: TextLabel, New: TextLabel, Pet: Catch.Pet, Ids: { number }, Fresh: boolean, Open: boolean }

local Haul = {}
local SIZE, GAP, WIDE = 112, 12, 3
local FIRST, STEP = 0.35, 0.17
local LONG = WIDE * SIZE + (WIDE - 1) * GAP
local turn = 0
local cards: { Card } = {}
local box = Kit.group("Haul", Vector2.new(1, 0), UDim2.new(1, -30, 0, if Kit.Phone then 24 else 34), LONG, 700)
box.Visible = false
local title = Kit.text(box, { Text = "", Size = 50, X = Enum.TextXAlignment.Right, Box = UDim2.new(1, 0, 0, 52), Name = "Title" })
local grid = Kit.new("Frame", { Name = "Grid", Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 0), ZIndex = 3, Parent = box })
local foot, barn = Cards.chip(box, "Barn", "", Theme.White, 48)

local function room()
	local profile = Store.Profile
	if not profile then
		return
	end
	local count, most = Layout.stored(profile.Pets), Layout.hold(profile.Slots)
	barn.Text = count .. "/" .. most
	barn.TextColor3 = if count >= most then Theme.Bad elseif count >= most * 0.8 then Theme.Gold else Theme.White
end

local function open(card: Card, loud: boolean)
	if card.Open then
		return
	end
	card.Open = true
	local pet = card.Pet
	card.Plate.Visible = true
	Icons.set(card.Image, Icons.animal(pet.Name, pet.Variant))
	card.Image.Size = UDim2.fromOffset(SIZE * 0.98, SIZE * 0.98)
	card.Note.Visible = #card.Ids > 1
	card.New.Visible = card.Fresh
	Kit.pop(card.Root, 0.45, 0.3)
	if loud then
		Audio.play("Pop", 1 + #cards * 0.02 + math.random() * 0.12, 0.6)
	end
end

local function build(item: any, index: number): Card
	local pet: Catch.Pet = item.Pet
	local column, line = (index - 1) % WIDE, (index - 1) // WIDE
	local root = Kit.new("Frame", { Name = "Animal" .. index, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(SIZE, SIZE), Position = UDim2.new(1, -(column * (SIZE + GAP) + SIZE / 2), 0, line * (SIZE + GAP) + SIZE / 2), ZIndex = 3, Parent = grid })
	local plate = Cards.plate(root, Cards.rank(pet.Name), 20, { Size = UDim2.fromScale(1, 1), ZIndex = 1 })
	plate.Visible = false
	local image = Kit.icon(root, "Crate", SIZE * 0.86, UDim2.fromScale(0.5, 0.5), nil, 4)
	local note = Kit.text(root, { Text = "", Size = 42, X = Enum.TextXAlignment.Right, At = UDim2.new(0, 0, 1, -40), Box = UDim2.new(1, -2, 0, 42), Z = 6, Name = "Count" })
	local new = Kit.text(root, { Text = "NEW", Size = 34, Color = Theme.Gold, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(4, -8), Box = UDim2.new(1, 0, 0, 34), Z = 6, Name = "New" })
	note.Visible, new.Visible = false, false
	return { Root = root, Image = image, Plate = plate, Note = note, New = new, Pet = pet, Ids = { pet.Id }, Fresh = item.New == true, Open = false }
end

function Haul.show(small: { any }, big: { any }): number
	Haul.hide()
	local total = #small + #big
	if total == 0 then
		return 0
	end
	local mine = turn
	local same: { [string]: Card } = {}
	local wait: { Card } = {}
	local order = table.clone(small)
	table.sort(order, function(a: any, b: any)
		local x, y = Catch.income(a.Pet), Catch.income(b.Pet)
		return if x == y then a.Pet.Id < b.Pet.Id else x > y
	end)
	for _, item in big do
		table.insert(cards, build(item, #cards + 1))
	end
	for _, item in order do
		local pet: Catch.Pet = item.Pet
		local key = pet.Name .. ":" .. pet.Variant .. ":" .. pet.Size
		local card = same[key]
		if card then
			table.insert(card.Ids, pet.Id)
			card.Note.Text = "x" .. #card.Ids
			card.Fresh = card.Fresh or item.New == true
		else
			card = build(item, #cards + 1)
			same[key] = card
			table.insert(cards, card)
			table.insert(wait, card)
		end
	end
	local lines = math.ceil(#cards / WIDE)
	grid.Size = UDim2.new(1, 0, 0, lines * (SIZE + GAP))
	foot.Position = UDim2.new(1, -170, 0, 66 + lines * (SIZE + GAP))
	title.Text = total .. (if total == 1 then " animal" else " animals")
	room()
	box.Visible = true
	for index, card in wait do
		task.delay(FIRST + (index - 1) * STEP, function()
			if turn == mine then
				open(card, true)
			end
		end)
	end
	return FIRST + #wait * STEP
end

function Haul.reveal(id: number)
	for _, card in cards do
		if table.find(card.Ids, id) then
			open(card, false)
		end
	end
end

function Haul.all()
	for _, card in cards do
		open(card, false)
	end
end

function Haul.hush(on: boolean)
	box.Visible = not on and #cards > 0
end

function Haul.count(): number
	local count = 0
	for _, card in cards do
		count += if card.Open then #card.Ids else 0
	end
	return count
end

function Haul.hide()
	turn += 1
	box.Visible = false
	for _, card in cards do
		card.Root:Destroy()
	end
	table.clear(cards)
end

return Haul
