local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local Daily = require(if script then script.Parent.Parent.Daily else "../Daily")
local Shop = require(if script then script.Parent.Parent.Shop else "../Shop")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local Center = E.Enum.TextXAlignment.Center

-- v53 the daily gift: seven tiles in one row (the seventh wider), one CLAIM button, one status line
local P = {}

P.W = 700
P.H = 330
local TILE_W, LAST_W, TILE_H, GAP = 82, 116, 122, 8

P.ICON = { bandage = "item_bandage", torch = "item_torch" }

function P.giftText(g): string
	return if g.silver then "+" .. g.silver else "x" .. g.n
end

function P.giftName(g): string
	return if g.silver then string.format("+%d Silver", g.silver) else string.format("%s x%d", Shop.BY_ID[g.item].name, g.n)
end

function P.build(gui)
	local refs = { tiles = {} }
	refs.dim = W.box(gui, "Dim", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { tr = 0.45, z = 20, button = true })
	local panel = W.wood(refs.dim, "Daily", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, P.W, 0, P.H), { anchor = V2(0.5, 0.5), corner = 14, z = 21, top = T.panelTop, bottom = T.panelBottom })
	refs.panel = panel
	refs.close = W.close(panel, "Close", UDim2.new(1, -52, 0, 10), 40, 30)
	W.text(panel, "Title", UDim2.new(0, 0, 0, 16), UDim2.new(1, 0, 0, 40), "Daily Gift", { font = T.title, size = 32, alignX = Center, z = 24, strokeThick = 3 })
	local x = (P.W - (6 * TILE_W + LAST_W + 6 * GAP)) / 2
	for i, g in Daily.GIFTS do
		local w = if i == #Daily.GIFTS then LAST_W else TILE_W
		local b = W.box(panel, "Day" .. i, UDim2.new(0, x, 0, 72), UDim2.new(0, w, 0, TILE_H), T.content, { corner = 10, z = 23 })
		x += w + GAP
		local rim = W.stroke(b, T.ink, 2)
		W.text(b, "Day", UDim2.new(0, 0, 0, 5), UDim2.new(1, 0, 0, 20), "Day " .. i, { font = T.label, size = 15, color = T.sub, alignX = Center, z = 25, stroke = false })
		local size = if i == #Daily.GIFTS then 62 else 48
		W.image(b, "Icon", if g.silver then "silver" else P.ICON[g.item], UDim2.new(0.5, 0, 0, 58), UDim2.new(0, size, 0, size), { anchor = V2(0.5, 0.5), z = 25 })
		W.text(b, "Amount", UDim2.new(0, 0, 1, -34), UDim2.new(1, 0, 0, 28), P.giftText(g), { font = T.title, size = 22, color = if g.silver then T.gold else T.cream, alignX = Center, z = 25, strokeThick = 2.5 })
		local shade = W.box(b, "Shade", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { corner = 10, tr = 0.45, z = 27 })
		local tick = W.image(b, "Tick", "check", UDim2.new(0.5, 0, 0, 58), UDim2.new(0, 44, 0, 44), { anchor = V2(0.5, 0.5), z = 28 })
		refs.tiles[i] = { box = b, rim = rim, shade = shade, tick = tick }
	end
	refs.claim = W.button(panel, "Claim", UDim2.new(0.5, 0, 0, 212), UDim2.new(0, 260, 0, 54), T.green, { anchor = V2(0.5, 0), corner = 14, z = 24 })
	refs.claimLabel = W.text(refs.claim, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "CLAIM", { font = T.title, size = 28, alignX = Center, z = 28, strokeThick = 3 })
	refs.status = W.text(panel, "Status", UDim2.new(0.5, 0, 0, 280), UDim2.new(1, -48, 0, 28), "", { font = T.body, size = 17, color = T.sub, alignX = Center, z = 24, stroke = false, anchor = V2(0.5, 0) })
	return refs
end

-- count = gifts taken so far; ready = today's is still waiting; left = "5h 12m" to the next one
function P.fill(refs, count: number, ready: boolean, left: string)
	local n = #Daily.GIFTS
	local done = count % n
	if not ready and count > 0 and done == 0 then
		done = n
	end
	for i, t in refs.tiles do
		local taken = i <= done
		t.shade.Visible = taken
		t.tick.Visible = taken
		local today = ready and i == done + 1
		t.rim.Color = if today then T.gold else T.ink
		t.rim.Thickness = if today then 4 else 2
	end
	local face = if ready then T.green else T.brass
	local g = refs.claim:FindFirstChildOfClass("UIGradient")
	if g then
		g.Color = E.ColorSequence.new(face:Lerp(E.Color3.new(1, 1, 1), 0.22), face:Lerp(T.ink, 0.18))
	end
	refs.claimLabel.Text = if ready then "CLAIM" else "CLAIMED"
	refs.status.Text = if ready then "Miss a day? Your next gift waits for you." else "Next gift in " .. left
end

return P
