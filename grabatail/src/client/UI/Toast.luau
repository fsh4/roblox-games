--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Audio = require(script.Parent.Parent.Sound)
local Chat = require(script.Parent.Parent.Chat)
local Net = require(script.Parent.Parent.Net)
local Cards = require(script.Parent.Cards)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)

local Toast = {}
local HIDE = UDim2.new(0.5, 0, 0, -170)
local LOW = UDim2.new(0.5, 0, 1, 130)
local PATIENCE = 20
local FAR = 1000000

local box = Kit.group("Toast", Vector2.new(0.5, 0), HIDE, 900, 84, "Hud", Kit.Top)
box.ZIndex = 40
local label = Kit.text(box, { Text = "", Size = 62 })
local at = 0
local under = false
local shown = false
local low = false

local function place(): UDim2
	if low then
		return UDim2.new(0.5, 0, 1, if Kit.Phone then -46 else -118)
	end
	return UDim2.new(0.5, 0, 0, (if Kit.Phone then 60 else 128) + if under then 176 * Kit.size("Hud") else 0)
end

function Toast.up(): boolean
	return shown
end

function Toast.say(text: string, bad: boolean?)
	at += 1
	local mine = at
	if not shown then
		low = Modal.Current ~= nil
		box.Position = if low then LOW else HIDE
	end
	shown = true
	label.Text = text
	label.TextColor3 = if bad then Theme.Bad else Theme.White
	Kit.tween(box, 0.25, { Position = place() }, Enum.EasingStyle.Back)
	task.delay(2.4, function()
		if at == mine then
			shown = false
			Kit.tween(box, 0.18, { Position = if low then LOW else HIDE })
		end
	end)
end

table.insert(Modal.Watch, function(on: boolean)
	if on and shown and not low then
		low = true
		box.Position = LOW
		Kit.tween(box, 0.25, { Position = place() }, Enum.EasingStyle.Back)
	end
end)

local wide = Kit.group("News", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, -260), 860, 150, "Hud", Kit.Top)
wide.ZIndex = 39
local paint = Theme.Paint.Lime
local base = Kit.card(wide, paint.Lip, 22, 6, { Size = UDim2.fromScale(1, 1) })
local face = Kit.card(base, Theme.White, 22, 0, { Size = UDim2.new(1, 0, 1, -9) })
Kit.fade(face, paint.Top, paint.Face)
Kit.round(Kit.studs(face, 40, 0.72, 1), 22)
Kit.icon(wide, "Clover", 158, UDim2.fromOffset(18, 66), nil, 6).Rotation = -10
local animal = Kit.icon(wide, "Clover", 200, UDim2.new(1, -40, 0, 56), nil, 6)
local who = Kit.text(wide, { Text = "", Size = 40, At = UDim2.fromOffset(104, 12), Box = UDim2.new(1, -260, 0, 42), Z = 6 })
local what = Kit.text(wide, { Text = "", Size = 56, At = UDim2.fromOffset(104, 50), Box = UDim2.new(1, -260, 0, 56), Z = 6 })
local odds = Kit.text(wide, { Text = "", Size = 40, Color = Theme.Gold, At = UDim2.fromOffset(104, 100), Box = UDim2.new(1, -260, 0, 40), Z = 6 })

local queue: { { any } } = {}
local busy = false
table.insert(Modal.Watch, function(on: boolean)
	if on and under then
		Kit.tween(wide, 0.12, { Position = UDim2.new(0.5, 0, 0, -260) })
	end
end)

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
		who.Text = row[1] .. row[3]
		local title = Catch.title(pet)
		what.Text = title
		what.TextSize = math.min(56, 1040 / #title)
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

local function banner(name: string, pet: Catch.Pet, line: string)
	if #queue < 3 then
		table.insert(queue, { name, pet, line })
		task.spawn(run)
	end
end

function Toast.news(name: string, pet: Catch.Pet)
	Chat.catch(name, pet, false)
	banner(name, pet, " caught a")
end

function Toast.world(name: string, pet: Catch.Pet)
	Chat.catch(name, pet, true)
	if pet.Odds >= FAR then
		banner(name, pet, " far away caught a")
	end
end

local speech = Kit.group("Speech", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, -300), 1100, 170, "Hud", Kit.Top)
speech.ZIndex = 41
local sheet = Kit.card(speech, Theme.White, 24, 6, { Size = UDim2.fromScale(1, 1) })
Kit.fade(sheet, Theme.Paint.Yellow.Top, Theme.Paint.Yellow.Face)
Kit.round(Kit.studs(sheet, 40, 0.76, 1), 24)
Kit.icon(speech, "Crown", 170, UDim2.fromOffset(20, 74), nil, 6).Rotation = -12
local said = Kit.text(speech, { Text = "", Size = 52, Wrap = true, At = UDim2.fromOffset(112, 14), Box = UDim2.new(1, -140, 1, -28), Z = 6 })
local spoke = 0

function Toast.speak(text: string)
	spoke += 1
	local mine = spoke
	said.Text = text
	said.TextSize = if #text > 90 then 38 elseif #text > 50 then 46 else 56
	Audio.play("Bell")
	Kit.tween(speech, 0.35, { Position = UDim2.new(0.5, 0, 0, if Kit.Phone then 60 else 128) }, Enum.EasingStyle.Back)
	task.delay(7, function()
		if spoke == mine then
			Kit.tween(speech, 0.22, { Position = UDim2.new(0.5, 0, 0, -300) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
end

function Toast.start()
	Chat.start()
	Net.on("Say", Toast.speak)
	Net.on("Toast", Toast.say)
	Net.on("News", Toast.news)
	Net.on("World", Toast.world)
end

return Toast
