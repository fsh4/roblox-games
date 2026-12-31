--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Intro = require(Shared.Intro)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Audio = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)
local Cards = require(script.Parent.Cards)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Shine = require(script.Parent.Shine)
local Theme = require(script.Parent.Theme)

export type Row = { At: number?, Line: string, Title: string, Icon: string, Color: string, Tag: string?, Foot: string?, Pet: Catch.Pet?, Sound: string?, Rank: number?, Key: string? }

local Banner = { Under = false, Held = {} :: { [string]: boolean }, Moved = nil :: (() -> ())? }
local WIDE, HIGH, ART = 700, 124, 176
local PATIENCE, MOST, OLD = 20, 3, 75
local HIDE = UDim2.new(0.5, 0, 0, -250)
local NIGHT = Color3.new(0, 0, 0)

local root = Kit.group("News", Vector2.new(0.5, 0), HIDE, WIDE, HIGH, "Hud", Kit.Top)
root.ZIndex = 39
local base = Kit.card(root, Theme.White, 24, 6, { Size = UDim2.fromScale(1, 1) })
local face = Kit.card(base, Theme.White, 24, 0, { Size = UDim2.new(1, 0, 1, -10), ClipsDescendants = true })
local wash = Kit.fade(face, Theme.White, Theme.White)
Kit.round(Kit.studs(face, 40, 0.7, 1), 24)
local rays = Kit.art(root, "Rays", ART * 1.15, UDim2.fromOffset(62, 52), Theme.White, 0.35, 5)
Shine.spin(rays, 0)
local art = Kit.icon(root, "Clover", ART, UDim2.fromOffset(62, 50), nil, 6)
local line = Kit.text(root, { Text = "", Size = 36, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(156, 13), Box = UDim2.new(1, -176, 0, 38), Z = 6 })
local title = Kit.text(root, { Text = "", Size = 54, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(156, 44), Box = UDim2.new(1, -176, 0, 58), Z = 6 })
local tag = Kit.card(root, Theme.White, 14, 4, { Name = "Tag", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, -32), Size = UDim2.fromOffset(150, 46), Rotation = 2, ZIndex = 7 })
local place = Kit.text(tag, { Text = "", Size = 32, Z = 8 })
local foot = Kit.text(root, { Text = "", Size = 34, Color = Theme.Gold, X = Enum.TextXAlignment.Right, At = UDim2.new(1, -330, 1, -8), Box = UDim2.fromOffset(314, 38), Z = 7 })

local queue: { Row } = {}
local busy = false

local function paint(color: Color3)
	wash.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, color:Lerp(Theme.White, 0.38)),
		ColorSequenceKeypoint.new(0.48, color:Lerp(Theme.White, 0.12)),
		ColorSequenceKeypoint.new(0.5, color),
		ColorSequenceKeypoint.new(1, color:Lerp(NIGHT, 0.12)),
	})
	base.BackgroundColor3 = color:Lerp(NIGHT, 0.45)
	tag.BackgroundColor3 = color:Lerp(NIGHT, 0.5)
	rays.ImageColor3 = color:Lerp(Theme.White, 0.6)
end

local function fill(row: Row)
	local color = Util.hex(row.Color)
	paint(color)
	Icons.set(art, row.Icon)
	line.Text = row.Line
	line.TextSize = math.min(36, 900 / math.max(#row.Line, 1))
	title.Text = row.Title
	title.TextSize = math.min(54, 860 / math.max(#row.Title, 1))
	local dye = title:FindFirstChildOfClass("UIGradient")
	if dye then
		dye:Destroy()
	end
	title.TextColor3 = Theme.White
	if row.Pet then
		Cards.dye(title, row.Pet)
	end
	tag.Visible = row.Tag ~= nil
	place.Text = row.Tag or ""
	tag.Size = UDim2.fromOffset(34 + #place.Text * 19, 46)
	foot.Text = row.Foot or ""
end

local function move(on: boolean)
	Banner.Under = on
	local fn = Banner.Moved
	if fn then
		fn()
	end
end

local function run()
	if busy then
		return
	end
	busy = true
	while #queue > 0 do
		local since = os.clock()
		while Store.Running or (Modal.Current and os.clock() - since < PATIENCE) do
			if Store.Running then
				since = os.clock()
			end
			task.wait(0.25)
		end
		local row = table.remove(queue, 1) :: Row
		if os.clock() - (row.At or 0) > OLD then
			continue
		end
		fill(row)
		Audio.play(row.Sound or "Lucky", 1, 0.6)
		move(true)
		Kit.tween(root, 0.35, { Position = UDim2.new(0.5, 0, 0, (if Kit.Phone then 70 else 132) + (if Players.LocalPlayer:GetAttribute("Training") ~= nil then 190 * Kit.size("Hud") else 0)) }, Enum.EasingStyle.Back)
		Kit.pop(art, 0.3, 0.5)
		if row.Tag then
			Kit.pop(tag, 0.4, 0.45)
		end
		task.wait(if #queue > 0 then 2.6 else 3.6)
		Kit.tween(root, 0.22, { Position = HIDE }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		move(false)
		task.wait(0.35)
	end
	busy = false
end

function Banner.hold(name: string, on: boolean)
	if Banner.Held[name] ~= (if on then true else nil) then
		Banner.Held[name] = if on then true else nil :: any
		if Banner.Moved then
			Banner.Moved()
		end
	end
end

function Banner.low(): boolean
	return Banner.Under or next(Banner.Held) ~= nil
end

function Banner.show(row: Row)
	if Banner.Held.Race then
		return
	end
	if Store.Profile and not Intro.on(Store.Profile, row.Key or "Events") then
		return
	end
	if #queue >= MOST then
		local low, spot = row.Rank or 0, nil :: number?
		for index, other in queue do
			if (other.Rank or 0) < low then
				low, spot = other.Rank or 0, index
			end
		end
		if not spot then
			return
		end
		table.remove(queue, spot)
	end
	row.At = os.clock()
	table.insert(queue, row)
	task.spawn(run)
end

function Banner.home(name: string): Worlds.World
	local info = Animals.ByName[name]
	for _, world in Worlds.List do
		if world.Name == info.World then
			return world
		end
	end
	return Worlds.List[1]
end

function Banner.caught(name: string, pet: Catch.Pet, text: string)
	local world = Banner.home(pet.Name)
	Banner.show({
		Line = string.sub(name, 1, 18) .. text, Title = Catch.title(pet), Icon = Icons.animal(pet.Name, pet.Variant), Color = world.Color,
		Tag = world.Show, Foot = Cards.odds(pet.Odds), Pet = pet, Rank = pet.Odds,
	})
end

table.insert(Modal.Watch, function(on: boolean)
	if on and Banner.Under then
		Kit.tween(root, 0.12, { Position = HIDE })
	end
end)

return Banner
