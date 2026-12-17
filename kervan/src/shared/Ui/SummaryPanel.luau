local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local Center = E.Enum.TextXAlignment.Center
local Right = E.Enum.TextXAlignment.Right

-- v25 end of the road card, design units: a coloured head band with the outcome, the distance as the big number,
-- three stat tiles, four quieter lines, the rank bar with the merit gained, the achievements, then the buttons.
local SummaryPanel = {}

SummaryPanel.W, SummaryPanel.H = 600, 560

SummaryPanel.HEAD = {
	arrived = { "THE CARAVAN ARRIVED", T.gold, T.green },
	lost = { "THE CARAVAN IS LOST", T.cream, T.madderDark },
	fell = { "YOUR ROAD ENDS HERE", T.cream, T.madderDark },
}

local function tile(parent, name, i, icon, label)
	local t = W.box(parent, name, UDim2.new(i / 3, i * 4, 0, 0), UDim2.new(1 / 3, -8, 1, 0), T.track, { corner = 10, tr = 0.35, z = 4 })
	W.image(t, "Icon", icon, UDim2.new(0.5, 0, 0, 8), UDim2.new(0, 30, 0, 30), { anchor = V2(0.5, 0), z = 5 })
	local v = W.text(t, "Value", UDim2.new(0, 0, 0, 40), UDim2.new(1, 0, 0, 30), "0", { font = T.num, size = 30, alignX = Center, z = 5 })
	W.text(t, "Label", UDim2.new(0, 0, 1, -22), UDim2.new(1, 0, 0, 16), label, { font = T.title, size = 14, color = T.muted, alignX = Center, z = 5, stroke = false })
	return v
end

function SummaryPanel.build(root, touch: boolean)
	local r = {}
	r.dim = W.box(root, "Dim", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), T.ink, { tr = 0.45, z = 1 })
	local panel = W.wood(root, "Panel", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, SummaryPanel.W, 0, SummaryPanel.H), { anchor = V2(0.5, 0.5), z = 2, corner = 16 })
	r.panel = panel
	r.band = W.box(panel, "Band", UDim2.new(0, 6, 0, 6), UDim2.new(1, -12, 0, 64), T.madderDark, { corner = 12, z = 3 })
	r.title = W.text(r.band, "Title", UDim2.new(0, 0, 0, 6), UDim2.new(1, 0, 0, 34), "", { font = T.title, size = 32, alignX = Center, z = 5, strokeThick = 3 })
	r.sub = W.text(r.band, "Sub", UDim2.new(0, 0, 0, 38), UDim2.new(1, 0, 0, 20), "", { font = T.body, size = 17, color = T.sub, alignX = Center, z = 5, stroke = false })

	r.km = W.text(panel, "Km", UDim2.new(0, 0, 0, 80), UDim2.new(1, 0, 0, 60), "0 km", { font = T.num, size = 56, color = T.gold, alignX = Center, z = 5, strokeThick = 4 })
	W.text(panel, "KmLabel", UDim2.new(0, 0, 0, 138), UDim2.new(1, 0, 0, 18), "ON THE SAND ROAD", { font = T.title, size = 15, color = T.muted, alignX = Center, z = 5, stroke = false })

	local tiles = W.box(panel, "Tiles", UDim2.new(0, 28, 0, 166), UDim2.new(1, -56, 0, 98), T.ink, { tr = 1, z = 3 })
	r.nights = tile(tiles, "Nights", 0, "moon", "NIGHTS")
	r.silver = tile(tiles, "Silver", 1, "silver", "SILVER EARNED")
	r.oases = tile(tiles, "Oases", 2, "pin", "OASES")

	r.lines = {}
	for i = 1, 4 do
		local col, row = (i - 1) % 2, (i - 1) // 2
		local cell = W.box(panel, "Line" .. i, UDim2.new(col * 0.5, if col == 0 then 28 else 10, 0, 276 + row * 28), UDim2.new(0.5, -38, 0, 26), T.ink, { tr = 1, z = 4 })
		local key = W.text(cell, "Key", UDim2.new(0, 0, 0, 0), UDim2.new(0.7, 0, 1, 0), "", { font = T.body, size = 18, color = T.sub, z = 5, stroke = false })
		local val = W.text(cell, "Value", UDim2.new(0.7, 0, 0, 0), UDim2.new(0.3, 0, 1, 0), "", { font = T.num, size = 19, alignX = Right, z = 5, stroke = false })
		r.lines[i] = { key = key, val = val }
	end

	W.box(panel, "Divider", UDim2.new(0, 28, 0, 340), UDim2.new(1, -56, 0, 1), T.rim, { tr = 0.85, z = 4 })
	W.image(panel, "MeritIcon", "merit", UDim2.new(0, 26, 0, 352), UDim2.new(0, 34, 0, 34), { z = 5 })
	r.rank = W.text(panel, "Rank", UDim2.new(0, 68, 0, 350), UDim2.new(0, 260, 0, 22), "", { font = T.title, size = 21, color = T.gold, z = 5 })
	r.gain = W.text(panel, "Gain", UDim2.new(1, -28, 0, 350), UDim2.new(0, 220, 0, 22), "", { font = T.num, size = 21, color = T.gold, alignX = Right, anchor = V2(1, 0), z = 5 })
	local track = W.box(panel, "Track", UDim2.new(0, 68, 0, 376), UDim2.new(1, -96, 0, 12), T.track, { corner = 6, z = 4, clip = true })
	W.stroke(track, T.ink, 2)
	r.fill = W.box(track, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(0, 0, 1, 0), T.gold, { corner = 6, z = 5 })
	r.up = W.text(panel, "Up", UDim2.new(0, 28, 0, 394), UDim2.new(1, -56, 0, 22), "", { font = T.body, size = 17, color = T.green, alignX = Center, z = 5, wrap = true, stroke = false })

	r.chips = W.box(panel, "Achieved", UDim2.new(0, 28, 0, 420), UDim2.new(1, -56, 0, 40), T.ink, { tr = 1, z = 4 })
	W.new("UIListLayout", {
		FillDirection = E.Enum.FillDirection.Horizontal,
		HorizontalAlignment = E.Enum.HorizontalAlignment.Center,
		Padding = E.UDim.new(0, 8),
	}, r.chips)

	local bh = if touch then 60 else 52
	r.home = W.button(panel, "Home", UDim2.new(0.5, -8, 1, -20), UDim2.new(0, 260, 0, bh), T.green, { anchor = V2(1, 1), corner = 14, z = 6 })
	W.text(r.home, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "RETURN TO THE HAN", { font = T.title, size = 21, alignX = Center, z = 9 })
	r.stay = W.button(panel, "Stay", UDim2.new(0.5, 8, 1, -20), UDim2.new(0, 200, 0, bh), T.tabOff, { anchor = V2(0, 1), corner = 14, z = 6 })
	W.text(r.stay, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "STAY HERE", { font = T.title, size = 21, alignX = Center, z = 9 })
	return r
end

local function clock(s)
	s = math.floor(s or 0)
	return string.format("%d:%02d", s // 60, s % 60)
end

-- put a run summary (the server's table) on the card; returns the four quiet lines for tests
function SummaryPanel.fill(r, s)
	local head = SummaryPanel.HEAD[s.how] or SummaryPanel.HEAD.lost
	r.title.Text, r.title.TextColor3 = head[1], head[2]
	r.band.BackgroundColor3 = head[3]
	r.sub.Text = if s.party and s.party > 1 then string.format("%d set out, %d %s lost", s.party, s.lost or 0, if (s.lost or 0) == 1 then "was" else "were") else "You travelled alone"
	local km = s.km or 0
	r.km.Text = if km < 10 then string.format("%.1f km", km) else string.format("%d km", math.floor(km))
	r.nights.Text = tostring(s.nights or 0)
	r.silver.Text = tostring(s.silver or 0)
	r.oases.Text = tostring(s.oases or 0)
	local lines = {
		{ "Time on the road", clock(s.time) },
		{ "Goods found", tostring(s.found or 0) },
		{ "Goods sold", tostring(s.sold or 0) },
		{ "Friends revived", tostring(s.revives or 0) },
	}
	for i, l in lines do
		r.lines[i].key.Text, r.lines[i].val.Text = l[1], l[2]
	end
	r.stay.Visible = s.how == "arrived"
	r.home.AnchorPoint = if s.how == "arrived" then V2(1, 1) else V2(0.5, 1)
	r.home.Position = if s.how == "arrived" then UDim2.new(0.5, -8, 1, -20) else UDim2.new(0.5, 0, 1, -20)
	return lines
end

return SummaryPanel
