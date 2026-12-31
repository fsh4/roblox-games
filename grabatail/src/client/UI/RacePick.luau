--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Layout = require(Shared.Pens)
local Race = require(Shared.Race)
local Util = require(Shared.Util)
local Audio = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)
local Cards = require(script.Parent.Cards)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)

type Cell = { Root: TextButton, Ring: UIStroke, Mark: Frame, Shade: Frame, Name: string, Variant: number }

local RacePick = { Pick = nil :: ((number) -> ())?, Quit = nil :: (() -> ())? }
local W, H, MOST = 1360, 680, 40
local STAGE = 430
local panel = Modal.new("RacePick", "Pick your racer", "EvRace", W, H)

local stage = Kit.card(panel.Body, Theme.Sky, 26, 6, { Name = "Stage", Size = UDim2.new(0, STAGE, 1, -6), ZIndex = 4 })
Kit.round(Kit.studs(stage, 44, 0.75, 4), 26)
local shown = Kit.new("Frame", { Name = "Shown", Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = stage })
local art = Kit.icon(shown, "Pig", 300, UDim2.new(0.5, 0, 0, 160), nil, 6)
local called = Kit.text(shown, { Text = "", Size = 52, At = UDim2.fromOffset(0, 306), Box = UDim2.new(1, 0, 0, 58), Z = 7 })
local trick = Kit.text(shown, { Text = "", Size = 46, At = UDim2.fromOffset(0, 364), Box = UDim2.new(1, 0, 0, 50), Z = 7 })
local line = Kit.text(shown, { Text = "", Size = 32, At = UDim2.fromOffset(0, 412), Box = UDim2.new(1, 0, 0, 38), Z = 7 })
local ready = Kit.card(stage, Theme.Paint.Lime.Face, 20, 6, { Name = "Ready", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.new(1, -44, 0, 86), ZIndex = 6 })
Kit.round(Kit.studs(ready, 40, 0.75, 6), 20)
local readyText = Kit.text(ready, { Text = "", Size = 50, Z = 8 })

local field = Kit.scroll(panel.Body, { Name = "Pets", Position = UDim2.fromOffset(STAGE + 22, 0), Size = UDim2.new(1, -STAGE - 22, 1, -112) })
Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(190, 204), CellPadding = UDim2.fromOffset(15, 18), SortOrder = Enum.SortOrder.LayoutOrder, Parent = field })
Kit.pad(field, 14, 14, 16, 14)
local bar = Kit.bar(panel.Body, 510, 70, UDim2.new(0, STAGE + 34, 1, -82), Theme.Gold)
local clock = Kit.text(bar.Root, { Text = "", Size = 40, Z = 8 })
Kit.button(panel.Body, { W = 250, H = 84, Paint = "Red", Text = "Leave race", TextSize = 38, At = UDim2.new(1, -254, 1, -90), Name = "Quit", Quiet = true }, function()
	panel.Close()
	if RacePick.Quit then
		RacePick.Quit()
	end
end)
local cells: { [number]: Cell } = {}
local chosen = 0

local function mark(id: number, fresh: boolean)
	chosen = id
	for key, cell in cells do
		local on = key == id
		cell.Ring.Color = if on then Theme.Cash else Theme.Ink
		cell.Ring.Enabled = on
		cell.Mark.Visible = on
		cell.Shade.Visible = not on
	end
	local cell = cells[id]
	if not cell then
		return
	end
	local rank, trait = Cards.rank(cell.Name), Race.Traits[Race.trait(cell.Name)]
	stage.BackgroundColor3 = Util.hex(rank.Low)
	Icons.set(art, Icons.animal(cell.Name, cell.Variant))
	called.Text = Animals.ByName[cell.Name].Show
	trick.Text, trick.TextColor3 = trait.Name, Util.hex(trait.Color)
	line.Text = trait.Line
	readyText.Text = "Selected!"
	if fresh then
		Kit.pop(shown, 0.7, 0.28)
		Kit.pop(ready, 0.8, 0.28)
	end
end

local function add(order: number, id: number, name: string, variant: number)
	local trait = Race.Traits[Race.trait(name)]
	local root = Kit.new("TextButton", { Name = "Racer" .. id, Text = "", AutoButtonColor = false, ZIndex = 4, LayoutOrder = order, Parent = field })
	local plate = Cards.plate(root, Cards.rank(name), 18, { Size = UDim2.fromScale(1, 1), Lip = 7 })
	Kit.round(root, 18)
	local ring = Kit.stroke(root, 14, Theme.Cash, true)
	Cards.animal(plate, name, variant, 138, UDim2.new(0.5, 0, 0, 74), true, 4)
	Kit.text(plate, { Text = trait.Name, Size = 38, Color = Util.hex(trait.Color), At = UDim2.new(0, 2, 1, -62), Box = UDim2.new(1, -4, 0, 44), Z = 6 })
	local shade = Kit.new("Frame", { Name = "Shade", BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.68, Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = root })
	Kit.round(shade, 18)
	local tick = Kit.card(root, Theme.Paint.Lime.Face, 30, 5, { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -20, 0, 20), Size = UDim2.fromOffset(60, 60), ZIndex = 10 })
	for _, stick in { { 21, 33, 20, 45 }, { 35, 28, 34, -48 } } do
		local bit = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(stick[1], stick[2]), Size = UDim2.fromOffset(stick[3], 9), Rotation = stick[4], BackgroundColor3 = Theme.White, ZIndex = 11, Parent = tick })
		Kit.round(bit, 4)
	end
	cells[id] = { Root = root, Ring = ring, Mark = tick, Shade = shade, Name = name, Variant = variant }
	root.Activated:Connect(function()
		if chosen ~= id then
			Audio.play("Put", 1.2, 0.6)
			mark(id, true)
			Kit.pop(tick, 0.3, 0.25)
			if RacePick.Pick then
				RacePick.Pick(id)
			end
		end
		Kit.pop(root, 0.92, 0.2)
	end)
end

function RacePick.best(): number
	local best, id = -1, 0
	for _, pet in if Store.Profile then Layout.known(Store.Profile.Pets) else {} do
		local value = Catch.income(pet)
		if value > best and Animals.ByName[pet.Name] then
			best, id = value, pet.Id
		end
	end
	return id
end

function RacePick.open(id: number)
	Kit.clear(field)
	table.clear(cells)
	local pets, seen, order = Layout.known(Store.Profile.Pets), {} :: { [string]: boolean }, 0
	table.sort(pets, function(a, b)
		if (a.Id == id) ~= (b.Id == id) then
			return a.Id == id
		end
		return Catch.income(a) > Catch.income(b)
	end)
	for _, pet in pets do
		local key = pet.Name .. pet.Variant
		if not seen[key] and order < MOST and Animals.ByName[pet.Name] then
			seen[key] = true
			order += 1
			add(order, pet.Id, pet.Name, pet.Variant)
		end
	end
	if order == 0 then
		add(1, 0, Race.Loaner, 1)
	end
	mark(id, false)
	panel.Open()
end

function RacePick.close()
	if panel.Shown then
		panel.Close()
	end
end

function RacePick.chosen(): number
	return chosen
end

function RacePick.time(left: number, many: number)
	if panel.Shown then
		clock.Text = string.format("Starts in %d s, %d joined", math.max(0, math.ceil(left)), many)
		bar.Set(math.clamp(left / Race.Wait, 0.03, 1))
	end
end

return RacePick
