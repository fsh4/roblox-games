--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cart = require(Shared.Cart)
local Config = require(Shared.Config)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Slots = {}

local SIZE, GAP = 100, 12
type Slot = { Root: Frame, Fill: Frame, Icon: ImageLabel, Note: TextLabel, Tick: ImageLabel, State: string, Key: string }
local list: { Slot } = {}
local PINK, WAIT = Color3.fromHex("ff6fb5"), Color3.fromHex("5d6078")
local BASE = #Config.Cart.Slots
local COUNT = BASE + 1
local more: TextLabel
local packed = 0

function Slots.build(parent: Instance, y: number)
	more = Kit.text(parent, { Text = "", Size = 44, Color = Theme.Cash, X = Enum.TextXAlignment.Right, At = UDim2.new(0, 0, 0, y + SIZE + 10), Box = UDim2.new(1, -8, 0, 46), Z = 4, Name = "More" })
	for index = 1, COUNT do
		local card = Kit.card(parent, WAIT, 18, 5, { Name = "Slot" .. index, Size = UDim2.fromOffset(SIZE, SIZE), AnchorPoint = Vector2.new(1, 0), ZIndex = 3 })
		card.Position = UDim2.new(1, -(BASE - index) * (SIZE + GAP) - 4, 0, y)
		card.Visible = index <= BASE
		local clip = Kit.new("Frame", { Name = "Clip", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ClipsDescendants = true, ZIndex = 1, Parent = card })
		local fill = Kit.card(clip, PINK, 18, 0, { Name = "Fill", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(SIZE, SIZE), ZIndex = 1 })
		Kit.fade(fill, Theme.White, Color3.fromHex("c4c7d4"))
		local icon = Kit.icon(card, "Trolley", SIZE * 0.96, UDim2.fromScale(0.5, 0.48), nil, 3)
		local note = Kit.text(card, { Text = "", Size = 32, At = UDim2.new(0, -10, 1, -36), Box = UDim2.new(1, 20, 0, 36), Z = 5 })
		local tick = Kit.icon(card, "Check", 46, UDim2.fromScale(0.94, 0.08), nil, 6)
		tick.Visible = false
		list[index] = { Root = card, Fill = clip, Icon = icon, Note = note, Tick = tick, State = "", Key = "" }
	end
end

local function put(slot: Slot, state: string, icon: string, note: string)
	local key = state .. icon
	if slot.Key == key then
		return
	end
	local fresh = state == "Full" and slot.State ~= ""
	slot.Key, slot.State = key, state
	Icons.set(slot.Icon, icon)
	slot.Icon.ImageTransparency = if state == "Full" then 0 elseif state == "Hold" then 0.35 else 0.45
	slot.Icon.Size = UDim2.fromOffset(SIZE * (if state == "Lock" then 0.62 elseif state == "Free" then 0.8 else 1.08), SIZE * (if state == "Lock" then 0.62 elseif state == "Free" then 0.8 else 1.08))
	slot.Note.Text = note
	slot.Tick.Visible = state == "Full"
	slot.Fill.Size = UDim2.fromScale(1, if state == "Full" then 1 else 0);
	(slot.Fill:FindFirstChild("Fill") :: Frame).BackgroundColor3 = if state == "Full" then Theme.Paint.Lime.Face else PINK
	if fresh then
		Kit.pop(slot.Root, 1.3, 0.3)
	end
end

function Slots.reset()
	for _, slot in list do
		slot.Key, slot.State = "", ""
	end
end

local function rest(count: number)
	if count == packed then
		return
	end
	local grew = count > packed
	packed = count
	more.Text = if count > 0 then "+" .. count .. " coming home" else ""
	if grew then
		Kit.pop(more, 1.25, 0.25)
	end
end

function Slots.live(sim: any)
	rest(#sim.Pack)
	local more = if sim.Big then 1 else 0
	if list[COUNT].Root.Visible ~= sim.Big then
		for index, slot in list do
			slot.Root.Visible = index <= BASE + more
			slot.Root.Position = UDim2.new(1, -(BASE + more - index) * (SIZE + GAP) - 4, 0, slot.Root.Position.Y.Offset)
		end
	end
	local mount = sim.Mount
	local cart = sim.Cart
	local wait = if mount and not mount.Tame and sim.Phase == "Drag" then math.clamp(mount.Age / mount.Hold, 0, 1) else nil
	local swap = 0
	if wait and #cart >= sim.Room then
		local least = Cart.least(cart)
		if Cart.worth(mount.Name, mount.Variant, mount.Size) > cart[least].Worth then
			swap = least
		end
	end
	for index, slot in list do
		local cargo = cart[index]
		if index > sim.Room then
			put(slot, "Lock", "Lock", string.format("%.4gK", (Config.Cart.Slots[index - more] or 0) / 1000))
		elseif wait and (index == swap or (not cargo and index == #cart + 1)) then
			put(slot, "Hold", Icons.animal(mount.Name, mount.Variant), "")
			slot.Fill.Size = UDim2.fromScale(1, wait)
		elseif cargo then
			put(slot, "Full", Icons.animal(cargo.Name, cargo.Variant), "")
		else
			put(slot, "Free", "Trolley", "")
		end
	end
end

return Slots
