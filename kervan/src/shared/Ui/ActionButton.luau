local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local Cargo = require(if script then script.Parent.Parent.Cargo else "../Cargo")
local Enemies = require(if script then script.Parent.Parent.Enemies else "../Enemies")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local Center = E.Enum.TextXAlignment.Center

-- the USE button (v10, v11 white rim): shows only while you hold something usable or a weapon (ATTACK / SHOOT, tap). A round colour button - water blue
-- DRINK, orange EAT, red HEAL - with the matching icon, the word and HOLD under it. Phones: in the button arc
-- around the jump button (HudController places it). PC: bottom right with its F key. While held, a light
-- disc grows inside until the thing is used.
local ActionButton = {}

ActionButton.COLOR = {
	Thirst = T.water,
	Health = T.health,
	Fire = T.ember,
	Tent = T.tentColor,
}
ActionButton.ICON = { Thirst = "water", Health = "health", Fire = "fire", Tent = "tent" }
ActionButton.WORD = { Drink = "DRINK", Eat = "EAT", Bandage = "HEAL", Burn = "FIRE", Pitch = "TENT" }

function ActionButton.build(parent, pos, d, touch)
	local r = {}
	local b = W.box(parent, "UseButton", pos, UDim2.new(0, d, 0, d), T.water, { anchor = V2(0.5, 0.5), corner = d, z = 7, button = true })
	r.grad = W.gradient(b, T.water, T.water, 90)
	r.outline = W.stroke(b, T.cream, 2.5, 0.2)
	r.ring = W.trim(b, 4, d, 8, T.rim, 0.75):FindFirstChildOfClass("UIStroke")
	r.fill = W.box(b, "Fill", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 0, 0, 0), T.cream, { anchor = V2(0.5, 0.5), corner = d, z = 9, tr = 0.6 })
	r.icon = W.image(b, "Icon", "water", UDim2.new(0.5, 0, 0.3, 0), UDim2.new(0, math.floor(d * 0.36), 0, math.floor(d * 0.36)), { anchor = V2(0.5, 0.5), z = 10 })
	r.word = W.text(b, "Label", UDim2.new(0, 0, 0.62, 0), UDim2.new(1, 0, 0, math.floor(d * 0.24)), "DRINK", { anchor = V2(0, 0.5), font = T.title, size = math.floor(d * 0.22), alignX = Center, z = 10, strokeThick = 1.5 })
	r.sub = W.text(b, "Sub", UDim2.new(0, 0, 0.82, 0), UDim2.new(1, 0, 0, math.floor(d * 0.14)), "HOLD", { anchor = V2(0, 0.5), font = T.num, size = math.floor(d * 0.13), color = T.cream, alignX = Center, z = 10, stroke = false })
	if not touch then
		local key = W.box(b, "Key", UDim2.new(0.5, 0, 0, -2), UDim2.new(0, 26, 0, 24), T.cream, { anchor = V2(0.5, 0.5), corner = 6, z = 11 })
		W.stroke(key, T.ink, 1.5, 0.3)
		W.text(key, "K", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "F", { font = T.num, size = 16, color = T.ink, alignX = Center, z = 12, stroke = false })
	end
	r.button = b
	r.d = d
	b.Visible = false
	return r
end

-- GIVE / LOAD (tap or R): GIVE hands the camel what it needs (food, water, medicine, a bell, a padlock),
-- LOAD puts the heavy thing in your arms on its back. The line under the word says who it is for.
function ActionButton.buildLoad(parent, pos, d, touch)
	local r = {}
	local b = W.box(parent, "LoadButton", pos, UDim2.new(0, d, 0, d), T.gold, { anchor = V2(0.5, 0.5), corner = d, z = 7, button = true })
	W.gradient(b, T.gold:Lerp(E.Color3.new(1, 1, 1), 0.2), T.gold:Lerp(T.ink, 0.25), 90)
	W.stroke(b, T.cream, 2.5, 0.2)
	r.icon = W.image(b, "Icon", "camel", UDim2.new(0.5, 0, 0.34, 0), UDim2.new(0, math.floor(d * 0.4), 0, math.floor(d * 0.4)), { anchor = V2(0.5, 0.5), z = 10 })
	r.word = W.text(b, "Label", UDim2.new(0, 0, 0.64, 0), UDim2.new(1, 0, 0, math.floor(d * 0.24)), "LOAD", { anchor = V2(0, 0.5), font = T.title, size = math.floor(d * 0.22), alignX = Center, z = 10, strokeThick = 1.5 })
	r.sub = W.text(b, "Sub", UDim2.new(0, 0, 0.82, 0), UDim2.new(1, 0, 0, math.floor(d * 0.14)), "TO CAMEL", { anchor = V2(0, 0.5), font = T.num, size = math.floor(d * 0.12), color = T.cream, alignX = Center, z = 10, stroke = false })
	if not touch then
		local cap = W.box(b, "Key", UDim2.new(0.5, 0, 0, -2), UDim2.new(0, 26, 0, 24), T.cream, { anchor = V2(0.5, 0.5), corner = 6, z = 11 })
		W.stroke(cap, T.ink, 1.5, 0.3)
		W.text(cap, "K", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "R", { font = T.num, size = 16, color = T.ink, alignX = Center, z = 12, stroke = false })
	end
	r.button = b
	b.Visible = false
	return r
end

-- katar: TIE ON / UNTIE / CUT ROPE by camels; green to tie on, ember to let go (ActionButton.lineMode)
function ActionButton.buildLine(parent, pos, d, touch)
	local r = {}
	local b = W.box(parent, "LineButton", pos, UDim2.new(0, d, 0, d), T.green, { anchor = V2(0.5, 0.5), corner = d, z = 7, button = true })
	r.grad = W.gradient(b, T.green:Lerp(E.Color3.new(1, 1, 1), 0.2), T.green:Lerp(T.ink, 0.25), 90)
	W.stroke(b, T.cream, 2.5, 0.2)
	r.icon = W.image(b, "Icon", "camel", UDim2.new(0.5, 0, 0.34, 0), UDim2.new(0, math.floor(d * 0.4), 0, math.floor(d * 0.4)), { anchor = V2(0.5, 0.5), z = 10 })
	r.word = W.text(b, "Label", UDim2.new(0, 0, 0.72, 0), UDim2.new(1, 0, 0, math.floor(d * 0.22)), "TIE ON", { anchor = V2(0, 0.5), font = T.title, size = math.floor(d * 0.19), alignX = Center, z = 10, strokeThick = 1.5 })
	if not touch then
		local cap = W.box(b, "Key", UDim2.new(0.5, 0, 0, -2), UDim2.new(0, 26, 0, 24), T.cream, { anchor = V2(0.5, 0.5), corner = 6, z = 11 })
		W.stroke(cap, T.ink, 1.5, 0.3)
		W.text(cap, "K", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "H", { font = T.num, size = 16, color = T.ink, alignX = Center, z = 12, stroke = false })
	end
	r.button = b
	r.mode = "tie"
	b.Visible = false
	return r
end

ActionButton.LINE_WORD = { tie = "TIE ON", untie = "UNTIE", cut = "CUT ROPE" }

function ActionButton.lineMode(r, mode: string)
	if r.mode == mode then
		return
	end
	r.mode = mode
	r.word.Text = ActionButton.LINE_WORD[mode] or "TIE ON"
	local c = if mode == "tie" then T.green else T.ember
	if r.grad then
		r.grad.Color = E.ColorSequence.new(c:Lerp(E.Color3.new(1, 1, 1), 0.2), c:Lerp(T.ink, 0.25))
	end
end

-- v22: the PUNCH button, shown when an enemy is close and nothing in hand is a weapon
function ActionButton.buildPunch(parent, pos, d, touch)
	local r = {}
	local c = T.health
	local b = W.box(parent, "PunchButton", pos, UDim2.new(0, d, 0, d), c, { anchor = V2(0.5, 0.5), corner = d, z = 7, button = true })
	W.gradient(b, c:Lerp(E.Color3.new(1, 1, 1), 0.2), c:Lerp(T.ink, 0.3), 90)
	W.stroke(b, T.cream, 2.5, 0.2)
	r.icon = W.image(b, "Icon", "fist", UDim2.new(0.5, 0, 0.38, 0), UDim2.new(0, math.floor(d * 0.5), 0, math.floor(d * 0.5)), { anchor = V2(0.5, 0.5), z = 10 })
	r.word = W.text(b, "Label", UDim2.new(0, 0, 0.76, 0), UDim2.new(1, 0, 0, math.floor(d * 0.22)), "PUNCH", { anchor = V2(0, 0.5), font = T.title, size = math.floor(d * 0.2), alignX = Center, z = 10, strokeThick = 1.5 })
	r.cool = W.box(b, "Cool", UDim2.new(0, 0, 1, 0), UDim2.new(1, 0, 0, 0), T.ink, { anchor = V2(0, 1), corner = d, z = 11, tr = 0.45 })
	if not touch then
		local cap = W.box(b, "Key", UDim2.new(0.5, 0, 0, -2), UDim2.new(0, 26, 0, 24), T.cream, { anchor = V2(0.5, 0.5), corner = 6, z = 12 })
		W.stroke(cap, T.ink, 1.5, 0.3)
		W.text(cap, "K", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "V", { font = T.num, size = 16, color = T.ink, alignX = Center, z = 13, stroke = false })
	end
	r.button = b
	b.Visible = false
	return r
end

-- id = what you hold (nil hides the button); word overrides the label (ADD WOOD by a fire)
function ActionButton.fill(r, id, word: string?)
	r.icon.Visible = true
	r.word.Position = UDim2.new(0, 0, 0.62, 0)
	local w = id and Enemies.WEAPONS[id]
	if w then
		r.button.Visible = true
		local c = T.health
		r.grad.Color = E.ColorSequence.new(c:Lerp(E.Color3.new(1, 1, 1), 0.22), c:Lerp(T.ink, 0.2))
		r.icon.Image = T.IMG.skull
		r.word.Text = word or w.word
		r.sub.Text = "TAP"
		return
	end
	local play = id and Cargo.PLAY[id]
	if play then
		r.button.Visible = true
		local c = T.GROUP.Rare or T.gold
		r.grad.Color = E.ColorSequence.new(c:Lerp(E.Color3.new(1, 1, 1), 0.22), c:Lerp(T.ink, 0.2))
		r.icon.Image = T.IMG.horn or T.IMG.check
		r.icon.Visible = not play.plain
		if play.plain then
			r.word.Position = UDim2.new(0, 0, 0.44, 0)
		end
		r.word.Text = play.word
		r.sub.Text = "TAP"
		return
	end
	local u = id and Cargo.USE[id]
	r.button.Visible = u ~= nil
	if not u then
		return
	end
	local c = if u.verb == "Eat" then T.food else ActionButton.COLOR[u.stat] or T.green
	r.grad.Color = E.ColorSequence.new(c:Lerp(E.Color3.new(1, 1, 1), 0.22), c:Lerp(T.ink, 0.2))
	r.icon.Image = T.IMG[if u.verb == "Eat" then "food" else ActionButton.ICON[u.stat] or "check"]
	r.word.Text = word or ActionButton.WORD[u.verb] or string.upper(u.verb)
	r.sub.Text = "HOLD"
end

function ActionButton.progress(r, f)
	f = math.clamp(f, 0, 1)
	r.fill.Size = UDim2.new(f, 0, f, 0)
	r.ring.Transparency = if f > 0 then 0 else 0.75
	r.outline.Color = if f > 0 then T.gold else T.cream
end

return ActionButton
