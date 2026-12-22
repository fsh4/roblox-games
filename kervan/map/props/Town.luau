-- What makes the caravanserai feel like a place: tall date palms, planted beds, a shade canopy, and the town that
-- rises over its walls.
local R = require("../lib/rbx")
local Kit = require("../lib/Kit")
local P = require("../lib/Pal")
local Rng = require("../lib/Rng")
local C = require("./Common")

local Vector3 = R.Vector3

local Town = {}

-- a rounded bush out of three stacked blocks, a few blossoms on it
function Town.bush(k, x, y, z, s, seed, bloom)
	local rng = Rng.new(seed)
	k:block(P.palm.d, 3.2 * s, 1.1 * s, 3.0 * s, x, y + 0.55 * s, z, rng:range(0, 40))
	k:block(P.palm.m, 2.6 * s, 0.9 * s, 2.5 * s, x, y + 1.45 * s, z, rng:range(20, 70))
	k:block(P.palm.l, 1.7 * s, 0.6 * s, 1.6 * s, x, y + 2.1 * s, z, rng:range(0, 60))
	if bloom then
		for i = 0, 4 do
			local a = math.rad(i * 72 + rng:range(0, 40))
			k:block(bloom, 0.5 * s, 0.5 * s, 0.5 * s, x + math.cos(a) * 1.35 * s, y + (1.2 + (i % 2) * 0.7) * s, z + math.sin(a) * 1.3 * s, i * 31)
		end
	end
end

-- a stone bed with one date palm that stands well over the walls; people are about 5 studs tall, a palm 24 to 32
function Town.grandPalm(seed, s, bloom)
	local k = Kit.prop("GrandPalm")
	k:chamfer(P.stone.m, 10, 1.6, 10, 0, 0, 0, 0.5)
	k:block(P.teal.m, 10.05, 0.4, 10.05, 0, 0.95, 0)
	k:block(P.sand.d, 8.6, 0.2, 8.6, 0, 1.65, 0, 0, { smooth = true })
	k:merge(C.palm(17, seed), 0, 1.6, 0, 0, s)
	for i = 0, 3 do
		local a = math.rad(i * 90 + 45)
		Town.bush(k, math.cos(a) * 4.3, 1.7, math.sin(a) * 4.3, 0.75 + (i % 2) * 0.12, seed * 10 + i, i % 2 == 0 and bloom or nil)
	end
	return k
end

-- a corner garden: three palms of different heights leaning out of one long bed
function Town.grove(seed, bloom)
	local k = Kit.prop("Grove")
	k:chamfer(P.stone.m, 20, 1.6, 16, 0, 0, 0, 0.5)
	k:block(P.teal.m, 20.05, 0.4, 16.05, 0, 0.95, 0)
	k:block(P.sand.d, 18.6, 0.2, 14.6, 0, 1.65, 0, 0, { smooth = true })
	for i, p in { { -5, 2.5, 1.85 }, { 5.5, 1, 1.5 }, { 0.5, -3.5, 1.2 } } do
		k:merge(C.palm(17, seed + i), p[1], 1.6, p[2], i * 40, p[3])
	end
	local rng = Rng.new(seed)
	for i, p in { { -8, -5 }, { -3.5, -5.6 }, { 4.5, -5.4 }, { 8, -4.5 }, { 8.2, 5 }, { -8.2, 6 }, { 0.5, 5 } } do
		Town.bush(k, p[1], 1.7, p[2], rng:range(0.75, 1.1), seed * 7 + i, i % 2 == 0 and bloom or nil)
	end
	return k
end

-- striped shade on four posts, sagging in the middle, lanterns under it. The cloth is out of every raycast: camels find
-- their ground with one from above and used to stand on it.
function Town.canopy(w, d, h, colA, colB)
	local k = Kit.prop("Canopy")
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local x, z = sx * w / 2, sz * d / 2
			k:chamfer(P.stone.m, 2.2, 1, 2.2, x, 0, z, 0.3)
			k:octo(P.wood.d, h + 1.2, 0.9, x, 0.6, z)
			k:octo(P.brass.m, 0.35, 1.2, x, h * 0.45, z)
			k:ball(P.brass.l, 1.1, x, h + 2, z)
		end
		k:block(P.wood.m, 0.5, 0.5, d, sx * w / 2, h + 0.9, 0)
	end
	local n = 12
	local sw = w / n
	for i = 0, n - 1 do
		local x0, x1 = -w / 2 + sw * i, -w / 2 + sw * (i + 1)
		local function sag(x)
			return h + 0.9 - 2.2 * (1 - (2 * x / w) ^ 2)
		end
		local y0, y1 = sag(x0), sag(x1)
		local len = math.sqrt(sw * sw + (y1 - y0) ^ 2)
		k:block(i % 2 == 0 and colA or colB, len + 0.06, 0.22, d + 1.6, (x0 + x1) / 2, (y0 + y1) / 2, 0, 0, { roll = math.deg(math.atan2(y1 - y0, sw)), smooth = true, nc = true })
	end
	for _, sx in { -1, 1 } do
		k:merge(C.lantern(0.9, 1), sx * w * 0.25, h - 4.2, 0)
	end
	return k
end

local function windows(k, w, d, h, seed)
	local rng = Rng.new(seed)
	for y = h - 7, h * 0.45, -8 do
		for _, sz in { -1, 1 } do
			for x = -w / 2 + 4, w / 2 - 4, 6 do
				if rng:next() < 0.75 then
					local lit = rng:next() < 0.35
					if lit then
						k:neon(P.lamp, 2, 3.2, 0.3, x, y, sz * (d / 2 + 0.05))
					else
						k:block(P.ink, 2, 3.2, 0.3, x, y, sz * (d / 2 + 0.05), 0, { smooth = true })
					end
					k:block(P.stone.l, 2.8, 0.5, 0.6, x, y - 1.9, sz * (d / 2 + 0.1), 0, { smooth = true })
				end
			end
		end
	end
end

-- a tall town house: flat roof with a rim, or a turquoise dome
function Town.house(w, d, h, col, seed, dome)
	local k = Kit.prop("TownHouse")
	k:block(col.m, w, h, d, 0, h / 2, 0)
	k:block(col.d, w + 0.8, 2, d + 0.8, 0, 1, 0)
	k:block(P.stone.l, w + 1, 1.2, d + 1, 0, h + 0.4, 0)
	k:block(P.teal.m, w + 0.2, 0.8, d + 0.2, 0, h - 2, 0, 0, { smooth = true })
	windows(k, w, d, h, seed)
	if dome then
		local r = math.min(w, d) - 3
		k:octo(P.stone.l, 3, r + 1.5, 0, h + 1, 0)
		k:octo(P.cobalt.m, 0.8, r + 1.8, 0, h + 2.4, 0)
		k:ball(P.teal.m, r, 0, h + 4, 0)
		k:cylV(P.brass.m, 3, 0.7, 0, h + 3.6 + r / 2, 0)
		k:ball(P.brass.l, 1.5, 0, h + 7 + r / 2, 0)
	else
		k:block(col.l, w * 0.4, 5, d * 0.45, -w * 0.2, h + 3.4, 0)
		k:block(P.stone.l, w * 0.4 + 0.8, 0.7, d * 0.45 + 0.8, -w * 0.2, h + 6.1, 0)
	end
	return k
end

function Town.minaret(h)
	local k = Kit.prop("Minaret")
	k:block(P.stone.m, 11, 14, 11, 0, 7, 0)
	k:octo(P.stone.l, h - 14, 7, 0, 14, 0)
	for _, t in { 0.4, 0.62, 0.82 } do
		k:octo(P.teal.m, 1.4, 7.5, 0, h * t, 0)
	end
	k:octo(P.stone.m, 1.6, 11, 0, h, 0)
	k:octo(P.cobalt.m, 0.6, 11.3, 0, h + 0.5, 0)
	k:octo(P.stone.l, 7, 5, 0, h + 1.6, 0)
	k:ball(P.teal.m, 6.4, 0, h + 9.4, 0)
	k:cylV(P.brass.m, 3, 0.6, 0, h + 12, 0)
	k:ball(P.brass.l, 1.4, 0, h + 15.4, 0)
	return k
end

-- { x, z, width, depth, height, palette, dome }, around the court on its west, south and east sides
Town.HOUSES = {
	{ -106, -34, 30, 26, 34, "stone", false },
	{ -112, 2, 28, 30, 42, "adobe", true },
	{ -106, 44, 32, 28, 32, "sand", false },
	{ -92, 108, 30, 28, 38, "adobe", false },
	{ -40, 114, 34, 26, 33, "stone", true },
	{ 6, 118, 28, 28, 40, "sand", false },
	{ 48, 112, 32, 26, 34, "adobe", true },
	{ 96, 106, 30, 30, 36, "stone", false },
	{ 108, 52, 30, 28, 40, "sand", true },
	{ 106, 8, 28, 28, 33, "stone", false },
	{ 112, -34, 32, 28, 37, "adobe", false },
}
Town.MINARETS = { { -98, 76, 66 }, { 104, 80, 58 } }

function Town.skyline(put, parent)
	for i, b in Town.HOUSES do
		put(parent, Town.house(b[3], b[4], b[5], P[b[6]], 700 + i, b[7]), b[1], 0, b[2], if math.abs(b[1]) > 85 then 90 else 0)
	end
	for _, m in Town.MINARETS do
		put(parent, Town.minaret(m[3]), m[1], 0, m[2], 0)
	end
end

return Town
