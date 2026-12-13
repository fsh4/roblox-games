local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

local P = {}

P.W = 600
P.H = 530
P.TAB_X = 22
P.CX = 190 -- content area left
P.CY = 114 -- content area top
P.ROW_H = 56
P.ROW_GAP = 12

function P.build(gui, config, values, group)
	local refs = { pages = {}, tabs = {}, controls = {} }
	local dim = W.box(gui, "Dim", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { tr = 0.45, z = 20 })
	refs.dim = dim

	local panel = W.wood(dim, "Settings", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, P.W, 0, P.H), { anchor = V2(0.5, 0.5), corner = 12, z = 21, top = T.panelTop, bottom = T.panelBottom })
	refs.panel = panel
	for _, c in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		W.image(panel, "Corner", "corner", UDim2.new(c[1], 0, c[2], 0), UDim2.new(0, 36, 0, 36), { anchor = V2(0.5, 0.5), z = 40 })
	end
	W.image(panel, "TitleIcon", "gear", UDim2.new(0, 22, 0, 16), UDim2.new(0, 54, 0, 54), { z = 24 })
	W.text(panel, "Title", UDim2.new(0, 84, 0, 10), UDim2.new(0, 320, 0, 64), "Settings", { font = T.title, size = 54, strokeThick = 4, z = 24 })
	refs.close = W.close(panel, "Close", UDim2.new(1, -74, 0, 18), 52, 30)

	-- kilim band under the title
	local band = W.box(panel, "Band", UDim2.new(0, 10, 0, 78), UDim2.new(1, -20, 0, 18), T.ink, { z = 23 })
	W.image(band, "Pattern", "band", UDim2.new(0, 0, 0, 3), UDim2.new(1, 0, 1, -6), { tile = 15, z = 24 })

	-- content area (tabs on the left join it)
	local cw = P.W - P.CX - 22
	local ch = P.H - P.CY - 22
	local content = W.box(panel, "Content", UDim2.new(0, P.CX, 0, P.CY), UDim2.new(0, cw, 0, ch), T.content, { corner = 10, z = 24 })
	W.stroke(content, T.ink, W.OUTLINE)
	W.trim(content, 3, 7, 25, T.brassLight)

	for i, g in config.SETTING_GROUPS do
		refs.tabs[g] = W.tab(panel, g, UDim2.new(0, P.TAB_X, 0, P.CY + 8 + (i - 1) * 64), g, g == group)
	end

	for _, g in config.SETTING_GROUPS do
		local page = W.box(content, g .. "Page", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { tr = 1, z = 25 })
		page.Visible = g == group
		local row = 0
		for _, s in config.SETTINGS do
			if s.group == g then
				local y = 12 + row * (P.ROW_H + P.ROW_GAP)
				W.box(page, s.key .. "Row", UDim2.new(0, 12, 0, y), UDim2.new(1, -24, 0, P.ROW_H), T.rowShade, { tr = 0.72, corner = 8, z = 25 })
				W.text(page, s.key .. "Label", UDim2.new(0, 24, 0, y + 3), UDim2.new(0, 200, 0, 30), s.label, { font = T.label, size = 22, z = 26 })
				W.text(page, s.key .. "Desc", UDim2.new(0, 25, 0, y + 31), UDim2.new(0, 200, 0, 20), s.desc or "", { font = T.body, size = 14, color = T.sub, stroke = false, z = 26 })
				local v = values[s.key]
				local mid = y + P.ROW_H / 2
				local ctrl
				if s.kind == "toggle" then
					ctrl = W.toggle(page, s.key, UDim2.new(1, -24, 0, mid), v, 27)
				elseif s.kind == "slider" then
					ctrl = W.slider(page, s.key, UDim2.new(1, -24 - 70 - 112, 0, mid), 112, (v - (s.min or 0)) / ((s.max or 1) - (s.min or 0)), 27)
				elseif s.kind == "choice" then
					ctrl = W.choice(page, s.key, UDim2.new(1, -24, 0, mid), s.choices, v, 27)
				end
				refs.controls[s.key] = ctrl
				row += 1
			end
		end
		refs.pages[g] = page
	end
	W.text(content, "Saved", UDim2.new(0, 24, 1, -30), UDim2.new(0, 300, 0, 22), "Settings save automatically", { font = T.body, size = 14, color = T.muted, stroke = false, z = 26 })
	return refs
end

function P.showGroup(refs, group)
	for g, page in refs.pages do
		page.Visible = g == group
	end
	for g, b in refs.tabs do
		W.setTab(b, g == group)
	end
end

return P
