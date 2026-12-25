--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rebirth = require(Shared.Rebirth)
local Rift = require(Shared.Rift)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Store = require(script.Parent.Parent.Store)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Crystals = {}
local GAP, SIZE = 54, 31
local LIT, DIM = Util.hex("6ffbea"), Util.hex("2b3560")

local row = Kit.group("Crystals", Vector2.zero, UDim2.new(0, 14, 0, if Kit.Phone then 62 else 66), 560, 128)
row.Visible = false
local gems: { Frame } = {}
for index = 1, Rift.Need do
	local gem = Kit.card(row, DIM, 6, 5, { Name = "Gem" .. index, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(32 + (index - 1) * GAP, 42), Size = UDim2.fromOffset(SIZE, SIZE), Rotation = 45, ZIndex = 3 })
	Kit.fade(gem, Theme.White, Color3.fromHex("a9b6ff"))
	gems[index] = gem
end
local face = Kit.icon(row, "OpalPanther:N", 116, UDim2.fromOffset(346, 38), nil, 4)
local clock = Kit.text(row, { Text = "", Size = 42, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(406, 18), Box = UDim2.fromOffset(140, 48), Z = 5 })
local tip = Kit.text(row, { Text = Rift.Need .. " perfect leaps call it", Size = 34, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(12, 80), Box = UDim2.fromOffset(500, 42), Z = 5 })

local lit, phase, left = -1, 0, -1
local card = Kit.group("Shut", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.36), 780, 190)
card.Visible = false
local plate = Kit.card(card, Theme.Ink, 24, 7, { Size = UDim2.fromScale(1, 1) })
Kit.round(Kit.studs(plate, 44, 0.88, 1), 24)
Kit.icon(plate, "Lock", 150, UDim2.fromOffset(92, 92), nil, 4)
local title = Kit.text(plate, { Text = "", Size = 60, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(176, 30), Box = UDim2.fromOffset(588, 64), Z = 4 })
local line = Kit.text(plate, { Text = "", Size = 44, Color = Theme.Gold, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(176, 102), Box = UDim2.fromOffset(588, 48), Z = 4 })

function Crystals.set(count: number)
	if count == lit then
		return
	end
	for index, gem in gems do
		gem.BackgroundColor3 = if index <= count then LIT else DIM
	end
	if count > 0 and count > lit then
		Kit.pop(gems[count], 1.7, 0.25)
	end
	lit = count
end

function Crystals.live(sim: any, shown: boolean)
	local on = shown and sim.Phase ~= "Over" and Rift.inside(sim.S)
	if on ~= row.Visible then
		row.Visible = on
		if on then
			Kit.pop(row, 0.5)
		end
	end
	if not on then
		return
	end
	Crystals.set(sim.Lit)
	tip.Visible = Store.Profile ~= nil and (Store.Profile.Calls or 0) < 2
	local now, rest = Rift.phase(Workspace:GetServerTimeNow())
	if now ~= phase then
		phase = now
		local item = Rift.Phases[now]
		Icons.set(face, Icons.animal(item.Pet, 1))
		clock.TextColor3 = Util.hex(item.Color)
		Kit.pop(face, 1.5, 0.35)
	end
	local sec = math.ceil(rest)
	if sec ~= left then
		left = sec
		clock.Text = string.format("%d:%02d", sec // 60, sec % 60)
	end
end

function Crystals.need(world: number, count: number): string
	return "Needs Rebirth " .. (Rebirth.lock(world, count, 0) or Worlds.List[world].Rebirth or 1)
end

function Crystals.shut(world: number, count: number)
	title.Text = Worlds.List[world].Show
	line.Text = Crystals.need(world, count) .. ", you have " .. count
	card.Visible = true
	Kit.pop(card, 0.5, 0.3)
	task.delay(2.1, function()
		card.Visible = false
	end)
end

function Crystals.hide()
	row.Visible = false
	card.Visible = false
end

return Crystals
