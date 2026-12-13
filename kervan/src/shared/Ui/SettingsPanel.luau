local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

local P = {}

P.W = 640
P.H = 440
P.TAB_W = 150
P.ROW_H = 52

-- builds the whole panel; every group is a page, only `group` is visible
function P.build(gui, config, values, group)
	local refs = { pages = {}, tabs = {}, controls = {} }
	local dim = W.box(gui, "Dim", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { tr = 0.45, z = 20 })
	refs.dim = dim
	local panel = W.panel(dim, "Settings", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, P.W, 0, P.H), { anchor = V2(0.5, 0.5), z = 21, kilimH = 12, kilimY = 58 })
	refs.panel = panel
	W.text(panel, "Title", UDim2.new(0, 0, 0, 8), UDim2.new(1, 0, 0, 48), "Settings", { font = T.title, size = 36, color = T.brassLight, alignX = E.Enum.TextXAlignment.Center, strokeThick = 2.5, z = 25 })
	refs.close = W.seal(panel, "Close", UDim2.new(1, -30, 0, 32), 46, 30)

	local top = 84
	local tabs = W.box(panel, "Tabs", UDim2.new(0, 14, 0, top), UDim2.new(0, P.TAB_W, 1, -top - 14), T.woodDark, { tr = 0.25, corner = 8, z = 22 })
	for i, g in config.SETTING_GROUPS do
		local b = W.new("TextButton", {
			Name = g,
			Position = UDim2.new(0, 6, 0, 6 + (i - 1) * 50),
			Size = UDim2.new(1, -12, 0, 44),
			BackgroundColor3 = T.madder,
			BackgroundTransparency = g == group and 0 or 1,
			BorderSizePixel = 0,
			Text = g,
			FontFace = T.body,
			TextSize = 20,
			TextColor3 = g == group and T.cream or T.parchment,
			AutoButtonColor = false,
			ZIndex = 23,
		}, tabs)
		W.corner(b, 8)
		if g == group then
			W.stroke(b, T.brass, 2)
		end
		refs.tabs[g] = b
	end

	local contentX = 14 + P.TAB_W + 12
	local contentW = P.W - contentX - 14
	for _, g in config.SETTING_GROUPS do
		local page = W.box(panel, g .. "Page", UDim2.new(0, contentX, 0, top), UDim2.new(0, contentW, 1, -top - 14), T.parchment, { corner = 8, z = 22 })
		W.gradient(page, T.parchment, E.Color3.fromRGB(222, 198, 152), 90)
		W.stroke(page, T.brassDark, 1.5)
		page.Visible = g == group
		local row = 0
		for _, s in config.SETTINGS do
			if s.group == g then
				local y = 12 + row * P.ROW_H
				if row > 0 then
					W.box(page, "Rule", UDim2.new(0, 14, 0, y - 6), UDim2.new(1, -28, 0, 1), T.brassDark, { tr = 0.55, z = 23 })
				end
				W.text(page, s.key .. "Label", UDim2.new(0, 16, 0, y), UDim2.new(0.55, 0, 0, 40), s.label, { size = 20, color = T.woodDark, stroke = false, z = 24 })
				local v = values[s.key]
				local ctrl
				local at = UDim2.new(1, -16, 0, y + 20)
				if s.kind == "toggle" then
					ctrl = W.toggle(page, s.key, at, v, 24)
				elseif s.kind == "slider" then
					ctrl = W.slider(page, s.key, at, 180, (v - (s.min or 0)) / ((s.max or 1) - (s.min or 0)), 24)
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
		local on = g == group
		b.BackgroundTransparency = on and 0 or 1
		b.TextColor3 = on and T.cream or T.parchment
		local st = b:FindFirstChildOfClass("UIStroke")
		if on and not st then
			W.stroke(b, T.brass, 2)
		elseif not on and st then
			st:Destroy()
		end
	end
end

return P
