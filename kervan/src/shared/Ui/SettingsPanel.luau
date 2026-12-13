local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

local P = {}

P.W = 780
P.H = 480
P.TAB_W = 170
P.ROW_H = 58

function P.build(gui, config, values, group)
	local refs = { pages = {}, tabs = {}, controls = {} }
	local dim = W.box(gui, "Dim", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { tr = 0.4, z = 20 })
	refs.dim = dim
	local panel = W.panel(dim, "Settings", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, P.W, 0, P.H), { anchor = V2(0.5, 0.5), z = 21 })
	refs.panel = panel
	W.text(panel, "Title", UDim2.new(0, 30, 0, 14), UDim2.new(0, 400, 0, 56), "Settings", { font = T.title, size = 44, color = T.cream, strokeThick = 4, z = 25 })
	W.box(panel, "Rule", UDim2.new(0, 28, 0, 76), UDim2.new(1, -56, 0, 3), T.brass, { corner = 2, z = 24 })
	refs.close = W.seal(panel, "Close", UDim2.new(1, -46, 0, 42), 52, 30)

	local top = 94
	for i, g in config.SETTING_GROUPS do
		local b = W.chunk(panel, g, UDim2.new(0, 24, 0, top + (i - 1) * 64), UDim2.new(0, P.TAB_W, 0, 50), g == group and T.orange or T.panelLight, { button = true, corner = 10, z = 23 })
		W.text(b.Face, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), g, { font = T.title, size = 22, alignX = E.Enum.TextXAlignment.Center, strokeThick = 3, z = 32 })
		refs.tabs[g] = b
	end

	local contentX = 24 + P.TAB_W + 18
	local contentW = P.W - contentX - 24
	for _, g in config.SETTING_GROUPS do
		local page = W.box(panel, g .. "Page", UDim2.new(0, contentX, 0, top), UDim2.new(0, contentW, 1, -top - 24), T.ink, { tr = 0.45, corner = 10, z = 22 })
		W.stroke(page, T.ink, 3)
		page.Visible = g == group
		local row = 0
		for _, s in config.SETTINGS do
			if s.group == g then
				local y = 10 + row * P.ROW_H
				if row > 0 then
					W.box(page, "Rule", UDim2.new(0, 16, 0, y - 5), UDim2.new(1, -32, 0, 2), T.brass, { tr = 0.65, z = 23 })
				end
				W.text(page, s.key .. "Label", UDim2.new(0, 18, 0, y), UDim2.new(0.55, 0, 0, 46), s.label, { size = 20, color = T.cream, z = 24 })
				local v = values[s.key]
				local ctrl
				local at = UDim2.new(1, -18, 0, y + 23)
				if s.kind == "toggle" then
					ctrl = W.toggle(page, s.key, at, v, 24)
				elseif s.kind == "slider" then
					ctrl = W.slider(page, s.key, at, 200, (v - (s.min or 0)) / ((s.max or 1) - (s.min or 0)), 24)
				elseif s.kind == "choice" then
					ctrl = W.choice(page, s.key, at, s.choices, v, 24)
				end
				refs.controls[s.key] = ctrl
				row += 1
			end
		end
		refs.pages[g] = page
	end
	return refs
end

function P.showGroup(refs, group)
	for g, page in refs.pages do
		page.Visible = g == group
	end
	for g, b in refs.tabs do
		W.recolor(b, g == group and T.orange or T.panelLight)
	end
end

return P
