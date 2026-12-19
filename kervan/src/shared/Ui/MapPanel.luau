-- v46 the road map (M): a Minecraft map-item look. The whole road on one sheet of square cells; along the road it is
-- squeezed, across it stretched, so the road, the oases, the city and the dig spots all fit. MapPanel.layout is pure
-- (Lune previews and tests run it), build/setMounds/setPlayers make the GUI.
local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local Journey = require(if script then script.Parent.Parent.Journey else "../Journey")

local UDim2, V2, rgb = E.UDim2, E.Vector2.new, E.Color3.fromRGB
local floor, clamp = math.floor, math.clamp

local MapPanel = {
	COLS = 100,
	ROWS = 28,
	LAT_PER_ROW = 24,
	EDGE = { -700, 1100 },
}

MapPanel.COLOR = {
	sand = { rgb(247, 233, 163), rgb(226, 212, 148), rgb(236, 222, 156) },
	dune = rgb(205, 186, 120),
	road = rgb(151, 109, 77),
	roadEdge = rgb(128, 92, 64),
	water = rgb(64, 88, 220),
	waterLight = rgb(96, 128, 240),
	grass = rgb(88, 150, 52),
	palm = rgb(40, 110, 36),
	wood = rgb(143, 104, 60),
	stone = rgb(150, 144, 132),
	quartz = rgb(250, 246, 236),
	lapis = rgb(62, 104, 214),
	tent = rgb(176, 64, 48),
	paper = rgb(222, 204, 160),
	paperDark = rgb(170, 140, 96),
	ink = rgb(64, 44, 26),
	mark = rgb(214, 36, 30),
}

MapPanel.FONT = E.Font.fromEnum(E.Enum.Font.Arcade)

local function hash(a, b)
	local h = (a * 73856093 + b * 19349663) % 2147483647
	h = (h * 48271) % 2147483647
	return h / 2147483647
end

-- the sheet runs along the road: a column is a stretch of road (s), a row a strip beside it (lat, + right of
-- travel). The road gets a slow drawn meander; everything on the sheet follows it, so places stay beside the road.
function MapPanel.layout(sp, plan)
	local C = MapPanel.COLOR
	local cols, rows = MapPanel.COLS, MapPanel.ROWS
	local s0, s1 = MapPanel.EDGE[1], sp.length + MapPanel.EDGE[2]
	local phase = (sp.seed or 0) % 7
	local m = { cols = cols, rows = rows, grid = {}, labels = {}, ticks = {}, sp = sp }

	function m.bend(s: number): number
		local t = (s - s0) / (s1 - s0)
		return math.sin(t * math.pi * 3 + phase) * 1.6 + math.sin(t * math.pi * 7.4 + phase * 2) * 0.6
	end
	function m.cellAt(s: number, lat: number): (number, number)
		return (s - s0) / (s1 - s0) * cols, rows / 2 + m.bend(s) + lat / MapPanel.LAT_PER_ROW
	end
	function m.cell(x: number, z: number): (number, number)
		local s, lat = Journey.project(sp, { X = x, Z = z })
		return m.cellAt(s, lat)
	end
	local function put(c, r, color)
		c, r = floor(c), floor(r)
		if c >= 0 and c < cols and r >= 0 and r < rows then
			m.grid[r * cols + c] = color
		end
	end
	local at = m.cellAt

	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local n = hash(floor(c / 3), floor(r / 2)) * 0.7 + hash(c, r) * 0.3
			m.grid[r * cols + c] = if n < 0.22 then C.sand[2] elseif n > 0.8 then C.sand[3] else C.sand[1]
		end
	end

	for _, p in plan.places do
		if p.backdrop then
			local c, r = at(p.s, p.lat)
			if p.kind == "Grove" then
				put(c, r, C.palm)
				put(c + 1, r, C.grass)
			else
				put(c, r, C.dune)
				put(c + 1, r, C.dune)
				put(c, r + (if p.lat > 0 then 1 else -1), C.dune)
			end
		end
	end

	for c = 0, cols - 1 do
		local s = s0 + (c + 0.5) / cols * (s1 - s0)
		if s > -60 and s < sp.length + 60 then
			local _, r = at(s, -MapPanel.LAT_PER_ROW * 0.5)
			put(c, r, C.road)
			put(c, r + 1, C.roadEdge)
		end
	end

	for _, p in plan.buildings do
		local c, r = at(p.s, p.lat)
		local color = if p.kind == "Ruin" or p.kind == "Stones" or p.kind == "Tomb" then C.stone
			elseif p.kind == "Tent" or p.kind == "NomadCamp" then C.tent
			else C.wood
		put(c, r, color)
	end

	for _, l in plan.landmarks do
		local c, r = at(l.s, l.place.lat)
		c, r = floor(c), floor(r)
		for oc = -2, 2 do
			for orow = -2, 2 do
				local d = math.abs(oc) + math.abs(orow)
				if d <= 3 then
					put(c + oc, r + orow, if d <= 1 then (if (oc + orow) % 2 == 0 then C.water else C.waterLight) else C.grass)
				end
			end
		end
		put(c - 2, r - 2, C.palm)
		put(c + 2, r + 2, C.palm)
		table.insert(m.labels, { text = l.name, c = c + 0.5, r = r + 0.5, up = l.place.lat < 0 })
	end

	local cc, cr = at(sp.length + 50, 0)
	cc, cr = floor(cc), floor(cr)
	for oc = -2, 2 do
		for orow = -3, 3 do
			local edge = math.abs(orow) == 3 or math.abs(oc) == 2
			put(cc + oc, cr + orow, if edge then C.quartz else (if (oc + orow) % 2 == 0 then C.lapis else C.quartz))
		end
	end
	table.insert(m.labels, { text = Journey.END.title, c = cc + 2.5, r = cr - 3, up = true, right = true })

	local tc, tr = at(-40, 0)
	tc, tr = floor(tc), floor(tr)
	put(tc, tr - 2, C.tent)
	put(tc + 1, tr - 2, C.tent)
	put(tc, tr + 2, C.tent)
	put(tc - 1, tr + 2, C.tent)
	put(tc, tr - 1, C.wood)
	table.insert(m.labels, { text = "CAMP", c = tc + 0.5, r = tr + 3, left = true })

	for km = 10, floor(sp.length / Journey.KM) - 1, 10 do
		local c = at(km * Journey.KM, 0)
		table.insert(m.ticks, { km = km, c = c })
	end
	return m
end

-- cell size in screen pixels for a screen this big
function MapPanel.cellPx(vw: number, vh: number): number
	local byW = (vw * 0.94 - 24) / (MapPanel.COLS + 4)
	local byH = (vh * 0.8 - 60) / (MapPanel.ROWS + 9)
	return clamp(floor(math.min(byW, byH)), 3, 12)
end

local function label(parent, name, text, pos, size, px, o)
	o = o or {}
	local l = W.text(parent, name, pos, size, text, { anchor = o.anchor, font = MapPanel.FONT, size = px, color = o.color or MapPanel.COLOR.ink, alignX = o.alignX or E.Enum.TextXAlignment.Center, z = o.z or 14, stroke = false })
	if o.outline then
		W.new("UIStroke", { Color = o.outline, Thickness = math.max(1, floor(px / 6)), ApplyStrokeMode = E.Enum.ApplyStrokeMode.Contextual }, l)
	end
	return l
end

-- the sheet: a paper border around the grid, the title over it, the key under it
function MapPanel.build(parent, touch: boolean, m, px: number)
	local C = MapPanel.COLOR
	local gw, gh = m.cols * px, m.rows * px
	local pad = px * 2
	local head = math.max(16, px * 3)
	local foot = math.max(20, px * 4)
	local w, h = gw + pad * 2, gh + pad * 2 + head + foot
	local refs = {}
	local sheet = W.box(parent, "Map", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, w, 0, h), C.paper, { anchor = V2(0.5, 0.5), z = 10, button = true })
	W.stroke(sheet, C.paperDark, math.max(2, floor(px / 2)), 0)
	refs.sheet = sheet
	label(sheet, "Title", "THE SAND ROAD", UDim2.new(0, 0, 0, pad * 0.5), UDim2.new(1, 0, 0, head), math.max(8, floor(head * 0.55)), { z = 12 })

	local grid = W.box(sheet, "Grid", UDim2.new(0, pad, 0, pad + head), UDim2.new(0, gw, 0, gh), C.sand[1], { z = 11, clip = true })
	W.stroke(grid, C.ink, math.max(1, floor(px / 3)), 0)
	refs.grid = grid
	local n = 0
	for r = 0, m.rows - 1 do
		local c = 0
		while c < m.cols do
			local color = m.grid[r * m.cols + c]
			local run = 1
			while c + run < m.cols and m.grid[r * m.cols + c + run] == color do
				run += 1
			end
			if color ~= C.sand[1] then
				W.box(grid, "C", UDim2.new(0, c * px, 0, r * px), UDim2.new(0, run * px, 0, px), color, { z = 12 })
				n += 1
			end
			c += run
		end
	end
	refs.frames = n

	local tpx = math.max(8, floor(px * 1.2))
	for _, t in m.ticks do
		W.box(grid, "Tick", UDim2.new(0, floor(t.c) * px, 1, -px), UDim2.new(0, px, 0, px), C.ink, { z = 13 })
		label(sheet, "Km" .. t.km, t.km .. "KM", UDim2.new(0, pad + floor(t.c) * px + px / 2, 0, pad + head + gh + 2), UDim2.new(0, 60, 0, tpx + 2), tpx, { anchor = V2(0.5, 0), z = 12 })
	end
	local lpx = math.max(8, floor(px * 1.1))
	for i, l in m.labels do
		local y = if l.up then (l.r - 3.2) * px else (l.r + 2.6) * px
		local ax = if l.right then 1 elseif l.left then 0 else 0.5
		label(grid, "Place" .. i, l.text, UDim2.new(0, l.c * px, 0, y), UDim2.new(0, 200, 0, lpx + 2), lpx, { anchor = V2(ax, 0.5), alignX = if l.right then E.Enum.TextXAlignment.Right elseif l.left then E.Enum.TextXAlignment.Left else E.Enum.TextXAlignment.Center, color = C.quartz, outline = C.ink, z = 15 })
	end

	local markers = W.box(grid, "Markers", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), C.ink, { tr = 1, z = 16 })
	refs.markers = markers
	refs.mounds = {}
	refs.players = {}
	refs.px = px

	local kpx = math.max(8, floor(px * 1.15))
	local key = W.box(sheet, "Key", UDim2.new(0.5, 0, 1, -pad * 0.4), UDim2.new(1, -pad * 2, 0, foot * 0.6), C.ink, { anchor = V2(0.5, 1), tr = 1, z = 12 })
	local items = {
		{ "X", C.mark, "DIG SPOT" },
		{ nil, T.gold, "YOU" },
		{ nil, C.quartz, "OTHERS" },
		{ nil, C.water, "OASIS" },
		{ nil, C.wood, "HOUSE" },
	}
	local step = (gw - pad) / #items
	for i, it in items do
		local x = (i - 1) * step
		if it[1] then
			label(key, "KeyMark" .. i, it[1], UDim2.new(0, x, 0.5, 0), UDim2.new(0, kpx * 1.6, 0, kpx * 1.6), floor(kpx * 1.5), { anchor = V2(0, 0.5), color = it[2], outline = C.ink })
		else
			local sw = W.box(key, "KeySwatch" .. i, UDim2.new(0, x + kpx * 0.3, 0.5, 0), UDim2.new(0, kpx, 0, kpx), it[2], { anchor = V2(0, 0.5), z = 13 })
			W.stroke(sw, C.ink, 1, 0)
		end
		label(key, "KeyText" .. i, it[3], UDim2.new(0, x + kpx * 2, 0.5, 0), UDim2.new(0, step - kpx * 2, 0, kpx + 2), kpx, { anchor = V2(0, 0.5), alignX = E.Enum.TextXAlignment.Left })
	end

	local d = if touch then 40 else 30
	refs.close = W.close(sheet, "Close", UDim2.new(1, d * 0.35, 0, -d * 0.35), d, 20)
	refs.close.AnchorPoint = V2(1, 0)
	if not touch then
		label(sheet, "Hint", "M", UDim2.new(0, pad, 0, pad * 0.5), UDim2.new(0, head, 0, head), math.max(8, floor(head * 0.45)), { anchor = V2(0, 0), alignX = E.Enum.TextXAlignment.Left, color = C.paperDark, z = 12 })
	end
	return refs
end

-- the MAP button at the top right of the screen (journey HUD)
function MapPanel.button(parent, touch: boolean)
	local d = if touch then 54 else 48
	local b = W.glass(parent, "MapButton", UDim2.new(1, -14, 0, 12), UDim2.new(0, d, 0, d), { anchor = V2(1, 0), corner = 12, z = 5, button = true, tr = 0.4, rim = 1.5, rimTr = 0.5 })
	local icon = W.box(b, "Sheet", UDim2.new(0.5, 0, 0, 7), UDim2.new(0, d * 0.56, 0, d * 0.4), MapPanel.COLOR.paper, { anchor = V2(0.5, 0), z = 6 })
	W.stroke(icon, MapPanel.COLOR.paperDark, 1.5, 0)
	W.box(icon, "Road", UDim2.new(0, 0, 0.5, 0), UDim2.new(1, 0, 0, 3), MapPanel.COLOR.road, { anchor = V2(0, 0.5), z = 7 })
	W.text(icon, "X", UDim2.new(0.72, 0, 0.3, 0), UDim2.new(0, 10, 0, 10), "X", { anchor = V2(0.5, 0.5), font = MapPanel.FONT, size = 8, color = MapPanel.COLOR.mark, alignX = E.Enum.TextXAlignment.Center, z = 8, stroke = false })
	W.text(b, "Label", UDim2.new(0, 0, 1, -3), UDim2.new(1, 0, 0, 14), "MAP", { anchor = V2(0, 1), font = T.title, size = 12, alignX = E.Enum.TextXAlignment.Center, z = 7, stroke = false })
	return b
end

-- "s,lat;s,lat" (the server's Workspace.MoundMap) -> { {s, lat} }
function MapPanel.parse(text: string?): { { number } }
	local out = {}
	if type(text) ~= "string" then
		return out
	end
	for s, lat in string.gmatch(text, "(%-?[%d%.]+),(%-?[%d%.]+)") do
		table.insert(out, { tonumber(s) :: number, tonumber(lat) :: number })
	end
	return out
end

function MapPanel.setMounds(refs, m, list)
	for _, x in refs.mounds do
		x:Destroy()
	end
	table.clear(refs.mounds)
	local px = refs.px
	for i, it in list do
		local c, r = m.cellAt(it[1], it[2])
		local x = label(refs.markers, "Dig" .. i, "X", UDim2.new(0, (floor(c) + 0.5) * px, 0, (floor(r) + 0.5) * px), UDim2.new(0, px * 3, 0, px * 3), math.max(8, floor(px * 2.2)), { anchor = V2(0.5, 0.5), color = MapPanel.COLOR.mark, outline = MapPanel.COLOR.ink, z = 17 })
		table.insert(refs.mounds, x)
	end
end

-- list: { { x, z, me } }; a marker is a little diamond, yours gold and on top
function MapPanel.setPlayers(refs, m, list)
	local px = refs.px
	for i, it in list do
		local mk = refs.players[i]
		if not mk then
			mk = W.box(refs.markers, "Player" .. i, UDim2.new(), UDim2.new(0, px * 1.5, 0, px * 1.5), T.gold, { anchor = V2(0.5, 0.5), z = 18 })
			mk.Rotation = 45
			W.stroke(mk, MapPanel.COLOR.ink, math.max(1, floor(px / 3)), 0)
			refs.players[i] = mk
		end
		local c, r = m.cell(it[1], it[2])
		mk.Position = UDim2.new(0, clamp(c, 0, m.cols) * px, 0, clamp(r, 0, m.rows) * px)
		mk.BackgroundColor3 = if it[3] then T.gold else MapPanel.COLOR.quartz
		mk.ZIndex = if it[3] then 19 else 18
		mk.Visible = true
	end
	for i = #list + 1, #refs.players do
		refs.players[i].Visible = false
	end
end

return MapPanel
