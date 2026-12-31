--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Audio = require(script.Parent.Parent.Sound)
local Chat = require(script.Parent.Parent.Chat)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Banner = require(script.Parent.Banner)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Reveal = require(script.Parent.Reveal)
local Theme = require(script.Parent.Theme)

local Toast = {}
local HIDE = UDim2.new(0.5, 0, 0, -170)
local LOW = UDim2.new(0.5, 0, 1, 130)
local FAR = 1000000
local KEEP = 3

local box = Kit.group("Toast", Vector2.new(0.5, 0), HIDE, 900, 84, "Hud", Kit.Top)
box.ZIndex = 40
local back = Kit.card(box, Theme.Ink, 24, 0, { Name = "Back", BackgroundTransparency = 0.3, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false })
local label = Kit.text(box, { Text = "", Size = 62, Z = 5 })
local at = 0
local shown = false
local low = false

local function place(): UDim2
	if low then
		return UDim2.new(0.5, 0, 1, if Kit.Phone then -46 else -118)
	end
	return UDim2.new(0.5, 0, 0, (if Kit.Phone then 60 else 128) + (if Banner.low() then 156 * Kit.size("Hud") else 0) + (if Players.LocalPlayer:GetAttribute("Training") ~= nil then 190 * Kit.size("Hud") else 0))
end

function Toast.up(): boolean
	return shown
end

local held: { { Text: string, Bad: boolean? } } = {}
local function later(text: string, bad: boolean?)
	table.insert(held, { Text = text, Bad = bad })
	if #held > 1 then
		if #held > KEEP then
			table.remove(held, 1)
		end
		return
	end
	task.spawn(function()
		while Reveal.shown() or Store.Running do
			task.wait(0.2)
		end
		task.wait(0.4)
		local rows = held
		held = {}
		for _, row in rows do
			Toast.say(row.Text, row.Bad)
			task.wait(1.5)
		end
	end)
end

function Toast.say(text: string, bad: boolean?)
	if Reveal.shown() or (Store.Running and not bad) then
		later(text, bad)
		return
	end
	at += 1
	local mine = at
	if not shown then
		low = Modal.Current ~= nil
		box.Position = if low then LOW else HIDE
	end
	shown = true
	label.Text = text
	back.Visible = low
	back.Size = UDim2.new(0, #text * 34 + 60, 1, 0)
	label.TextColor3 = if bad then Theme.Bad else Theme.White
	Kit.tween(box, 0.25, { Position = place() }, Enum.EasingStyle.Back)
	task.delay(2.4, function()
		if at == mine then
			shown = false
			Kit.tween(box, 0.18, { Position = if low then LOW else HIDE })
		end
	end)
end

function Toast.calm(text: string)
	task.spawn(function()
		while Modal.Current do
			task.wait(0.3)
		end
		Toast.say(text)
	end)
end

table.insert(Modal.Watch, function(on: boolean)
	if on and shown and not low then
		low = true
		back.Visible = true
		box.Position = LOW
		Kit.tween(box, 0.25, { Position = place() }, Enum.EasingStyle.Back)
	end
end)

Banner.Moved = function()
	if shown then
		Kit.tween(box, 0.25, { Position = place() })
	end
end

function Toast.news(name: string, pet: Catch.Pet)
	Chat.catch(name, pet, false)
	Banner.caught(name, pet, " caught")
end

function Toast.world(name: string, pet: Catch.Pet)
	Chat.catch(name, pet, true)
	if pet.Odds >= FAR then
		Banner.caught(name, pet, " far away caught")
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
