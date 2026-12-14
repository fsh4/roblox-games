local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local Cargo = require(if script then script.Parent.Parent.Cargo else "../Cargo")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local Center = E.Enum.TextXAlignment.Center

-- v9: the big USE button. It shows only while you hold something you can use: DRINK (water blue), EAT
-- (saffron), HEAL (madder). Phones: right above CALL. PC: bottom right, with its F key. Hold it: a light disc
-- grows inside until the thing is used.
local ActionButton = {}

ActionButton.COLOR = {
	Thirst = T.water,
	Hunger = T.food,
	Health = T.health,
}
ActionButton.WORD = { Drink = "DRINK", Eat = "EAT", Bandage = "HEAL" }

function ActionButton.build(parent, pos, d, touch)
	local r = {}
	local b = W.box(parent, "UseButton", pos, UDim2.new(0, d, 0, d), T.water, { anchor = V2(0.5, 0.5), corner = d, z = 7, button = true })
	r.grad = W.gradient(b, T.water, T.water, 90)
	W.stroke(b, T.ink, W.OUTLINE)
	r.ring = W.trim(b, 3, d, 8, T.brassLight):FindFirstChildOfClass("UIStroke")
	r.fill = W.box(b, "Fill", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, 0, 0, 0), T.cream, { anchor = V2(0.5, 0.5), corner = d, z = 9, tr = 0.55 })
	r.word = W.text(b, "Label", UDim2.new(0, 0, 0.42, 0), UDim2.new(1, 0, 0, math.floor(d * 0.3)), "DRINK", { anchor = V2(0, 0.5), font = T.title, size = math.floor(d * 0.27), alignX = Center, z = 10, strokeThick = 3 })
	r.sub = W.text(b, "Sub", UDim2.new(0, 0, 0.7, 0), UDim2.new(1, 0, 0, math.floor(d * 0.18)), "+40", { anchor = V2(0, 0.5), font = T.num, size = math.floor(d * 0.15), color = T.cream, alignX = Center, z = 10, strokeThick = 2 })
	if not touch then
		local key = W.box(b, "Key", UDim2.new(0.5, 0, 0, -6), UDim2.new(0, 26, 0, 22), T.cream, { anchor = V2(0.5, 0.5), corner = 6, z = 11 })
		W.stroke(key, T.ink, 2)
		W.text(key, "K", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "F", { font = T.num, size = 14, color = T.ink, alignX = Center, z = 12, stroke = false })
	end
	local hs = if touch then 20 else 13
	r.hold = W.text(parent, "UseHint", pos + UDim2.new(0, 0, 0, d / 2 + hs), UDim2.new(0, 220, 0, hs + 4), "HOLD", { anchor = V2(0.5, 0.5), font = T.label, size = hs, color = T.gold, alignX = Center, z = 7, strokeThick = 2 })
	r.button = b
	r.d = d
	b.Visible = false
	r.hold.Visible = false
	return r
end

-- id = what you hold (nil hides the button)
function ActionButton.fill(r, id)
	local u = id and Cargo.USE[id]
	r.button.Visible = u ~= nil
	r.hold.Visible = u ~= nil
	if not u then
		return
	end
	local c = ActionButton.COLOR[u.stat] or T.green
	r.grad.Color = E.ColorSequence.new(c:Lerp(E.Color3.new(1, 1, 1), 0.18), c:Lerp(T.ink, 0.3))
	r.word.Text = ActionButton.WORD[u.verb] or string.upper(u.verb)
	r.sub.Text = u.text
	r.hold.Text = "HOLD TO " .. (ActionButton.WORD[u.verb] or string.upper(u.verb))
end

function ActionButton.progress(r, f)
	f = math.clamp(f, 0, 1)
	r.fill.Size = UDim2.new(f, 0, f, 0)
	r.ring.Color = if f > 0 then T.cream else T.brassLight
end

return ActionButton
