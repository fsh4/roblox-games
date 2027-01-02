--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Gloves = require(Shared.Gloves)
local Intro = require(Shared.Intro)
local Audio = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)
local Banner = require(script.Parent.Banner)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Raise = require(script.Parent.Raise)
local Reveal = require(script.Parent.Reveal)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Nudge = {}
Nudge.Go = nil :: ((string) -> ())?
local STAY, REST = 1.7, 240
local LINGER = 9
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

local offer = Kit.group("GloveOffer", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, -140), 544, 104, "Hud", Kit.Top)
offer.ZIndex = 38
offer.Visible = false
local sheet = Kit.card(offer, Theme.White, 26, 5, { Name = "Back", Size = UDim2.fromScale(1, 1) })
Kit.fade(sheet, Theme.Paint.Pink.Top, Theme.Paint.Pink.Face)
local art = Kit.icon(offer, "GloveGarden", 124, UDim2.fromOffset(58, 46), nil, 6)
Kit.text(offer, { Text = "You can buy", Size = 32, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(122, 10), Box = UDim2.fromOffset(230, 36), Z = 6 })
local title = Kit.text(offer, { Text = "", Size = 34, Color = Theme.Gold, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(122, 48), Box = UDim2.fromOffset(252, 42), Z = 6 })
local OUT = UDim2.new(0.5, 0, 0, -140)
local shown = 0
local offered, last, owed = "", -REST, false

local function away()
	shown += 1
	Kit.tween(offer, 0.16, { Position = OUT })
	local mine = shown
	task.delay(0.18, function()
		if mine == shown then
			offer.Visible = false
		end
	end)
end

Kit.button(offer, { W = 136, H = 76, Paint = "Lime", Text = "Buy", TextSize = 46, At = UDim2.new(1, -16, 0.5, -1), Anchor = Vector2.new(1, 0.5), Name = "BuyGlove", Z = 7, Shine = 4 }, function()
	away()
	if Nudge.Go then
		Nudge.Go("SHOP")
	end
end)

local told, at = 0, -REST
local rich = false

local function busy(): boolean
	return Store.Running or Modal.Current ~= nil or Toast.up() or Raise.up() or Reveal.shown() or Banner.Under == true
end

function Nudge.up(): boolean
	return box.Visible or offer.Visible
end

local function gloves(profile: any, open: boolean)
	local glove = Gloves.next(profile.Gloves)
	local able = glove ~= nil and Store.coins() >= glove.Price
	if offer.Visible and (not able or not open or Modal.Current ~= nil or Store.Running) then
		away()
		return
	end
	if not glove or not able then
		owed = false
		return
	end
	if not open or offer.Visible or box.Visible or busy() or (owed and offered == glove.Id) or os.clock() - last < (if offered == glove.Id then REST else 4) then
		return
	end
	offered, owed, last = glove.Id, true, os.clock()
	Icons.set(art, "Glove" .. glove.Id)
	title.Text = glove.Name
	shown += 1
	local mine = shown
	offer.Position = OUT
	offer.Visible = true
	Audio.play("Pop", 1.1, 0.7)
	Kit.tween(offer, 0.28, { Position = UDim2.new(0.5, 0, 0, if Kit.Phone then 58 else 92) }, Enum.EasingStyle.Back)
	Kit.pop(art, 0.5, 0.4)
	task.delay(LINGER, function()
		if mine == shown then
			away()
		end
	end)
end

function Nudge.check(open: boolean, lesson: boolean)
	local profile = Store.Profile
	if profile and Intro.on(profile, "Shop") and profile.Runs >= Intro.from("Shop") + 2 then
		gloves(profile, open and not lesson)
	end
	if offer.Visible or not profile or not Intro.on(profile, "Train") or profile.Runs < Intro.from("Train") + 2 then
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
