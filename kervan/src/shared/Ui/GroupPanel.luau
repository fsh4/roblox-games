local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local Group = require(if script then script.Parent.Parent.Group else "../Group")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local Center = E.Enum.TextXAlignment.Center

-- v50 the group popup: the group's picture, "Join our group for +250 Silver", one CLAIM button and a status line
local P = {}

P.W = 400
P.H = 392

P.CLAIM = "CLAIM"
P.DONE = "CLAIMED"

function P.build(gui)
	local refs = {}
	local dim = W.box(gui, "Dim", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { tr = 0.45, z = 20, button = true })
	refs.dim = dim
	local panel = W.wood(dim, "Group", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, P.W, 0, P.H), { anchor = V2(0.5, 0.5), corner = 14, z = 21, top = T.panelTop, bottom = T.panelBottom })
	refs.panel = panel
	refs.close = W.close(panel, "Close", UDim2.new(1, -52, 0, 10), 40, 30)

	local ring = W.box(panel, "Ring", UDim2.new(0.5, 0, 0, 24), UDim2.new(0, 104, 0, 104), T.ink, { anchor = V2(0.5, 0), corner = 52, z = 23, tr = 0.2 })
	W.stroke(ring, T.gold, 3, 0)
	local pic = W.image(ring, "Icon", Group.icon(150), UDim2.new(0.5, 0, 0.5, 0), UDim2.new(1, -8, 1, -8), { anchor = V2(0.5, 0.5), z = 24 })
	W.corner(pic, 52)
	refs.icon = pic

	W.text(panel, "Title", UDim2.new(0, 0, 0, 138), UDim2.new(1, 0, 0, 40), Group.TITLE, { font = T.title, size = 32, alignX = Center, z = 24, strokeThick = 3 })
	refs.offer = W.text(panel, "Offer", UDim2.new(0.5, 0, 0, 180), UDim2.new(1, -48, 0, 50), string.format('Join our group for <font color="#FFCC40">+%d %s</font>', Group.REWARD, Group.CURRENCY), { font = T.body, size = 20, alignX = Center, z = 24, rich = true, wrap = true, stroke = false, anchor = V2(0.5, 0) })

	refs.claim = W.button(panel, "Claim", UDim2.new(0.5, 0, 0, 244), UDim2.new(0, 260, 0, 56), T.green, { anchor = V2(0.5, 0), corner = 14, z = 24 })
	refs.claimLabel = W.text(refs.claim, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), P.CLAIM, { font = T.title, size = 28, alignX = Center, z = 28, strokeThick = 3 })

	refs.status = W.text(panel, "Status", UDim2.new(0.5, 0, 0, 312), UDim2.new(1, -48, 0, 56), "", { font = T.body, size = 16, color = T.sub, alignX = Center, z = 24, wrap = true, stroke = false, anchor = V2(0.5, 0) })
	return refs
end

-- the claim button's look: ready (green), busy (grey) or done (gold)
function P.setState(refs, state: string)
	local face, text
	if state == "done" then
		face, text = T.gold, P.DONE
	elseif state == "busy" then
		face, text = T.brass, "..."
	else
		face, text = T.green, P.CLAIM
	end
	local g = refs.claim:FindFirstChildOfClass("UIGradient")
	if g then
		g.Color = E.ColorSequence.new(face:Lerp(E.Color3.new(1, 1, 1), 0.22), face:Lerp(T.ink, 0.18))
	end
	refs.claimLabel.Text = text
	refs.state = state
end

return P
