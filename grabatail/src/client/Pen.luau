--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Layout = require(Shared.Pens)
local Util = require(Shared.Util)
local Avatar = require(script.Parent.Avatar)
local Low = require(script.Parent.Low)
local Beast = require(script.Parent.Beast)
local Fit = require(script.Parent.Fit)
local Fx = require(script.Parent.Fx)
local Models = require(script.Parent.Models)
local Net = require(script.Parent.Net)
local PenButton = require(script.Parent.PenButton)
local Signs = require(script.Parent.Signs)
local Audio = require(script.Parent.Sound)
local Cards = require(script.Parent.UI.Cards)
local Theme = require(script.Parent.UI.Theme)

local FLOAT = 8
type Guest = { Id: number, Beast: Beast.Beast, At: Vector3, Yaw: number, Tag: BillboardGui, Pet: Catch.Pet, Hop: number, Goal: Vector3?, Rest: number, Act: string, Round: number, Speed: number, Turn: number, Span: number, Fall: number?, Calm: number?, Pats: number? }
type Yard = { Index: number, Owner: number, Slots: number, Level: number, Folder: Folder, Shell: MeshPart?, Walls: { Part }, Pets: TextLabel, Count: TextLabel, Levels: TextLabel, Costs: TextLabel, Plate: BillboardGui, Face: ImageLabel, Names: TextLabel, Rates: TextLabel, Call: PenButton.Button?, Guests: { [number]: Guest }, Rows: { any }, Rate: number, Rest: number, Coin: number, Cry: number }

local Pen = {}
local SIGN = CFrame.new(-Layout.Board.x, Layout.Board.y, Layout.Board.z - 0.12)
Pen.Hide = {} :: { [number]: boolean }
Pen.Quiet = false
local TAP, SLIP, QUICK = 75, 14, 0.35
Pen.Raise = nil :: (() -> ())?
local me = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "Pens"
folder.Parent = Workspace

local SHOW = { 1, 1.14, 1.28, 1.42, 1.62 }
local PRAISE = "rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"
local WALK, TROT, TURN = 1.75, 3.4, 2.2
local NEAR, MIDDLE = 70, 140
local HUSH = 0.22
local FLAT = Vector3.new(1, 0, 1)
local yards: { [number]: Yard } = {}
Pen.List = yards
local turn = 0
local stage: Vector3?

local function puff(name: string, at: Vector3, count: number, color: string?, way: Vector3?)
	if not Low.On then
		Fx.burst(name, at, count, color, way)
	end
end

local function wall(yard: Yard, size: Vector3, at: Vector3, floor: boolean?)
	local part = Instance.new("Part")
	part.Anchored = true
	part.Transparency = 1
	part.CanTouch, part.CanQuery, part.CastShadow = false, floor == true, false
	part.Size = size
	part.CFrame = Layout.at(yard.Index) * CFrame.new(at)
	part.Parent = yard.Folder
	table.insert(yard.Walls, part)
end

local function shell(yard: Yard, slots: number, grow: boolean)
	local level = Layout.level(slots)
	if yard.Level == level then
		return
	end
	yard.Level = level
	if yard.Shell then
		yard.Shell:Destroy()
	end
	for _, part in yard.Walls do
		part:Destroy()
	end
	table.clear(yard.Walls)
	local name = Layout.shell(slots)
	local part = Models.clone(name)
	local home = Layout.at(yard.Index) * Models.offset(name, 1)
	part.CastShadow = false
	part.CFrame = if grow then home - Vector3.new(0, 7, 0) else home
	part.Parent = yard.Folder
	yard.Shell = part
	if grow then
		TweenService:Create(part, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = home }):Play()
	end
	local wide, deep = Layout.Wide / 2, Layout.deep(slots)
	local half, house = Layout.house(slots)
	wall(yard, Vector3.new(wide * 2, 1, deep), Vector3.new(0, Layout.Floor - 0.5, deep / 2), true)
	local deck, spot = Layout.deck(slots)
	wall(yard, deck, spot, true)
	wall(yard, Vector3.new(wide * 2, 12, 1.5), Vector3.new(0, 6, deep - 0.75))
	for _, side in { 1, -1 } do
		wall(yard, Vector3.new(1, 6, deep), Vector3.new((wide - 0.5) * side, 3, deep / 2))
		wall(yard, Vector3.new(wide - 6, 6, 2), Vector3.new((wide + 6) / 2 * side, 3, 0.2))
		wall(yard, Vector3.new(1, 10, house - 1.5), Vector3.new((half - 0.5) * side, 5, deep - 0.75 - house / 2))
	end
end

local function build(index: number): Yard
	local home = Instance.new("Folder")
	home.Name = "Pen" .. index
	home.Parent = folder
	local board = Layout.Board
	local at = Layout.at(index) * CFrame.new(0, board.y, board.z - 0.05)
	local left = Signs.screen(at * CFrame.new(board.x, 0, 0), board.w, board.h, 60, home)
	local right = Signs.screen(at * CFrame.new(-board.x, 0, 0), board.w, board.h, 60, home)
	local plate = Signs.bill(Layout.at(index) * Vector3.new(0, 18.5, 1), 15, 4.6, 230, home, nil, 60)
	local face = Instance.new("ImageLabel")
	face.BackgroundColor3 = Theme.White
	face.Position = UDim2.fromScale(0, 0.05)
	face.Size = UDim2.fromScale(4.1 / 15, 0.9)
	face.ZIndex = 2
	face.Parent = plate
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.24, 0)
	corner.Parent = face
	local edge = Instance.new("UIStroke")
	edge.Color = Theme.Ink
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	edge.Thickness = 0.06
	edge.Parent = face
	local yard: Yard = {
		Index = index, Owner = 0, Slots = 0, Level = 0, Folder = home, Walls = {}, Guests = {}, Rows = {}, Rate = 0, Rest = 0, Coin = math.random() * 3, Cry = 1 + math.random() * 5,
		Pets = Signs.line(left, 0.1, 0.34, Theme.White, 0.04, 0.92),
		Count = Signs.line(left, 0.46, 0.46, Theme.White, 0.04, 0.92),
		Levels = Signs.line(right, 0.1, 0.38, Theme.White, 0.04, 0.92),
		Costs = Signs.line(right, 0.5, 0.42, Theme.Gold, 0.04, 0.92),
		Plate = plate,
		Face = face,
		Names = Signs.line(plate, 0.06, 0.52, Theme.White, 0.3, 0.7),
		Rates = Signs.line(plate, 0.6, 0.36, Theme.Cash, 0.3, 0.7),
	}
	yard.Names.TextXAlignment, yard.Rates.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Left
	shell(yard, Layout.Least, false)
	yards[index] = yard
	return yard
end

local function count(yard: Yard): number
	local sum = 0
	for _, row in yard.Rows do
		sum += if row[2] == Animals.Index[Animals.Secret.Name] then 0 else 1
	end
	return sum
end

local function name(yard: Yard)
	local player = if yard.Owner ~= 0 then Players:GetPlayerByUserId(yard.Owner) else nil
	yard.Plate.Enabled = player ~= nil
	yard.Face.Image = if player then string.format(PRAISE, player.UserId) else ""
	local vip = player ~= nil and player:GetAttribute("Vip") == true
	yard.Names.Text = if not player then "" elseif player == me then "My Pen" elseif vip then "VIP " .. player.DisplayName else player.DisplayName
	yard.Names.TextColor3 = if player == me or vip then Theme.Gold else Theme.White
	yard.Rates.Text = if player then Cards.rate(yard.Rate) else ""
	yard.Pets.Text = if player then "Pets" else "Free Pen"
	yard.Count.Text = if player then count(yard) .. " / " .. yard.Slots else ""
	yard.Count.TextColor3 = if count(yard) >= yard.Slots then Theme.Gold else Theme.White
	yard.Levels.Text = if player then "Level " .. Layout.level(yard.Slots) else ""
	yard.Costs.Text = if player == me then "Max Level" else ""
	yard.Costs.TextColor3 = Theme.Gold
	if yard.Call then
		yard.Call:destroy()
		yard.Call = nil
	end
	local price = if player == me then Layout.price(yard.Slots) else nil
	if price then
		yard.Levels.Text, yard.Costs.Text = "", ""
		local call = PenButton.new(Layout.at(yard.Index) * SIGN, Layout.Board.w, Layout.Board.h, yard.Folder, function()
			if Pen.Raise then
				Pen.Raise()
			end
		end)
		call:say(Layout.level(yard.Slots), price)
		yard.Call = call
	end
end

local function tag(guest: Guest, high: number, parent: Instance): BillboardGui
	local pet = guest.Pet
	local secret = Animals.hidden(pet.Name)
	local gui = Signs.bill(Vector3.zero, if secret then 13 else 6, if secret then 4.4 else 2, if secret then 110 else 40, parent)
	gui.StudsOffsetWorldSpace = Vector3.new(0, high + (if secret then FLOAT + 2.6 else 1.3), 0)
	local top = Signs.line(gui, 0, 0.52, Theme.White)
	top.Text = Catch.title(pet)
	Cards.dye(top, pet)
	local low = Signs.line(gui, 0.52, 0.48, Theme.Cash)
	low.Text = Cards.rate(Catch.income(pet))
	return gui
end

local function size(pet: Catch.Pet): number
	if Animals.hidden(pet.Name) then
		return 1
	end
	local even = Fit.scale(pet.Name, 8.4, 8.2, 7)
	return math.min(even ^ 0.6 * SHOW[pet.Size], Fit.scale(pet.Name, 14.5, 13.5, 10.5))
end
Pen.size = size

local function clear(yard: Yard, at: Vector3, guest: Guest?): number
	local best = if stage and yard.Index == Pen.mine() then (at - stage).Magnitude - 6 else 99
	for _, other: Guest in yard.Guests do
		if other ~= guest then
			best = math.min(best, (at - (other.Goal or other.At)).Magnitude, (at - other.At).Magnitude + 1)
		end
	end
	return best
end

local function pick(yard: Yard, guest: Guest?): Vector3
	local best, room = Vector3.zero, -math.huge
	for _ = 1, 7 do
		local at = Layout.keep(yard.Index, yard.Slots, Layout.spot(yard.Index, yard.Slots, math.random(), math.random()), if guest then guest.Round else 0)
		local free = clear(yard, at, guest)
		if free > room then
			best, room = at, free
		end
		if room > 9 then
			break
		end
	end
	return best
end

local function drop(guest: Guest)
	guest.Beast:free()
	local holder = guest.Tag.Parent
	if holder then
		holder:Destroy()
	end
end

local function fill(yard: Yard)
	local mine = yard.Owner == me.UserId and next(yard.Guests) ~= nil and not Pen.Quiet
	local seen: { [number]: boolean } = {}
	for _, row in yard.Rows do
		local id = row[1]
		if not (yard.Owner == me.UserId and Pen.Hide[id]) then
			seen[id] = true
			local info = Animals.at(row[2])
			if not yard.Guests[id] and info then
				local pet: Catch.Pet = { Id = id, Name = info.Name, Variant = row[3], Size = row[4], Odds = 2 }
				local beast = Beast.new(pet.Name, pet.Variant, yard.Folder, size(pet))
				beast:face("Idle")
				beast.Stroll = true
				local made = { Id = id, Beast = beast, At = pick(yard), Yaw = math.random() * 6.28, Pet = pet, Hop = 0, Rest = math.random() * 4, Act = "Look", Round = math.clamp(beast.Long * 0.42, 1.6, 4.6), Speed = 0, Turn = 0, Span = 0 } :: any
				made.Tag = tag(made, beast.High, yard.Folder)
				yard.Guests[id] = made
				if mine then
					made.Fall = 0
				end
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
	shell(yard, slots, grew)
	name(yard)
	fill(yard)
	if grew then
		local at, wide, deep = Layout.at(index), Layout.Wide / 2, Layout.deep(slots)
		local _, house = Layout.house(slots)
		Fx.burst("Dust", at * Vector3.new(0, 2, deep - house), 22, "ffe7bd")
		Fx.burst("Star", at * Vector3.new(0, 11, 0), 18, "ffe36b")
		for _, side in { 1, -1 } do
			for k = 0, 3 do
				Fx.burst("Dust", at * Vector3.new(wide * side, 0.8, deep * k / 3), 7, "ffe7bd")
			end
			Fx.burst("Star", at * Vector3.new(Layout.Board.x * side, 4, 0), 14, "ffe36b")
		end
		if owner == me.UserId then
			Fx.burst("Confetti", at * Vector3.new(0, 11, 4), 40)
			Audio.play("Build")
			Audio.play("New", 1.12, 0.8)
			Avatar.joy(2.2)
		end
	end
end

local function empty(index: number)
	local yard = yards[index]
	if yard then
		yard.Owner, yard.Slots, yard.Rows, yard.Rate = 0, Layout.Least, {}, 0
		shell(yard, Layout.Least, false)
		name(yard)
		fill(yard)
	end
end

function Pen.mine(): number?
	local index = me:GetAttribute("Pen")
	return if type(index) == "number" then index else nil
end

function Pen.sign(): Vector3?
	local mine = Pen.mine()
	for _, yard in yards do
		if yard.Index == mine and yard.Call then
			return (Layout.at(yard.Index) * SIGN).Position
		end
	end
	return nil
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
		guest.Act, guest.Goal, guest.Rest = "Look", nil, 1.5
	end
end

function Pen.stage(at: Vector3?)
	stage = at
	local index = Pen.mine()
	local yard = if index then yards[index] else nil
	if not yard then
		return
	end
	for _, guest: Guest in yard.Guests do
		if at and (guest.At - at).Magnitude < 9 + guest.Round then
			guest.At = pick(yard, guest)
			guest.Goal, guest.Rest, guest.Act = nil, 3 + math.random() * 3, "Look"
		end
	end
end

local ACTS = { "Look", "Graze", "Graze", "Play", "Look", "Nap", "Stretch", "Shake" }
local LENGTH: { [string]: number } = { Play = 1.7, Stretch = 2.2, Shake = 1.1 }
local function think(yard: Yard, guest: Guest, friend: Vector3?)
	if guest.Goal then
		guest.Goal = nil
		guest.Act = ACTS[math.random(#ACTS)]
		guest.Rest = if guest.Act == "Nap" then 9 + math.random() * 8 else LENGTH[guest.Act] or 2.5 + math.random() * 5
		guest.Span = guest.Rest
	elseif friend and math.random() < 0.45 then
		local away = (guest.At - friend) * FLAT
		guest.Act = "Trot"
		guest.Goal = Layout.keep(yard.Index, yard.Slots, friend + (if away.Magnitude > 0.1 then away.Unit else Vector3.zAxis) * (guest.Round + 3.5), guest.Round)
	else
		guest.Act = "Walk"
		guest.Goal = pick(yard, guest)
	end
	guest.Beast:face(if guest.Act == "Nap" then "Sleep" else "Idle")
end

local function bend(from: number, to: number): number
	return (to - from + math.pi) % (math.pi * 2) - math.pi
end

local function crowd(yard: Yard, guest: Guest, dt: number): boolean
	local stopped = false
	for _, other: Guest in yard.Guests do
		if other ~= guest then
			local gap = (guest.At - other.At) * FLAT
			local over = guest.Round + other.Round - gap.Magnitude
			if over > 0 then
				local side = if gap.Magnitude > 0.05 then gap.Unit else Vector3.new(math.cos(guest.Id), 0, math.sin(guest.Id))
				if guest.Act ~= "Nap" then
					guest.At += side * math.min(over, dt * (if guest.Speed > 0.5 then 2.4 else 0.9))
				end
				local ahead = CFrame.Angles(0, guest.Yaw, 0).LookVector
				stopped = stopped or (over > 0.8 and ahead:Dot(side) < -0.5)
			end
		end
	end
	return stopped
end

-- the secret pet hangs above the other animals and every player sees it stare at them
local function stare(yard: Yard, guest: Guest, eye: Vector3, dt: number)
	local beast = guest.Beast
	guest.Fall = nil
	guest.Rest -= dt
	if guest.Rest < 0 then
		beast:face("Idle")
	end
	guest.At = Layout.keep(yard.Index, yard.Slots, Layout.at(yard.Index) * Vector3.new(0, 0, Layout.deep(yard.Slots) * 0.45), 5)
	local gap = eye - guest.At - Vector3.new(0, beast.Base.Y + FLOAT, 0)
	guest.Yaw += bend(guest.Yaw, math.atan2(-gap.X, -gap.Z)) * (1 - math.exp(-3.5 * dt))
	guest.Hop = math.max(0, guest.Hop - dt)
	beast.Pitch = Util.approach(beast.Pitch, math.clamp(math.atan2(gap.Y, (gap * FLAT).Magnitude), -0.8, 0.5), 4, dt)
	beast.Jump = FLOAT + math.sin(os.clock() * 1.1) * 0.7 + math.sin(math.clamp(guest.Hop / 0.42, 0, 1) * math.pi) * 1.3
	beast:pose(CFrame.new(guest.At) * CFrame.Angles(0, guest.Yaw, 0), 0, 0, 0, dt)
	beast:fade(if stage ~= nil or beast:gap(eye) < 2.5 then 1 else 0, dt)
	guest.Tag.Enabled = beast.Ghost < 0.5
	;(guest.Tag.Parent :: BasePart).CFrame = CFrame.new(guest.At)
end

local function move(yard: Yard, guest: Guest, friend: Vector3?, dt: number)
	local beast = guest.Beast
	guest.Rest -= dt
	if not guest.Goal and guest.Rest < 0 then
		think(yard, guest, friend)
	end
	local want, yaw, look = 0, guest.Yaw, 0
	local goal = guest.Goal
	if goal then
		local gap = (goal - guest.At) * FLAT
		if gap.Magnitude < 0.9 or guest.Rest < -14 then
			think(yard, guest, friend)
		else
			yaw = math.atan2(-gap.X, -gap.Z)
			local off = math.abs(bend(guest.Yaw, yaw))
			local leg = math.clamp(beast.Hip, 1.5, 3.6)
			want = leg * (if guest.Act == "Trot" then TROT else WALK) * math.clamp(1.3 - off * 1.1, 0, 1) * math.clamp(gap.Magnitude / 2.5, 0.35, 1)
			look = math.clamp(bend(guest.Yaw, yaw), -0.6, 0.6)
		end
	elseif friend and guest.Act == "Look" then
		local gap = (friend - guest.At) * FLAT
		if gap.Magnitude > 1 and gap.Magnitude < 16 then
			local side = bend(guest.Yaw, math.atan2(-gap.X, -gap.Z))
			look = math.clamp(side, -0.7, 0.7)
			if math.abs(side) > 1.1 then
				yaw = guest.Yaw + side * 0.5
			end
		end
	end
	if crowd(yard, guest, dt) and goal then
		want = 0
		guest.Rest -= dt * 6
	end
	guest.Speed = Util.toward(guest.Speed, want, dt * 9)
	guest.At = Layout.keep(yard.Index, yard.Slots, guest.At + CFrame.Angles(0, guest.Yaw, 0).LookVector * guest.Speed * dt, guest.Round)
	guest.Turn = Util.approach(guest.Turn, math.clamp(bend(guest.Yaw, yaw) * 3.2, -TURN, TURN), 7, dt)
	guest.Yaw += guest.Turn * dt
	guest.Hop = math.max(0, guest.Hop - dt)
	local lift, pitch, roll = math.sin(math.clamp(guest.Hop / 0.42, 0, 1) * math.pi) * 1.3, 0, 0
	if not goal and LENGTH[guest.Act] and guest.Rest > 0 then
		local k = 1 - guest.Rest / math.max(guest.Span, 0.1)
		local ends = math.clamp(math.min(k, 1 - k) * 6, 0, 1)
		if guest.Act == "Play" then
			local beat = k * 3 % 1
			local air = math.clamp((beat - 0.22) / 0.62, 0, 1)
			lift = math.max(lift, math.sin(air * math.pi) * beast.Hip * 0.55)
			pitch = math.cos(air * math.pi) * 0.17 * ends * (if air > 0 and air < 1 then 1 else 0)
		elseif guest.Act == "Stretch" then
			pitch = -0.2 * ends
		else
			roll = math.sin(k * 44) * 0.13 * ends
		end
	end
	local fall = guest.Fall
	if fall then
		local late = (guest.Id % 5) * 0.09
		local k = math.clamp((fall - late) / 0.42, 0, 1)
		lift = (1 - k * k) * 15
		guest.Fall = fall + dt
		if k >= 1 then
			guest.Fall = nil
			guest.Hop = 0.42
			puff("Dust", guest.At + Vector3.new(0, 0.6, 0), 9, "ffe7bd")
			puff("Star", guest.At + Vector3.new(0, beast.High * 0.6, 0), 10, "ffe36b")
			Audio.at("Land", guest.At, 90, 1.1, 0.5)
		end
	end
	beast.Jump = lift
	beast.Pitch = Util.approach(beast.Pitch, pitch, 16, dt)
	beast.Roll = roll
	beast.Nod = Util.approach(beast.Nod, if guest.Act == "Graze" and not goal then 1 else 0, 5, dt)
	beast.Look = Util.approach(beast.Look, look, 5, dt)
	beast:pose(CFrame.new(guest.At) * CFrame.Angles(0, guest.Yaw, 0), math.max(guest.Speed, math.abs(guest.Turn) * beast.Long * 0.3), 0, 0, dt)
	local holder = guest.Tag.Parent :: BasePart
	if (holder.CFrame.Position - guest.At).Magnitude > 0.05 then
		holder.CFrame = CFrame.new(guest.At)
	end
end

local function call(yard: Yard, eye: Vector3)
	local near: Guest?, gap = nil, 90
	for _, guest: Guest in yard.Guests do
		local away = (guest.At - eye).Magnitude * (0.6 + math.random() * 0.8)
		if guest.Act ~= "Nap" and away < gap then
			near, gap = guest, away
		end
	end
	if near then
		near.Hop = 0.42
		Audio.call(near.Beast.Name, near.At + Vector3.new(0, 3, 0), 70, HUSH, 1.04)
	end
end

local function under(x: number, y: number): Guest?
	local ray = (Workspace.CurrentCamera :: Camera):ScreenPointToRay(x, y)
	local pick: Guest?, near = nil, 1
	for _, yard in yards do
		for _, guest: Guest in yard.Guests do
			local beast = guest.Beast
			local to = (if beast.Info.Hidden then beast.Core.Position else guest.At + Vector3.new(0, beast.High * 0.5, 0)) - ray.Origin
			local along = to:Dot(ray.Direction)
			local miss = (to - ray.Direction * along).Magnitude / math.max(beast.High * 0.6, beast.Long * 0.45, along * 0.035)
			if along > 0 and along < TAP and miss < near then
				pick, near = guest, miss
			end
		end
	end
	return pick
end

function Pen.pat(x: number, y: number): boolean
	local guest = under(x, y)
	local now = os.clock()
	if not guest or guest.Fall or now < (guest.Calm or 0) then
		return false
	end
	local beast = guest.Beast
	local top = guest.At + Vector3.new(0, beast.Tall + 0.6, 0)
	if beast.Info.Hidden then
		guest.Calm, guest.Rest, guest.Hop = now + 1.6, 1.3, 0.42
		beast:face("Mad")
		Audio.call(beast.Name, top, 90, 0.7)
		return true
	end
	local pats = (guest.Pats or guest.Id) + 1
	guest.Calm, guest.Pats, guest.Goal = now + 0.45, pats, nil
	local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position - guest.At
	local loud, pitch = 0.7, 1.06
	if guest.Act == "Nap" then
		guest.Act, guest.Rest, guest.Span = "Shake", LENGTH.Shake, LENGTH.Shake
		beast:face("Mad")
		puff("Steam", top, 7)
		pitch = 0.86
	elseif pats % 5 == 0 then
		guest.Act, guest.Rest, guest.Span = "Shake", LENGTH.Shake, LENGTH.Shake
		puff("Steam", (beast.Core * CFrame.new(0, 0.5, -beast.Long * 0.5)).Position, 9, nil, CFrame.Angles(0, guest.Yaw, 0).LookVector)
		pitch = 1.35
	elseif pats % 3 == 0 then
		guest.Act, guest.Rest, guest.Span = "Play", LENGTH.Play, LENGTH.Play
		puff("Star", top, 9, "ffe36b")
	else
		guest.Act, guest.Rest, guest.Hop = "Look", 1.6, 0.42
		guest.Yaw += math.clamp(bend(guest.Yaw, math.atan2(-eye.X, -eye.Z)), -0.9, 0.9)
	end
	if beast.Mood ~= "Mad" then
		beast:face("Idle")
		puff("Heart", top, 5)
	end
	beast:roar()
	Audio.call(beast.Name, top, 90, loud, pitch)
	return true
end

function Pen.step(dt: number)
	turn += 1
	local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
	local character = me.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mine = Pen.mine()
	for index, yard in yards do
		yard.Rest += dt
		local far = (Layout.at(index) * Vector3.new(0, 0, 14) - eye).Magnitude
		local every = if index == mine and far < 190 then 1 elseif far < NEAR then (if Low.On then 2 else 1) elseif far < MIDDLE then (if Low.On then 4 else 2) else (if Low.On then 12 else 6)
		if (turn + index) % every == 0 then
			local rest = math.min(yard.Rest, 0.4)
			yard.Rest = 0
			local friend = if root and index == mine and not Pen.Quiet and Layout.inside(index, yard.Slots, root.CFrame.Position) then root.CFrame.Position * FLAT else nil
			for _, guest: Guest in yard.Guests do
				if guest.Beast.Info.Hidden then
					stare(yard, guest, eye, rest)
				else
					move(yard, guest, friend, rest)
				end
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
				local top = guest.At + Vector3.new(0, guest.Beast.Tall + 1, 0)
				if guest.Act == "Nap" then
					puff("Sleep", top, 1)
				else
					puff("Coin", top, 3)
				end
			end
		end
		if far < 60 and next(yard.Guests) and not Pen.Quiet then
			yard.Cry -= dt
			if yard.Cry < 0 then
				yard.Cry = 4 + math.random() * 6
				call(yard, eye)
			end
		end
	end
end

function Pen.next(coins: number)
	local index = Pen.mine()
	local yard = if index then yards[index] else nil
	local price = if yard then Layout.price(yard.Slots) else nil
	if yard and yard.Call and price then
		yard.Call:rich(coins >= price)
	end
end

function Pen.slots(index: number): number
	return if yards[index] then yards[index].Slots else Layout.Least
end

function Pen.start()
	for index = 1, Layout.Count do
		build(index)
		name(yards[index])
	end
	Net.on("Pen", show)
	local from: Vector3?, at = nil, 0
	local function press(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
	end
	UserInputService.InputBegan:Connect(function(input, used)
		if press(input) then
			from, at = if used then nil else input.Position, os.clock()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local first = from
		if first and press(input) then
			from = nil
			if not Pen.Quiet and not me:GetAttribute("Running") and os.clock() - at < QUICK and (input.Position - first).Magnitude < SLIP then
				Pen.pat(input.Position.X, input.Position.Y)
			end
		end
	end)
	Net.on("PenGone", empty)
end

return Pen
