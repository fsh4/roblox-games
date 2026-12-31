--!strict
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Util = require(Shared.Util)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Cards = require(script.Parent.Cards)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)

local PetInfo = {}
local W, H = 372, 330
local WAIT, SLIP, STAY, AGAIN = 0.32, 14, 3.5, 30
local sheet = Kit.group("PetInfo", Vector2.new(0.5, 1), UDim2.fromOffset(0, 0), W, H, "Panel", Kit.Top)
sheet.ZIndex = 60
sheet.Visible = false
local seen: { [string]: { Count: number, At: number } } = {}
local turn, shown = 0, ""
local many: TextLabel?

local function key(name: string, variant: number, size: number): string
	return name .. "." .. variant .. "." .. size
end

local function row(parent: Instance, order: number, name: string, text: string, color: Color3): TextLabel
	local y = 104 + (order - 1) * 42
	Kit.text(parent, { Text = name, Size = 32, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(18, y), Box = UDim2.fromOffset(150, 40), Z = 5 })
	return Kit.text(parent, { Text = text, Size = 34, Color = color, X = Enum.TextXAlignment.Right, At = UDim2.fromOffset(120, y), Box = UDim2.fromOffset(W - 138, 40), Z = 5 })
end

local function tell(count: number): string
	return if count == 1 then "Only this one!" else Util.comma(count)
end

function PetInfo.hide()
	turn += 1
	shown = ""
	many = nil
	sheet.Visible = false
end

function PetInfo.show(pet: Catch.Pet, from: GuiObject)
	turn += 1
	local mine = turn
	Kit.clear(sheet)
	local rank = Cards.rank(pet.Name)
	local card = Kit.card(sheet, Theme.Sheet, 22, 6, { Name = "Card", Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	local head = Cards.plate(card, rank, 18, { Size = UDim2.new(1, -16, 0, 88), Position = UDim2.fromOffset(8, 8), ZIndex = 3 })
	local title = Catch.title(pet)
	Cards.title(head, pet, math.min(42, 600 / #title), UDim2.fromOffset(6, 2), UDim2.new(1, -12, 0, 48), nil, 5)
	Kit.text(head, { Text = rank.Name, Size = 30, Color = Util.hex(rank.Top), At = UDim2.fromOffset(6, 46), Box = UDim2.new(1, -12, 0, 34), Z = 5 })
	local secret = Animals.hidden(pet.Name)
	local look, size = Animals.Variants[pet.Variant], Catch.Sizes[pet.Size]
	row(card, 1, "Earns", Cards.rate(Catch.income(pet)), Theme.Cash)
	row(card, 2, "Look", if secret then "???" elseif pet.Variant == 1 then "Normal" else look.Name .. " x" .. look.Pay, if pet.Variant == 1 then Theme.White else Util.hex(look.Color))
	row(card, 3, "Size", if secret then "???" elseif pet.Size == 1 then "Normal" else size.Name .. " x" .. size.Pay, Util.hex(size.Color))
	row(card, 4, "Chance", Cards.chance(pet), Theme.White)
	shown = key(pet.Name, pet.Variant, pet.Size)
	local old = seen[shown]
	many = row(card, 5, "Exist", if secret then "???" elseif old then tell(old.Count) else "...", Theme.Gold)
	if not secret and (not old or os.clock() - old.At > AGAIN) then
		Net.send("Exist", pet.Name, pet.Variant, pet.Size)
	end
	local screen = Kit.Top.AbsoluteSize
	local zero = Kit.Top.AbsolutePosition
	local wide, high = sheet.AbsoluteSize.X, sheet.AbsoluteSize.Y
	local at, box = from.AbsolutePosition - zero, from.AbsoluteSize
	local x = math.clamp(at.X + box.X / 2, wide / 2 + 6, math.max(screen.X - wide / 2 - 6, wide / 2 + 6))
	local above = at.Y - 8 >= high
	if above then
		sheet.Position = UDim2.fromOffset(x, at.Y - 8)
	else
		local side = at.X + box.X + 8 + wide / 2
		x = if side + wide / 2 <= screen.X then side else at.X - 8 - wide / 2
		sheet.Position = UDim2.fromOffset(math.max(x, wide / 2 + 6), math.clamp(at.Y + box.Y / 2 + high / 2, high + 6, math.max(screen.Y - 6, high + 6)))
	end
	sheet.Visible = true
	Kit.pop(sheet, 0.7, 0.18)
	Audio.play("Pop")
	task.delay(STAY, function()
		if turn == mine then
			PetInfo.hide()
		end
	end)
end

function PetInfo.hold(button: GuiButton, pet: Catch.Pet, tap: (() -> ())?)
	local press, start, held = 0, Vector3.zero, false
	button.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 and input.KeyCode ~= Enum.KeyCode.ButtonA then
			return
		end
		PetInfo.hide()
		press += 1
		start, held = input.Position, false
		local mine = press
		task.delay(WAIT, function()
			if press == mine and button.Parent and not GuiService.MenuIsOpen then
				held = true
				PetInfo.show(pet, button)
			end
		end)
	end)
	button.InputChanged:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) and (input.Position - start).Magnitude > SLIP and not held then
			press += 1
		end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement then
			press += 1
		end
	end)
	button.Activated:Connect(function()
		if held then
			held = false
		elseif tap then
			tap()
		end
	end)
end

function PetInfo.start()
	table.insert(Modal.Watch, function()
		PetInfo.hide()
	end)
	Net.on("Exist", function(name: string, variant: number, size: number, count: number)
		local id = key(name, variant, size)
		seen[id] = { Count = count, At = os.clock() }
		if shown == id and many then
			many.Text = tell(count)
		end
	end)
end

return PetInfo
