--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Intro = require(Shared.Intro)
local Audio = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)
local Banner = require(script.Parent.Banner)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Raise = require(script.Parent.Raise)
local Reveal = require(script.Parent.Reveal)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Nudge = {}
local STAY, REST = 1.7, 240
local WIDE, HIGH = 430, 62
local HIDE = UDim2.new(0.5, 0, 0, -90)

local box = Kit.group("Nudge", Vector2.new(0.5, 0), HIDE, WIDE, HIGH, "Hud", Kit.Top)
box.ZIndex = 38
box.Visible = false
local card = Kit.card(box, Theme.White, 31, 4, { Name = "Back", Size = UDim2.fromScale(1, 1) })
Kit.fade(card, Theme.Paint.Lime.Top, Theme.Paint.Lime.Face)
Kit.icon(box, "Grip", 78, UDim2.fromOffset(22, 29), nil, 6)
Kit.icon(box, "Up", 50, UDim2.new(1, -30, 0.5, 0), nil, 6)
Kit.text(box, { Text = "You can upgrade Train!", Size = 34, At = UDim2.fromOffset(58, 0), Box = UDim2.new(1, -112, 1, -4), Z = 6 })

local told, at = 0, -REST
local rich = false

local function busy(): boolean
	return Store.Running or Modal.Current ~= nil or Toast.up() or Raise.up() or Reveal.shown() or Banner.Under == true
end

function Nudge.up(): boolean
	return box.Visible
end

function Nudge.check(open: boolean)
	local profile = Store.Profile
	if not profile or not Intro.on(profile, "Train") or profile.Runs < Intro.from("Train") + 2 then
		return
	end
	local price = Config.Train.Price[profile.Bar + 1]
	local able = price ~= nil and Store.coins() >= price
	if not able then
		rich = false
		return
	end
	if (rich and told == profile.Bar) or not open or busy() or os.clock() - at < (if told == profile.Bar then REST else 4) then
		return
	end
	rich, told, at = true, profile.Bar, os.clock()
	box.Position = HIDE
	box.Visible = true
	Audio.play("Pop", 1.25, 0.6)
	Kit.tween(box, 0.24, { Position = UDim2.new(0.5, 0, 0, if Kit.Phone then 58 else 92) }, Enum.EasingStyle.Back)
	task.delay(STAY, function()
		Kit.tween(box, 0.16, { Position = HIDE })
		task.wait(0.18)
		box.Visible = false
	end)
end

return Nudge
