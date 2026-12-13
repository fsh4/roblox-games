local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

-- one calm scrolling list: section headers, one row per setting, label left / control right
local P = {}

P.W = 470
P.H = 520
P.HEAD_H = 66
P.ROW_H = 46
P.SECTION_H = 34
P.PAD = 14

-- opts.touch: show touch-only settings
function P.build(gui, config, values, opts)
	opts = opts or {}
	local refs = { controls = {}, rows = {} }
	local dim = W.box(gui, "Dim", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { tr = 0.45, z = 20, button = true })
	refs.dim = dim

	local panel = W.wood(dim, "Settings", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, P.W, 0, P.H), { anchor = V2(0.5, 0.5), corner = 12, z = 21, top = T.panelTop, bottom = T.panelBottom })
	refs.panel = panel
	W.text(panel, "Title", UDim2.new(0, 22, 0, 6), UDim2.new(0, 300, 0, 56), "Settings", { font = T.title, size = 44, strokeThick = 3.5, z = 24 })
	refs.close = W.close(panel, "Close", UDim2.new(1, -60, 0, 12), 44, 30)
	W.box(panel, "Rule", UDim2.new(0, 16, 0, P.HEAD_H - 2), UDim2.new(1, -32, 0, 3), T.brass, { z = 23 })

	local list = W.new("ScrollingFrame", {
		Name = "List",
		Position = UDim2.new(0, P.PAD, 0, P.HEAD_H + 8),
		Size = UDim2.new(1, -2 * P.PAD, 1, -P.HEAD_H - 8 - P.PAD),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = T.brass,
		ScrollingDirection = E.Enum.ScrollingDirection.Y,
		ClipsDescendants = true,
		ZIndex = 24,
	}, panel)
	refs.list = list

	local y = 0
	local shade = false
	for _, g in config.SETTING_GROUPS do
		local rows = {}
		for _, s in config.SETTINGS do
			if s.group == g and (s.device ~= "touch" or opts.touch) then
				table.insert(rows, s)
			end
		end
		if #rows > 0 then
			W.text(list, g .. "Header", UDim2.new(0, 6, 0, y), UDim2.new(0, 200, 0, P.SECTION_H), g, { font = T.title, size = 25, color = T.gold, z = 25 })
			W.box(list, g .. "Line", UDim2.new(0, 6, 0, y + P.SECTION_H - 4), UDim2.new(1, -18, 0, 2), T.brass, { tr = 0.5, z = 25 })
			y += P.SECTION_H + 2
			for _, s in rows do
				local row = W.box(list, s.key .. "Row", UDim2.new(0, 0, 0, y), UDim2.new(1, -12, 0, P.ROW_H), T.rowShade, { tr = shade and 0.82 or 1, corner = 8, z = 25 })
				shade = not shade
				W.text(row, "Label", UDim2.new(0, 12, 0, 0), UDim2.new(0, 220, 1, 0), s.label, { font = T.label, size = 20, z = 26 })
				local v = values[s.key]
				local at = UDim2.new(1, -12, 0.5, 0)
				local ctrl
				if s.kind == "toggle" then
					ctrl = W.toggle(row, s.key, at, v, 27)
				elseif s.kind == "slider" then
					ctrl = W.slider(row, s.key, UDim2.new(1, -22, 0.5, 0), 160, (v - (s.min or 0)) / ((s.max or 1) - (s.min or 0)), 27)
				elseif s.kind == "choice" then
					ctrl = W.choice(row, s.key, at, s.choices, v, 27)
				end
				refs.controls[s.key] = ctrl
				refs.rows[s.key] = row
				y += P.ROW_H + 4
			end
			y += 8
		end
	end
	list.CanvasSize = UDim2.new(0, 0, 0, y)
	return refs
end

return P
