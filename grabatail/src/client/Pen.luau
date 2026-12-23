--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Layout = require(Shared.Pens)
local Util = require(Shared.Util)
local Beast = require(script.Parent.Beast)
local Fit = require(script.Parent.Fit)
local Fx = require(script.Parent.Fx)
local Models = require(script.Parent.Models)
local Net = require(script.Parent.Net)
local Signs = require(script.Parent.Signs)
local Audio = require(script.Parent.Sound)
local Cards = require(script.Parent.UI.Cards)
local Theme = require(script.Parent.UI.Theme)

type Guest = { Id: number, Beast: Beast.Beast, Slot: number, At: Vector3, Yaw: number, Tag: BillboardGui, Pet: Catch.Pet, Hop: number, Push: number }
type Yard = { Index: number, Owner: number, Slots: number, Folder: Folder, Fence: string, Shell: MeshPart?, Pads: { MeshPart }, Next: MeshPart?, Price: BillboardGui?, PriceText: TextLabel?, Titles: { TextLabel }, Lines: { TextLabel }, Guests: { [number]: Guest }, Rows: { any }, Rate: number, Rest: number, Coin: number, Call: number }

local Pen = {}
Pen.Hide = nil :: number?
Pen.Quiet = false
local me = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "Pens"
folder.Parent = Workspace

local SHOW = { 1, 1.18, 1.36, 1.55 }
local WALK = 17
local yards: { [number]: Yard } = {}
local turn = 0

local function prop(name: string, at: CFrame, parent: Instance): MeshPart
	local part = Models.clone(name)
	part.CastShadow = part.Size.Y > 5
	part.CFrame = at * Models.offset(name, 1)
	part.Parent = parent
	return part
end

local function shell(yard: Yard, name: string)
	if yard.Fence == name then
		return
	end
	if yard.Shell then
		yard.Shell:Destroy()
	end
	yard.Fence = name
	yard.Shell = prop(name, Layout.at(yard.Index), yard.Folder)
end

local function build(index: number): Yard
	local home = Instance.new("Folder")
	home.Name = "Pen" .. index
	home.Parent = folder
	local yard: Yard = { Index = index, Owner = 0, Slots = 0, Folder = home, Fence = "", Pads = {}, Titles = {}, Lines = {}, Guests = {}, Rows = {}, Rate = 0, Rest = 0, Coin = math.random() * 3, Call = 1 + math.random() * 5 }
	shell(yard, "PenWood")
	local at = Layout.at(index)
	for _, side in { at * CFrame.new(0, 16.1, -22.46), at * CFrame.new(0, 16.1, -19.94) * CFrame.Angles(0, math.pi, 0) } do
		local gui = Signs.screen(side, 24.6, 6.4, 24, home)
		table.insert(yard.Titles, Signs.line(gui, 0.06, 0.52, Theme.White, 0.03, 0.94))
		table.insert(yard.Lines, Signs.line(gui, 0.58, 0.36, Theme.Cash, 0.1, 0.8))
	end
	yards[index] = yard
	return yard
end

local function name(yard: Yard)
	local player = if yard.Owner ~= 0 then Players:GetPlayerByUserId(yard.Owner) else nil
	for _, label in yard.Titles do
		label.Text = if not player then "FREE PEN" elseif player == me then "YOUR PEN" else player.DisplayName
		label.TextColor3 = if not player then Theme.Soft elseif player == me then Theme.Gold else Theme.White
	end
	for _, label in yard.Lines do
		label.Text = if player then Cards.rate(yard.Rate) else ""
	end
end

local function pads(yard: Yard)
	while #yard.Pads < yard.Slots do
		table.insert(yard.Pads, prop("PadOn", Layout.pad(yard.Index, #yard.Pads + 1), yard.Folder))
	end
	while #yard.Pads > yard.Slots do
		(table.remove(yard.Pads) :: MeshPart):Destroy()
	end
	local price = if yard.Owner == me.UserId then Layout.price(yard.Slots) else nil
	if yard.Next then
		yard.Next:Destroy()
		yard.Next = nil
	end
	if yard.Price then
		(yard.Price.Parent :: Instance):Destroy()
		yard.Price, yard.PriceText = nil, nil
	end
	if price then
		local at = Layout.pad(yard.Index, yard.Slots + 1)
		yard.Next = prop("PadNext", at, yard.Folder)
		local gui = Signs.bill(at.Position + Vector3.new(0, 3.6, 0), 7.2, 3.2, 70, yard.Folder)
		Signs.line(gui, 0, 0.42, Theme.White).Text = "NEW SPOT"
		local text = Signs.line(gui, 0.42, 0.58, Theme.Gold)
		text.Text = Util.short(price)
		yard.Price, yard.PriceText = gui, text
	end
end

local function tag(guest: Guest, high: number, parent: Instance): BillboardGui
	local pet = guest.Pet
	local gui = Signs.bill(Vector3.zero, 7.4, 2.5, 52, parent)
	gui.StudsOffsetWorldSpace = Vector3.new(0, high + 1.5, 0)
	local top = Signs.line(gui, 0, 0.52, Theme.White)
	top.Text = Catch.title(pet)
	Cards.dye(top, pet)
	local low = Signs.line(gui, 0.52, 0.48, Theme.Cash)
	low.Text = Cards.rate(Catch.income(pet))
	return gui
end

local function spot(index: number, slot: number): (Vector3, number)
	local pad = Layout.pad(index, slot)
	local x = Layout.Pads[slot].X
	local look = pad * CFrame.Angles(0, if x > 0 then 0.42 else -0.42, 0)
	local _, yaw = look:ToOrientation()
	return pad.Position + Vector3.new(0, 0.5, 0), yaw
end

local function size(pet: Catch.Pet): number
	return Fit.scale(pet.Name, 7.2, 7.4, 6.6) * SHOW[pet.Size]
end
Pen.size = size

local function drop(guest: Guest)
	guest.Beast:free()
	local holder = guest.Tag.Parent
	if holder then
		holder:Destroy()
	end
end

local function fill(yard: Yard)
	local seen: { [number]: boolean } = {}
	local slot = 0
	for _, row in yard.Rows do
		local id = row[1]
		if not (yard.Owner == me.UserId and Pen.Hide == id) then
			slot += 1
			seen[id] = true
			local guest = yard.Guests[id]
			if guest then
				if guest.Slot ~= slot then
					guest.Slot = slot
					guest.Hop = 0.5
				end
			elseif slot <= #Layout.Pads then
				local pet: Catch.Pet = { Id = id, Name = Animals.List[row[2]].Name, Variant = row[3], Size = row[4], Odds = 2 }
				local beast = Beast.new(pet.Name, pet.Variant, yard.Folder, size(pet))
				beast:face("Idle")
				local at, yaw = spot(yard.Index, slot)
				local made = { Id = id, Beast = beast, Slot = slot, At = at, Yaw = yaw, Pet = pet, Hop = 0, Push = math.random() * 9 } :: any
				made.Tag = tag(made, beast.High, yard.Folder)
				yard.Guests[id] = made
			end
		end
	end
	for id, guest in yard.Guests do
		if not seen[id] then
			yard.Guests[id] = nil
			drop(guest)
		end
	end
	yard.Rest = 9
end

local function show(row: any)
	local owner, index, slots, rows, rate = row[1], row[2], row[3], row[4], row[5]
	local yard = yards[index]
	if not yard then
		return
	end
	local grew = yard.Owner == owner and slots > yard.Slots and yard.Slots > 0
	yard.Owner, yard.Slots, yard.Rows, yard.Rate = owner, slots, rows, rate
	shell(yard, Layout.tier(slots))
	pads(yard)
	name(yard)
	fill(yard)
	if grew then
		local at = Layout.pad(index, slots).Position
		Fx.burst("Dust", at + Vector3.new(0, 1, 0), 18, "ffe7bd")
		Fx.burst("Star", at + Vector3.new(0, 2, 0), 22, "ffe36b")
		if owner == me.UserId then
			Audio.play("Build")
		end
	end
end

local function empty(index: number)
	local yard = yards[index]
	if yard then
		yard.Owner, yard.Slots, yard.Rows, yard.Rate = 0, 0, {}, 0
		shell(yard, "PenWood")
		pads(yard)
		name(yard)
		fill(yard)
	end
end

function Pen.mine(): number?
	local index = me:GetAttribute("Pen")
	return if type(index) == "number" then index else nil
end

function Pen.refresh()
	local index = Pen.mine()
	if index and yards[index] then
		fill(yards[index])
	end
end

function Pen.from(id: number, at: Vector3, yaw: number)
	local index = Pen.mine()
	local guest = if index then yards[index].Guests[id] else nil
	if guest then
		guest.At, guest.Yaw, guest.Hop = at, yaw, 0
	end
end

local function move(yard: Yard, guest: Guest, dt: number)
	local goal, yaw = spot(yard.Index, guest.Slot)
	local gap = (goal - guest.At) * Vector3.new(1, 0, 1)
	local speed = 0
	if gap.Magnitude > 0.3 then
		speed = WALK
		guest.At += gap.Unit * math.min(gap.Magnitude, WALK * dt)
		yaw = math.atan2(-gap.X, -gap.Z)
	else
		guest.At = goal
	end
	local swing = (yaw - guest.Yaw + math.pi) % (math.pi * 2) - math.pi
	guest.Yaw += swing * math.min(1, dt * 8)
	guest.Push -= dt
	if guest.Push < 0 then
		guest.Push = 5 + math.random() * 9
		guest.Hop = 0.42
	end
	guest.Hop = math.max(0, guest.Hop - dt)
	guest.Beast.Jump = math.sin(math.clamp(guest.Hop / 0.42, 0, 1) * math.pi) * 1.3
	guest.Beast:pose(CFrame.new(guest.At) * CFrame.Angles(0, guest.Yaw, 0), speed, 0, 0, dt)
	local holder = guest.Tag.Parent :: BasePart
	if (holder.CFrame.Position - guest.At).Magnitude > 0.05 then
		holder.CFrame = CFrame.new(guest.At)
	end
end

function Pen.step(dt: number)
	turn += 1
	local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
	for index, yard in yards do
		yard.Rest += dt
		local far = (Layout.at(index).Position - eye).Magnitude
		local every = if far < 62 then 1 elseif far < 130 then 3 else 9
		if (turn + index) % every == 0 then
			local rest = math.min(yard.Rest, 0.4)
			yard.Rest = 0
			for _, guest: Guest in yard.Guests do
				move(yard, guest, rest)
			end
		end
		if far < 90 and next(yard.Guests) then
			yard.Coin -= dt
			if yard.Coin < 0 then
				yard.Coin = 0.9 + math.random()
				local list: { Guest } = {}
				for _, guest: Guest in yard.Guests do
					table.insert(list, guest)
				end
				local guest = list[math.random(#list)]
				Fx.burst("Coin", guest.At + Vector3.new(0, guest.Beast.Tall + 1, 0), 3)
			end
		end
		if far < 60 and next(yard.Guests) and not Pen.Quiet then
			yard.Call -= dt
			if yard.Call < 0 then
				yard.Call = 4 + math.random() * 7
				local near: Guest?, gap = nil, 44
				for _, guest: Guest in yard.Guests do
					local away = (guest.At - eye).Magnitude * (0.6 + math.random() * 0.8)
					if away < gap then
						near, gap = guest, away
					end
				end
				if near then
					near.Hop = 0.42
					Audio.at(near.Beast.Info.Voice, near.At + Vector3.new(0, 3, 0), 62, 1.02 + math.random() * 0.14, 0.7)
				end
			end
		end
		if yard.Price then
			yard.Price.Enabled = not Pen.Quiet
			yard.Price.StudsOffsetWorldSpace = Vector3.new(0, math.sin(os.clock() * 2.4) * 0.35, 0)
		end
	end
end

function Pen.next(coins: number)
	local index = Pen.mine()
	local yard = if index then yards[index] else nil
	local price = if yard then Layout.price(yard.Slots) else nil
	if yard and yard.PriceText and price then
		yard.PriceText.TextColor3 = if coins >= price then Theme.Cash else Theme.Gold
	end
end

function Pen.slots(index: number): number
	return if yards[index] then yards[index].Slots else 0
end

function Pen.start()
	for index = 1, Layout.Count do
		build(index)
		name(yards[index])
	end
	Net.on("Pen", show)
	Net.on("PenGone", empty)
end

return Pen
