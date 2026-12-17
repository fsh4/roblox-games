local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local Center = E.Enum.TextXAlignment.Center

-- v25 death screen, in design units (1280 x 720, scaled like the HUD). The world itself turns grey behind it
-- (LifeController), so the panel stays light: the words in the upper middle, the spectate strip at the bottom
-- middle, GET UP and LEAVE in the thumb corner.
local DeathPanel = {}

DeathPanel.STRIP_W = 460

local function roundButton(parent, name, pos, d, text)
	local b = W.glass(parent, name, pos, UDim2.new(0, d, 0, d), { anchor = V2(0.5, 0.5), corner = d // 2, z = 6, tr = 0.3, button = true })
	W.text(b, "L", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), text, { font = T.title, size = 28, alignX = Center, z = 8, stroke = false })
	return b
end

local function action(parent, name, y, color, text, touch)
	local w, h = if touch then 250 else 230, if touch then 60 else 52
	local b = W.button(parent, name, UDim2.new(1, -24, 1, y), UDim2.new(0, w, 0, h), color, { anchor = V2(1, 1), corner = 14, z = 6 })
	local l = W.text(b, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), text, { font = T.title, size = 22, alignX = Center, z = 9 })
	return b, l
end

function DeathPanel.build(root, touch: boolean)
	local r = {}
	r.title = W.text(root, "Title", UDim2.new(0.5, 0, 0.24, 0), UDim2.new(0, 700, 0, 84), "YOU DIED", { font = T.title, size = 76, color = T.health, alignX = Center, anchor = V2(0.5, 0.5), z = 5, strokeThick = 5 })
	r.rule = W.box(root, "Rule", UDim2.new(0.5, 0, 0.24, 46), UDim2.new(0, 260, 0, 2), T.health, { anchor = V2(0.5, 0), z = 5, tr = 0.35 })
	r.cause = W.text(root, "Cause", UDim2.new(0.5, 0, 0.24, 66), UDim2.new(0, 700, 0, 30), "", { font = T.body, size = 26, color = T.cream, alignX = Center, anchor = V2(0.5, 0.5), z = 5, strokeThick = 3 })

	local d = if touch then 56 else 46
	local strip = W.glass(root, "Watch", UDim2.new(0.5, 0, 1, -28), UDim2.new(0, DeathPanel.STRIP_W, 0, d + 12), { anchor = V2(0.5, 1), corner = (d + 12) // 2, z = 5, tr = 0.35 })
	r.strip = strip
	r.left = roundButton(strip, "Prev", UDim2.new(0, 6 + d // 2, 0.5, 0), d, "<")
	r.right = roundButton(strip, "Next", UDim2.new(1, -6 - d // 2, 0.5, 0), d, ">")
	r.watching = W.text(strip, "Label", UDim2.new(0, 0, 0, 6), UDim2.new(1, 0, 0, 16), "WATCHING", { font = T.title, size = 14, color = T.muted, alignX = Center, z = 7, stroke = false })
	r.who = W.text(strip, "Who", UDim2.new(0, d + 12, 0, 22), UDim2.new(1, -2 * (d + 12), 0, 30), "", { font = T.title, size = 26, alignX = Center, z = 7, stroke = false })
	r.who.TextTruncate = E.Enum.TextTruncate.AtEnd
	r.hint = W.text(root, "Hint", UDim2.new(0.5, 0, 1, -28 - d - 24), UDim2.new(0, 760, 0, 26), "", { font = T.body, size = 20, color = T.gold, alignX = Center, anchor = V2(0.5, 1), z = 5, strokeThick = 3, rich = true })

	r.leave, r.leaveLabel = action(root, "Leave", -24, T.madder, "LEAVE CARAVAN", touch)
	r.getUp, r.getUpLabel = action(root, "GetUp", if touch then -96 else -88, T.green, "GET UP", touch)
	return r
end

-- the server sends the cause as a line ("Torn apart by jackals"); nothing means a plain ending
function DeathPanel.causeText(cause: string?): string
	if not cause or cause == "" then
		return "Your road ends here"
	end
	return cause
end

return DeathPanel
