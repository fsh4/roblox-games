--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Curio = require(Shared.Curio)
local Util = require(Shared.Util)
local Cards = require(script.Parent.Cards)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local Audio = require(script.Parent.Parent.Sound)

local Reel = { Room = 164 }

local TILE, GAP, WIDE, HIGH = 132, 8, 692, 150
local STEP = TILE + GAP
local COUNT = 7
local FAST, FREE, SLOW, REST, HOLD = 15, 0.4, 1.55, 0.16, 0.34
type Tile = { Root: Frame, Back: UIGradient, Icon: ImageLabel, Name: TextLabel, Odds: TextLabel, Index: number }
type Spin = { Kind: string, Rows: { Curio.Row }, Animal: string, Variant: number, Pos: number, T: number, State: string, From: number, Far: number, Goal: number, Value: number, Order: { [number]: number }, Done: () -> (), Tick: number }

local group = Kit.group("Reel", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 0), WIDE, HIGH)
group.Visible = false
local frame = Kit.card(group, Theme.Ink, 22, 7, { Name = "Frame", Size = UDim2.fromScale(1, 1), ClipsDescendants = false, ZIndex = 2 })
local window = Kit.new("Frame", { Name = "Window", Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -14), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3, Parent = frame })
local tiles: { Tile } = {}
for index = 1, COUNT do
	local root = Kit.card(window, Theme.White, 14, 0, { Name = "Tile", Size = UDim2.new(0, TILE, 1, 0), AnchorPoint = Vector2.new(0.5, 0), ZIndex = 3 })
	local back = Kit.fade(root, Theme.White, Color3.fromHex("9aa0b8"))
	Kit.round(Kit.studs(root, 34, 0.78, 3), 14)
	local icon = Kit.icon(root, "Pig:N", 90, UDim2.new(0.5, 0, 0, 46), nil, 5)
	local name = Kit.text(root, { Text = "", Size = 31, At = UDim2.new(0, -8, 0, 78), Box = UDim2.new(1, 16, 0, 34), Z = 6 })
	local odds = Kit.text(root, { Text = "", Size = 22, At = UDim2.new(0, 0, 0, 108), Box = UDim2.new(1, 0, 0, 24), Z = 6, Line = 3 })
	tiles[index] = { Root = root, Back = back, Icon = icon, Name = name, Odds = odds, Index = -1e6 }
end
local mark = Kit.new("Frame", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(TILE + 6, HIGH + 12), BackgroundTransparency = 1, ZIndex = 9, Parent = group })
Kit.round(mark, 20)
local rim = Kit.stroke(mark, 8, Theme.Gold, true)
local mine = Kit.text(group, { Text = "", Size = 38, Color = Theme.Clover, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(18, HIGH - 14), Box = UDim2.fromOffset(240, 42), Z = 10 })
local pet = Kit.text(group, { Text = "", Size = 34, X = Enum.TextXAlignment.Right, At = UDim2.new(1, -378, 0, HIGH - 13), Box = UDim2.fromOffset(360, 42), Z = 10 })
local light = Kit.new("Frame", { Name = "Light", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.White, BackgroundTransparency = 1, ZIndex = 8, Parent = mark })
Kit.round(light, 18)

local spin: Spin? = nil
local rng = Random.new()

local function chance(s: Spin, value: number): string
	for _, row in s.Rows do
		if row.Value == value then
			local share = row.Odds * 100
			return string.format(if share < 1 then "%.2g%%" elseif share < 10 or share > 99 then "%.1f%%" else "%.0f%%", share)
		end
	end
	return ""
end

local function other(s: Spin): number
	local sum = 1 - s.Rows[1].Odds
	if rng:NextNumber() >= sum then
		return s.Rows[1].Value
	end
	local dice = rng:NextNumber() * sum
	for index = 2, #s.Rows do
		dice -= s.Rows[index].Odds
		if dice <= 0 then
			return s.Rows[index].Value
		end
	end
	return s.Rows[2].Value
end

local function dress(tile: Tile, s: Spin, value: number)
	local name, color = Curio.name(s.Kind, value)
	tile.Root.BackgroundColor3 = Util.hex(color)
	tile.Name.Text = name
	tile.Odds.Text = chance(s, value)
	local size = if s.Kind == "Size" then 58 + value * 13 else 100
	tile.Icon.Size = UDim2.fromOffset(size, size)
	Icons.set(tile.Icon, Icons.animal(s.Animal, if s.Kind == "Size" then s.Variant else value))
end

local function valueAt(s: Spin, index: number): number
	local found = s.Order[index]
	if not found then
		found = other(s)
		s.Order[index] = found :: number
	end
	return found :: number
end

local function draw(s: Spin)
	local base = math.floor(s.Pos)
	for slot = 0, COUNT - 1 do
		local index = base - COUNT // 2 + slot
		local tile = tiles[index % COUNT + 1]
		if tile.Index ~= index then
			tile.Index = index
			dress(tile, s, valueAt(s, index))
		end
		tile.Root.Position = UDim2.new(0.5, (index - s.Pos) * STEP, 0, 0)
	end
end

function Reel.spin(kind: string, animal: string, variant: number, rows: { Curio.Row }, luck: number)
	spin = { Kind = kind, Rows = rows, Animal = animal, Variant = variant, Pos = 0, T = 0, State = "Free", From = 0, Far = 0, Goal = 0, Value = 0, Order = {}, Done = function() end, Tick = 0 }
	for _, tile in tiles do
		tile.Index = -1e6
	end
	rim.Color = Theme.Gold
	light.BackgroundTransparency = 1
	mine.Text = "Luck x" .. string.format(if luck < 10 then "%.1f" else "%.0f", luck)
	mine.Visible = luck > 1.04
	local charm, rank = Curio.charm(animal), Cards.rank(animal)
	pet.Text = rank.Name .. " pet x" .. string.format("%.3g", charm)
	pet.TextColor3 = Util.hex(rank.Top)
	pet.Visible = charm > 1
	mark.Size = UDim2.fromOffset(TILE + 6, HIGH + 12)
	group.Position = UDim2.new(0.5, 0, 0, 6 + 156 * Kit.size("Hud"))
	group.Visible = true
	Kit.pop(group, 0.4, 0.22)
	draw(spin :: Spin)
end

function Reel.answer(value: number, done: () -> ())
	local s = spin
	if not s then
		done()
		return
	end
	s.Value, s.Done = value, done
end

function Reel.hide()
	spin = nil
	group.Visible = false
end

function Reel.busy(): boolean
	return spin ~= nil
end

function Reel.step(dt: number)
	local s = spin
	if not s then
		return
	end
	s.T += dt
	if s.State == "Free" then
		s.Pos += FAST * dt
		if s.Value > 0 and s.T >= FREE then
			s.From = s.Pos
			s.Goal = math.floor(s.Pos) + 8
			s.Far = s.Goal + rng:NextNumber(-0.36, 0.36) - s.Pos
			s.Order[s.Goal] = s.Value
			s.State, s.T = "Slow", 0
		end
	elseif s.State == "Slow" then
		local time = math.min(3 * s.Far / FAST, SLOW)
		local k = math.min(s.T / time, 1)
		s.Pos = s.From + s.Far * (1 - (1 - k) ^ 3)
		if k >= 1 then
			s.State, s.T, s.From, s.Far = "Rest", 0, s.Pos, s.Goal - s.Pos
		end
	elseif s.State == "Rest" then
		local k = math.min(s.T / REST, 1)
		s.Pos = s.From + s.Far * k * (2 - k)
		if k >= 1 then
			local _, color = Curio.name(s.Kind, s.Value)
			s.State, s.T = "Hold", 0
			rim.Color = Util.hex(color)
			light.BackgroundTransparency = 0.25
			Kit.tween(light, 0.3, { BackgroundTransparency = 1 })
			Kit.pop(mark, 1.25, 0.26)
			s.Done()
			if spin ~= s then
				return
			end
		end
	elseif s.T > HOLD then
		Reel.hide()
		return
	end
	draw(s)
	local beat = math.floor(s.Pos + 0.5)
	if beat ~= s.Tick then
		s.Tick = beat
		Audio.play("Reel", if s.State == "Free" then 1 else 1 + 0.3 * math.min(s.T / SLOW, 1), if s.State == "Free" then 0.6 else 1)
	end
end

return Reel
