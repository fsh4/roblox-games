local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

-- v30 admin panel: one scrolling list of sections, each a wrap of buttons. A button carries its command in the
-- attributes Cmd and Arg; buttons of one setting share a group so the current value can be lit.
local P = {}

P.W = 440
P.H = 600
P.HEAD_H = 62
P.PAD = 14
P.BTN_H = 40
P.GAP = 6
P.SECTION_H = 32

-- sections: { { title, rows = { { name?, cols, group?, items = { { text, cmd, arg } } } } } }
function P.build(gui, sections)
	local refs = { groups = {}, buttons = {}, values = {}, inputs = {} }
	local panel = W.wood(gui, "Admin", UDim2.new(1, -12, 0.5, 0), UDim2.new(0, P.W, 0, P.H), { anchor = V2(1, 0.5), corner = 12, z = 21 })
	refs.panel = panel
	W.text(panel, "Title", UDim2.new(0, 20, 0, 4), UDim2.new(0, 300, 0, 54), "Admin", { font = T.title, size = 40, strokeThick = 3.5, z = 24 })
	refs.close = W.close(panel, "Close", UDim2.new(1, -56, 0, 10), 42, 30)
	W.box(panel, "Rule", UDim2.new(0, 16, 0, P.HEAD_H - 2), UDim2.new(1, -32, 0, 3), T.brass, { z = 23 })
	local list = W.new("ScrollingFrame", {
		Name = "List",
		Position = UDim2.new(0, P.PAD, 0, P.HEAD_H + 6),
		Size = UDim2.new(1, -2 * P.PAD, 1, -P.HEAD_H - 6 - P.PAD),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = T.brass,
		ScrollingDirection = E.Enum.ScrollingDirection.Y,
		ClipsDescendants = true,
		ZIndex = 24,
	}, panel)
	refs.list = list
	local inner = P.W - 2 * P.PAD - 14
	local y = 0
	for _, sec in sections do
		W.text(list, sec.title .. "Header", UDim2.new(0, 4, 0, y), UDim2.new(0, 260, 0, P.SECTION_H), sec.title, { font = T.title, size = 24, color = T.gold, z = 25 })
		W.box(list, sec.title .. "Line", UDim2.new(0, 4, 0, y + P.SECTION_H - 3), UDim2.new(1, -16, 0, 2), T.brass, { tr = 0.5, z = 25 })
		y += P.SECTION_H + 4
		for _, row in sec.rows do
			if row.name then
				local value = W.text(list, row.name .. "Name", UDim2.new(0, 4, 0, y), UDim2.new(1, -16, 0, 24), row.name, { font = T.body, size = 17, color = T.sub, z = 25 })
				if row.group then
					refs.values[row.group] = value
				end
				y += 26
			end
			if row.input then
				local inp = row.input
				local bw0 = 110
				local box = W.box(list, inp.cmd .. "Field", UDim2.new(0, 0, 0, y), UDim2.new(0, inner - bw0 - P.GAP, 0, P.BTN_H), T.track, { corner = 9, z = 25 })
				W.stroke(box, T.brass, 2, 0)
				local tb = W.new("TextBox", {
					Name = "Input",
					Position = UDim2.new(0, 10, 0, 0),
					Size = UDim2.new(1, -20, 1, 0),
					BackgroundTransparency = 1,
					Text = "",
					PlaceholderText = inp.placeholder,
					PlaceholderColor3 = T.muted,
					TextColor3 = T.cream,
					FontFace = T.body,
					TextSize = 18,
					TextXAlignment = E.Enum.TextXAlignment.Left,
					ClearTextOnFocus = false,
					ZIndex = 27,
				}, box)
				refs.inputs[inp.cmd] = tb
				local b = W.button(list, inp.button, UDim2.new(0, inner - bw0, 0, y), UDim2.new(0, bw0, 0, P.BTN_H), inp.color or T.green, { corner = 9, z = 25, outline = 2.5 })
				W.text(b, "Label", UDim2.new(0, 4, 0, 0), UDim2.new(1, -8, 1, 0), inp.button, { font = T.label, size = 16, alignX = E.Enum.TextXAlignment.Center, strokeThick = 2, z = 28 })
				b:SetAttribute("Cmd", inp.cmd)
				b:SetAttribute("FromInput", true)
				b:SetAttribute("Base", inp.color or T.green)
				table.insert(refs.buttons, b)
				y += P.BTN_H + P.GAP + 4
				continue
			end
			local cols = row.cols or 4
			local bw = (inner - (cols - 1) * P.GAP) / cols
			for i, it in row.items do
				local c = (i - 1) % cols
				local r = (i - 1) // cols
				local b = W.button(list, it[1], UDim2.new(0, c * (bw + P.GAP), 0, y + r * (P.BTN_H + P.GAP)), UDim2.new(0, bw, 0, P.BTN_H), it.color or T.tabOff, { corner = 9, z = 25, outline = 2.5 })
				W.text(b, "Label", UDim2.new(0, 4, 0, 0), UDim2.new(1, -8, 1, 0), it[1], { font = T.label, size = if #it[1] > 11 then 13 else 16, alignX = E.Enum.TextXAlignment.Center, strokeThick = 2, z = 28, wrap = true })
				b:SetAttribute("Cmd", it[2])
				if it[3] ~= nil then
					b:SetAttribute("Arg", it[3])
				end
				b:SetAttribute("Base", it.color or T.tabOff)
				table.insert(refs.buttons, b)
				if row.group then
					refs.groups[row.group] = refs.groups[row.group] or {}
					table.insert(refs.groups[row.group], b)
				end
			end
			y += math.ceil(#row.items / cols) * (P.BTN_H + P.GAP) + 4
		end
		y += 8
	end
	list.CanvasSize = UDim2.new(0, 0, 0, y)
	return refs
end

-- light the button of a group whose Arg is value
function P.light(refs, group: string, value: any)
	local list = refs.groups[group]
	if not list then
		return
	end
	for _, b in list do
		local on = b:GetAttribute("Arg") == value
		local base = b:GetAttribute("Base") or T.tabOff
		local c = if on then T.teal else base
		b.BackgroundColor3 = E.Color3.new(1, 1, 1)
		local g = b:FindFirstChildOfClass("UIGradient")
		if g then
			g.Color = E.ColorSequence.new(c:Lerp(E.Color3.new(1, 1, 1), 0.22), c:Lerp(T.ink, 0.18))
		end
	end
end

function P.say(refs, group: string, text: string)
	local l = refs.values[group]
	if l then
		l.Text = text
	end
end

return P
