--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Cards = require(script.Parent.Cards)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)

local Toast = {}
local HIDE = UDim2.new(0.5, 0, 0, -170)
local PATIENCE = 20

local box = Kit.group("Toast", Vector2.new(0.5, 0), HIDE, 900, 84, "Hud", Kit.Top)
box.ZIndex = 40
local card = Kit.card(box, Theme.Deep, 34, 6, { Size = UDim2.new(0, 0, 1, 0), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), AutomaticSize = Enum.AutomaticSize.X })
Kit.pad(card, 34, 0, 34, 0)
local label = Kit.text(card, { Text = "", Size = 42, Box = UDim2.new(0, 0, 1, 0) })
label.AutomaticSize = Enum.AutomaticSize.X
local at = 0
local under = false
local shown = false

local function place(): UDim2
	return UDim2.new(0.5, 0, 0, (if Kit.Phone then 62 else 130) + if under then 172 else 0)
end

function Toast.say(text: string, bad: boolean?)
	at += 1
	local mine = at
	shown = true
	label.Text = text
	label.TextColor3 = if bad then Theme.Bad else Theme.White
	Kit.tween(box, 0.25, { Position = place() }, Enum.EasingStyle.Back)
	task.delay(2.4, function()
		if at == mine then
			shown = false
			Kit.tween(box, 0.18, { Position = HIDE })
		end
	end)
end

local wide = Kit.group("News", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, -260), 860, 150, "Hud", Kit.Top)
wide.ZIndex = 39
local paint = Theme.Paint.Lime
local base = Kit.card(wide, paint.Lip, 38, 7, { Size = UDim2.fromScale(1, 1) })
local face = Kit.card(base, Theme.White, 38, 0, { Size = UDim2.new(1, 0, 1, -10) })
Kit.fade(face, paint.Top, paint.Face, 0.46)
Kit.sheen(face, 38, 2)
Kit.icon(wide, "Clover", 150, UDim2.fromOffset(20, 66), nil, 6).Rotation = -10
local animal = Kit.icon(wide, "Clover", 190, UDim2.new(1, -40, 0, 56), nil, 6)
local who = Kit.text(wide, { Text = "", Size = 36, At = UDim2.fromOffset(104, 16), Box = UDim2.new(1, -260, 0, 40), Z = 6 })
local what = Kit.text(wide, { Text = "", Size = 48, At = UDim2.fromOffset(104, 54), Box = UDim2.new(1, -260, 0, 48), Z = 6 })
local odds = Kit.text(wide, { Text = "", Size = 34, Color = Theme.Gold, At = UDim2.fromOffset(104, 100), Box = UDim2.new(1, -260, 0, 36), Z = 6 })

local queue: { { any } } = {}
local busy = false

local function run()
	if busy then
		return
	end
	busy = true
	while #queue > 0 do
		local since = os.clock()
		while Modal.Current and os.clock() - since < PATIENCE do
			task.wait(0.25)
		end
		local row = table.remove(queue, 1) :: { any }
		local pet = row[2]
		who.Text = string.upper(row[1]) .. " CAUGHT A"
		local title = string.upper(Catch.title(pet))
		what.Text = title
		what.TextSize = math.min(48, 930 / #title)
		Cards.dye(what, pet)
		odds.Text = Cards.odds(pet.Odds)
		Icons.set(animal, Icons.animal(pet.Name, pet.Variant))
		Audio.play("Lucky", 1, 0.6)
		under = true
		if shown then
			Kit.tween(box, 0.25, { Position = place() })
		end
		Kit.tween(wide, 0.35, { Position = UDim2.new(0.5, 0, 0, if Kit.Phone then 60 else 128) }, Enum.EasingStyle.Back)
		task.wait(3.6)
		Kit.tween(wide, 0.22, { Position = UDim2.new(0.5, 0, 0, -260) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		under = false
		task.wait(0.4)
	end
	busy = false
end

function Toast.news(name: string, pet: Catch.Pet)
	if #queue < 3 then
		table.insert(queue, { name, pet })
		task.spawn(run)
	end
end

function Toast.start()
	Net.on("Toast", Toast.say)
	Net.on("News", Toast.news)
end

return Toast
