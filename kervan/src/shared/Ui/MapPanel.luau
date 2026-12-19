-- v46 the Map item: a Minecraft map-item look. One sheet shows one square of the land, about 4 km of road with the
-- way ahead at the top; walk off its edge and the next square comes up. Sand mounds still to dig are red X.
-- MapPanel.layout is pure (Lune previews and tests run it), build/setMounds/setPlayers make the GUI.
local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")
local Journey = require(if script then script.Parent.Parent.Journey else "../Journey")

local UDim2, V2, rgb = E.UDim2, E.Vector2.new, E.Color3.fromRGB
local floor, clamp, sqrt = math.floor, math.clamp, math.sqrt

local MapPanel = {
	N = 48, -- cells a side
	CELL = 37.5, -- studs a cell: a sheet is 3 km, so the camp, every oasis and the city sit in the middle of one
}
MapPanel.SPAN = MapPanel.N * MapPanel.CELL -- road studs a sheet covers

MapPanel.COLOR = {
	sand = { rgb(247, 233, 163), rgb(232, 217, 150) },
	dune = rgb(212, 192, 124),
	road = rgb(151, 109, 77),
	water = rgb(64, 88, 220),
	waterLight = rgb(96, 128, 240),
	grass = rgb(88, 150, 52),
	palm = rgb(40, 110, 36),
	bush = rgb(110, 140, 60),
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

local STONE = { Ruin = true, Stones = true, Tomb = true, Watchtower = true, Rock = true, Cairn = true, Skull = true }
local CLOTH = { Tent = true, NomadCamp = true }
local GREEN = { Bush = true, Thorns = true, Cactus = true }

local function hash(a, b)
	local h = (a * 73856093 + b * 19349663) % 2147483647
	h = (h * 48271) % 2147483647
	return h / 2147483647
end

-- which sheet road distance s falls on (sheet k is centred on the road at k * SPAN)
function MapPanel.tileOf(sp, s: number): number
	return clamp(floor(s / MapPanel.SPAN + 0.5), 0, floor(sp.length / MapPanel.SPAN + 0.5))
end

-- sheet k: centre on the road at its middle, "up" the way the road runs across it
function MapPanel.layout(sp, plan, k: number)
	local C = MapPanel.COLOR
	local n, cs, span = MapPanel.N, MapPanel.CELL, MapPanel.SPAN
	local sMid = k * span
	local a = Journey.pointAt(sp, sMid - span / 2)
	local b = Journey.pointAt(sp, sMid + span / 2)
	local c0 = Journey.pointAt(sp, sMid)
	local dx, dz = b.X - a.X, b.Z - a.Z
	local dl = sqrt(dx * dx + dz * dz)
	local ux, uz = dx / dl, dz / dl
	local m = { n = n, k = k, grid = {}, labels = {}, from = math.max(0, sMid - span / 2), to = math.min(sp.length, sMid + span / 2) }

	function m.cell(x: number, z: number): (number, number)
		local px, pz = x - c0.X, z - c0.Z
		local ahead = px * ux + pz * uz
		local right = px * -uz + pz * ux
		return n / 2 + right / cs, n / 2 - ahead / cs
	end
	function m.cellAt(s: number, lat: number): (number, number)
		local p = Journey.at(sp, s, lat)
		return m.cell(p.X, p.Z)
	end
	function m.inside(c: number, r: number): boolean
		return c >= 0 and c < n and r >= 0 and r < n
	end
	local function put(c, r, color)
		c, r = floor(c), floor(r)
		if c >= 0 and c < n and r >= 0 and r < n then
			m.grid[r * n + c] = color
		end
	end
	local function disc(c, r, rad, color)
		local cc, rr = floor(c), floor(r)
		local R = math.ceil(rad)
		for oc = -R, R do
			for orow = -R, R do
				if oc * oc + orow * orow <= rad * rad + 0.5 then
					put(cc + oc, rr + orow, color)
				end
			end
		end
	end

	local ox, oz = floor(c0.X / cs), floor(c0.Z / cs)
	for r = 0, n - 1 do
		for c = 0, n - 1 do
			local v = hash(floor((c + ox) / 4), floor((r + oz) / 3)) * 0.75 + hash(c + ox, r + oz) * 0.25
			m.grid[r * n + c] = if v < 0.3 then C.sand[2] else C.sand[1]
		end
	end

	local near = span * 0.75
	for _, p in plan.places do
		if p.secret or p.kind == "Milestone" or p.kind == "Signpost" or math.abs(p.s - sMid) > near + (p.r or 0) then
			continue
		end
		local c, r = m.cell(p.x, p.z)
		local rad = (p.r or 0) / cs
		if p.backdrop then
			if p.kind == "Grove" then
				disc(c, r, 0.6, C.grass)
				put(c, r, C.palm)
			else
				local cc, rr = floor(c), floor(r)
				put(cc, rr, C.dune)
				put(cc + 1, rr, C.dune)
				put(cc, rr + 1, C.dune)
				put(cc + 1, rr + 1, C.dune)
				put(cc + (if (cc + rr) % 2 == 0 then 2 else -1), rr, C.dune)
			end
		elseif p.kind == "StartCamp" then
			disc(c, r, rad * 0.8, C.sand[2])
			for i = 0, 5 do
				local ang = i * math.pi / 3
				put(c + math.cos(ang) * rad * 0.5, r + math.sin(ang) * rad * 0.5, C.tent)
			end
			table.insert(m.labels, { text = p.title, c = c, r = r - rad - 1 })
		elseif p.kind == "City" then
			disc(c, r, rad, C.quartz)
			disc(c, r, rad * 0.55, C.lapis)
			table.insert(m.labels, { text = p.title, c = c, r = r - rad - 1 })
		elseif p.tier == 2 then
			disc(c, r, rad, C.grass)
			disc(c, r, rad * 0.5, C.water)
			put(c, r, C.waterLight)
			put(c - rad * 0.8, r - rad * 0.5, C.palm)
			put(c + rad * 0.7, r + rad * 0.6, C.palm)
			if p.title then
				table.insert(m.labels, { text = p.title, c = c, r = r - rad - 1 })
			end
		elseif p.tier == 1 then
			local color = if STONE[p.kind] then C.stone elseif CLOTH[p.kind] then C.tent else C.wood
			if rad >= 0.45 then
				put(c - 0.5, r - 0.5, color)
				put(c + 0.5, r - 0.5, color)
				put(c - 0.5, r + 0.5, color)
				put(c + 0.5, r + 0.5, color)
			else
				put(c, r, color)
			end
		elseif GREEN[p.kind] then
			put(c, r, C.bush)
		elseif STONE[p.kind] then
			put(c, r, C.stone)
		end
	end

	local s = sMid - near
	while s <= sMid + near do
		if s > -80 and s < sp.length + 60 then
			local p = Journey.pointAt(sp, s)
			local c, r = m.cell(p.X, p.Z)
			put(c, r, C.road)
		end
		s += 12
	end
	return m
end

-- 10.5 -> "10.5", 12 -> "12"
function MapPanel.kmText(km: number): string
	local t = string.format("%.1f", km)
	return (string.gsub(t, "%.0$", ""))
end

-- cell size in screen pixels for a screen this big (the sheet is a square, the key beside it)
function MapPanel.cellPx(vw: number, vh: number): number
	local byH = (vh * 0.92 - 24) / MapPanel.N
	local byW = (vw * 0.9 - 200) / MapPanel.N
	return clamp(floor(math.min(byH, byW)), 3, 13)
end

local function label(parent, name, text, pos, size, px, o)
	o = o or {}
	local l = W.text(parent, name, pos, size, text, { anchor = o.anchor, font = MapPanel.FONT, size = px, color = o.color or MapPanel.COLOR.ink, alignX = o.alignX or E.Enum.TextXAlignment.Center, z = o.z or 14, stroke = false, wrap = o.wrap })
	if o.outline then
		W.new("UIStroke", { Color = o.outline, Thickness = math.max(1, floor(px / 6)), ApplyStrokeMode = E.Enum.ApplyStrokeMode.Contextual }, l)
	end
	return l
end

-- the sheet: the square in a paper frame, and a paper strip beside it with the name, the km and the key
function MapPanel.build(parent, touch: boolean, m, px: number)
	local C = MapPanel.COLOR
	local g = m.n * px
	local pad = math.max(6, px)
	local side = clamp(floor(g * 0.42), 120, 190)
	local w, h = g + pad * 2 + side, g + pad * 2
	local refs = { px = px, mounds = {}, players = {} }
	local sheet = W.box(parent, "Map", UDim2.new(0.5, 0, 0.5, 0), UDim2.new(0, w, 0, h), C.paper, { anchor = V2(0.5, 0.5), z = 10, button = true })
	W.stroke(sheet, C.paperDark, math.max(2, floor(px / 2)), 0)
	refs.sheet = sheet

	local grid = W.box(sheet, "Grid", UDim2.new(0, pad, 0, pad), UDim2.new(0, g, 0, g), C.sand[1], { z = 11, clip = true })
	W.stroke(grid, C.ink, math.max(1, floor(px / 3)), 0)
	refs.grid = grid
	local count = 0
	for r = 0, m.n - 1 do
		local c = 0
		while c < m.n do
			local color = m.grid[r * m.n + c]
			local run = 1
			while c + run < m.n and m.grid[r * m.n + c + run] == color do
				run += 1
			end
			if color ~= C.sand[1] then
				W.box(grid, "C", UDim2.new(0, c * px, 0, r * px), UDim2.new(0, run * px, 0, px), color, { z = 12 })
				count += 1
			end
			c += run
		end
	end
	refs.frames = count

	local lpx = math.max(8, floor(px * 0.9))
	for i, l in m.labels do
		if l.r > -2 and l.r < m.n + 1 and l.c > -4 and l.c < m.n + 4 then
			label(grid, "Place" .. i, l.text, UDim2.new(0, clamp(l.c, 6, m.n - 6) * px, 0, clamp(l.r, 1, m.n - 1) * px), UDim2.new(0, 220, 0, lpx + 2), lpx, { anchor = V2(0.5, 0.5), color = C.quartz, outline = C.ink, z = 15 })
		end
	end

	local markers = W.box(grid, "Markers", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), C.ink, { tr = 1, z = 16 })
	refs.markers = markers

	local sx = pad * 2 + g
	local tpx = math.max(9, floor(side / 11))
	local kpx = math.max(8, floor(side / 14))
	label(sheet, "Title", "THE SAND ROAD", UDim2.new(0, sx, 0, pad + 4), UDim2.new(0, side - pad, 0, tpx * 2 + 6), tpx, { alignX = E.Enum.TextXAlignment.Left, wrap = true, z = 12 })
	local fromKm, toKm = math.max(0, m.from / Journey.KM), math.max(0, m.to / Journey.KM)
	refs.km = label(sheet, "Km", "KM " .. MapPanel.kmText(fromKm) .. " - " .. MapPanel.kmText(toKm), UDim2.new(0, sx, 0, pad + tpx * 2 + 16), UDim2.new(0, side - pad, 0, kpx + 4), kpx, { alignX = E.Enum.TextXAlignment.Left, color = C.paperDark, z = 12 })
	label(sheet, "Ahead", "^ THE WAY AHEAD", UDim2.new(0, sx, 0, pad + tpx * 2 + kpx + 26), UDim2.new(0, side - pad, 0, kpx + 4), kpx, { alignX = E.Enum.TextXAlignment.Left, color = C.paperDark, z = 12 })

	local items = {
		{ "X", C.mark, "DIG SPOT" },
		{ nil, T.gold, "YOU" },
		{ nil, C.quartz, "OTHERS" },
		{ nil, C.water, "OASIS" },
		{ nil, C.wood, "HOUSE" },
		{ nil, C.road, "ROAD" },
	}
	local rowH = kpx + 10
	local y0 = h - pad - #items * rowH
	for i, it in items do
		local y = y0 + (i - 1) * rowH + rowH / 2
		if it[1] then
			label(sheet, "KeyMark" .. i, it[1], UDim2.new(0, sx + kpx * 0.5, 0, y), UDim2.new(0, kpx * 2, 0, kpx * 2), floor(kpx * 1.5), { anchor = V2(0.5, 0.5), color = it[2], outline = C.ink, z = 13 })
		else
			local sw = W.box(sheet, "KeySwatch" .. i, UDim2.new(0, sx + kpx * 0.5, 0, y), UDim2.new(0, kpx, 0, kpx), it[2], { anchor = V2(0.5, 0.5), z = 13 })
			W.stroke(sw, C.ink, 1, 0)
		end
		label(sheet, "KeyText" .. i, it[3], UDim2.new(0, sx + kpx * 1.6, 0, y), UDim2.new(0, side - kpx * 2, 0, kpx + 2), kpx, { anchor = V2(0, 0.5), alignX = E.Enum.TextXAlignment.Left, z = 13 })
	end

	local d = if touch then 40 else 30
	refs.close = W.close(sheet, "Close", UDim2.new(1, d * 0.35, 0, -d * 0.35), d, 20)
	refs.close.AnchorPoint = V2(1, 0)
	return refs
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

-- the red X of every undug mound on this sheet
function MapPanel.setMounds(refs, m, list)
	for _, x in refs.mounds do
		x:Destroy()
	end
	table.clear(refs.mounds)
	local px = refs.px
	for i, it in list do
		local c, r = m.cellAt(it[1], it[2])
		if m.inside(c, r) then
			local x = label(refs.markers, "Dig" .. i, "X", UDim2.new(0, (floor(c) + 0.5) * px, 0, (floor(r) + 0.5) * px), UDim2.new(0, px * 3, 0, px * 3), math.max(10, floor(px * 2.4)), { anchor = V2(0.5, 0.5), color = MapPanel.COLOR.mark, outline = MapPanel.COLOR.ink, z = 17 })
			table.insert(refs.mounds, x)
		end
	end
end

-- list: { { x, z, me } }; a marker is a little diamond, yours gold and on top; off the sheet it waits at the edge
function MapPanel.setPlayers(refs, m, list)
	local px = refs.px
	for i, it in list do
		local mk = refs.players[i]
		if not mk then
			mk = W.box(refs.markers, "Player" .. i, UDim2.new(), UDim2.new(0, px * 1.6, 0, px * 1.6), T.gold, { anchor = V2(0.5, 0.5), z = 18 })
			mk.Rotation = 45
			W.stroke(mk, MapPanel.COLOR.ink, math.max(1, floor(px / 3)), 0)
			refs.players[i] = mk
		end
		local c, r = m.cell(it[1], it[2])
		mk.Position = UDim2.new(0, clamp(c, 0.5, m.n - 0.5) * px, 0, clamp(r, 0.5, m.n - 0.5) * px)
		mk.BackgroundColor3 = if it[3] then T.gold else MapPanel.COLOR.quartz
		mk.ZIndex = if it[3] then 19 else 18
		mk.Size = if m.inside(c, r) then UDim2.new(0, px * 1.6, 0, px * 1.6) else UDim2.new(0, px, 0, px)
		mk.Visible = true
	end
	for i = #list + 1, #refs.players do
		refs.players[i].Visible = false
	end
end

return MapPanel
