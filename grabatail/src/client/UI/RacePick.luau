--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Race = require(Shared.Race)
local Util = require(Shared.Util)
local Store = require(script.Parent.Parent.Store)
local Cards = require(script.Parent.Cards)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)

local RacePick = { Pick = nil :: ((number) -> ())?, Quit = nil :: (() -> ())? }
local W, H, MOST = 1260, 640, 40
local panel = Modal.new("RacePick", "Pick your racer", "EvRace", W, H)
Kit.text(panel.Body, { Text = "Every pet is just as fast. Pick the trick you like!", Size = 38, At = UDim2.fromOffset(0, 2), Box = UDim2.new(1, 0, 0, 46) })
local field = Kit.scroll(panel.Body, { Name = "Pets", Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 1, -166) })
Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(222, 236), CellPadding = UDim2.fromOffset(14, 14), SortOrder = Enum.SortOrder.LayoutOrder, Parent = field })
Kit.pad(field, 8, 8, 16, 12)
local clock = Kit.text(panel.Body, { Text = "", Size = 46, X = Enum.TextXAlignment.Left, At = UDim2.new(0, 10, 1, -88), Box = UDim2.fromOffset(700, 80) })
Kit.button(panel.Body, { W = 300, H = 84, Paint = "Red", Text = "Leave race", TextSize = 44, At = UDim2.new(1, -306, 1, -90), Name = "Quit", Quiet = true }, function()
	panel.Close()
	if RacePick.Quit then
		RacePick.Quit()
	end
end)
local rings: { [number]: UIStroke } = {}
local chosen = 0

local function mark(id: number)
	chosen = id
	for key, ring in rings do
		ring.Enabled = key == id
	end
end

local function add(order: number, id: number, name: string, variant: number)
	local trait = Race.Traits[Race.trait(name)]
	local root = Kit.new("TextButton", { Name = "Racer" .. id, Text = "", AutoButtonColor = false, ZIndex = 4, LayoutOrder = order, Parent = field })
	local plate = Cards.plate(root, Cards.rank(name), 18, { Size = UDim2.fromScale(1, 1), Lip = 7 })
	Kit.round(root, 18)
	local ring = Kit.stroke(root, 11, Theme.Gold, true)
	Cards.animal(plate, name, variant, 140, UDim2.new(0.5, 0, 0, 74), true, 4)
	Kit.text(plate, { Text = trait.Name, Size = 40, Color = Util.hex(trait.Color), At = UDim2.new(0, 2, 1, -96), Box = UDim2.new(1, -4, 0, 42), Z = 6 })
	Kit.text(plate, { Text = trait.Line, Size = 22, At = UDim2.new(0, 2, 1, -54), Box = UDim2.new(1, -4, 0, 34), Z = 6 })
	rings[id] = ring
	root.Activated:Connect(function()
		mark(id)
		Kit.pop(root, 0.92, 0.2)
		if RacePick.Pick then
			RacePick.Pick(id)
		end
	end)
end

function RacePick.best(): number
	local best, id = -1, 0
	for _, pet in if Store.Profile then Store.Profile.Pets else {} do
		local value = Catch.income(pet)
		if value > best and Animals.ByName[pet.Name] then
			best, id = value, pet.Id
		end
	end
	return id
end

function RacePick.open(id: number)
	Kit.clear(field)
	table.clear(rings)
	local pets, seen, order = table.clone(Store.Profile.Pets), {} :: { [string]: boolean }, 0
	table.sort(pets, function(a, b)
		return Catch.income(a) > Catch.income(b)
	end)
	for _, pet in pets do
		local key = pet.Name .. pet.Variant
		if not seen[key] and order < MOST then
			seen[key] = true
			order += 1
			add(order, pet.Id, pet.Name, pet.Variant)
		end
	end
	if order == 0 then
		add(1, 0, Race.Loaner, 1)
	end
	mark(id)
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
	end
end

return RacePick
