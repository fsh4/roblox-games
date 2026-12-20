local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

-- v50 the welcome gift: one small glass card, the silver coin, "+250 Silver" in gold and "Welcome gift" under it
local C = {}

C.TIME = 4.5

function C.build(parent, amount: number, touch: boolean)
	local w, h = if touch then 230 else 280, if touch then 58 else 68
	local card = W.new("CanvasGroup", {
		Name = "Welcome",
		AnchorPoint = V2(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 84),
		Size = UDim2.new(0, w, 0, h),
		BackgroundTransparency = 1,
	}, parent)
	local g = W.glass(card, "Card", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), { corner = h // 2, z = 2, tr = 0.25, rimTr = 0.7 })
	local d = h - 14
	W.image(g, "Coin", "silver", UDim2.new(0, 8, 0.5, 0), UDim2.new(0, d, 0, d), { anchor = V2(0, 0.5), z = 3 })
	local left = 8 + d + 10
	W.text(g, "Amount", UDim2.new(0, left, 0, 4), UDim2.new(1, -left - 12, 0.55, 0), string.format("+%d Silver", amount), { font = T.title, size = if touch then 22 else 26, color = T.gold, z = 4, strokeThick = 3 })
	W.text(g, "Sub", UDim2.new(0, left, 0.55, -2), UDim2.new(1, -left - 12, 0.4, 0), "Welcome gift!", { font = T.body, size = if touch then 14 else 16, color = T.sub, z = 4, stroke = false })
	return card
end

return C
