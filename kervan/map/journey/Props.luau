-- Region 1 (Oasis Shore) props: studded blocks in the lobby palette. Fronts face -Z, like the lobby stalls.
local R = require("../lib/rbx")
local Kit = require("../lib/Kit")
local P = require("../lib/Pal")
local Rng = require("../lib/Rng")
local C = require("../props/Common")
local S = require("../props/Stations")

local CFrame, Vector3 = R.CFrame, R.Vector3
local rad = math.rad

local J = {}

-- light palm: 4-6 trunk drums and a crown of 6 two-piece fronds (about 20 parts)
function J.palm(h, seed)
	local rng = Rng.new(seed or 1)
	local k = Kit.prop("Palm")
	local n = math.max(3, math.floor(h / 2.6))
	local lx, lz = rng:range(-0.12, 0.12), rng:range(-0.12, 0.12)
	local tx, tz = 0, 0
	for i = 0, n - 1 do
		tx, tz = lx * i * i * 0.4, lz * i * i * 0.4
		local w = 1.7 - i * 0.08
		k:block(i % 2 == 0 and P.wood.l or P.camel.d, w, 2.7, w, tx, i * 2.6 + 1.35, tz, i * 23)
	end
	local top = n * 2.6
	k:block(P.palm.d, 1.9, 1.1, 1.9, tx, top + 0.3, tz, 45)
	local nf = 6
	for i = 0, nf - 1 do
		local yaw = i * 360 / nf + rng:range(-12, 12)
		local c = CFrame.new(tx, top + 0.7, tz) * CFrame.Angles(0, rad(yaw), 0) * CFrame.Angles(rad(18), 0, 0)
		local len = rng:range(4.2, 5.4)
		k:raw("Block", Vector3.new(2.2, 0.3, len + 0.2), c * CFrame.new(0, 0, -len / 2), i % 2 == 0 and P.palm.m or P.palm.l)
		c = c * CFrame.new(0, 0, -len) * CFrame.Angles(rad(-34), 0, 0)
		k:raw("Block", Vector3.new(1.5, 0.3, len * 0.75), c * CFrame.new(0, 0, -len * 0.37), P.palm.d)
	end
	if rng:next() < 0.5 then
		k:ball(P.saffron.d, 0.9, tx + 0.8, top - 0.3, tz)
		k:ball(P.madder.d, 0.8, tx - 0.6, top - 0.4, tz + 0.5)
	end
	return k
end

function J.bush(seed, s)
	local rng = Rng.new(seed or 1)
	s = s or 1
	local k = Kit.prop("Bush")
	for i = 1, rng:int(2, 4) do
		local d = rng:range(1.6, 2.8) * s
		k:ball(rng:next() < 0.5 and P.palm.m or P.palm.d, d, rng:range(-1, 1) * s, d * 0.35, rng:range(-1, 1) * s)
	end
	return k
end

function J.rock(seed, s)
	local rng = Rng.new(seed or 1)
	s = s or 1
	local k = Kit.prop("Rock")
	local w, d, h = rng:range(3, 5) * s, rng:range(2.5, 4) * s, rng:range(1.5, 3) * s
	k:chamfer(P.stone.md, w, h, d, 0, 0, 0, math.min(0.6, h * 0.25), rng:range(0, 90), P.stone.m)
	if rng:next() < 0.6 then
		k:chamfer(P.stone.m, w * 0.6, h * 0.7, d * 0.6, w * 0.35, 0, d * 0.2, 0.3, rng:range(0, 90), P.stone.l)
	end
	return k
end

function J.reeds(seed)
	local rng = Rng.new(seed or 1)
	local k = Kit.prop("Reeds")
	for i = 1, 7 do
		local h = rng:range(2.5, 4.5)
		local x, z = rng:range(-1.6, 1.6), rng:range(-1.6, 1.6)
		k:block(i % 2 == 0 and P.palm.l or P.palm.m, 0.3, h, 0.3, x, h / 2, z, rng:range(0, 90), { roll = rng:range(-8, 8), smooth = true })
		if i % 3 == 0 then
			k:block(P.wood.m, 0.45, 0.9, 0.45, x, h + 0.2, z, 0, { smooth = true })
		end
	end
	return k
end

-- mud-brick house: adobe walls, flat roof with a parapet, wooden roof beams poking out, a door and two windows
function J.house(w, d, h, seed, o)
	o = o or {}
	local rng = Rng.new(seed or 1)
	local k = Kit.prop(o.name or "MudHouse")
	local wall = o.wall or (rng:next() < 0.5 and P.adobe.m or P.adobe.ml)
	k:block(P.adobe.d, w + 0.6, 0.8, d + 0.6, 0, 0.4, 0)
	k:block(wall, w, h, d, 0, h / 2 + 0.4, 0)
	local top = h + 0.4
	k:block(P.adobe.l, w + 0.3, 0.5, d + 0.3, 0, top + 0.25, 0, 0, { smooth = true })
	for _, s in { -1, 1 } do
		k:block(wall, w + 0.3, 0.9, 0.6, 0, top + 0.95, s * (d / 2 - 0.15))
		k:block(wall, 0.6, 0.88, d - 0.9, s * (w / 2 - 0.15), top + 0.94, 0)
	end
	for i = 0, math.floor(w / 2.6) - 1 do
		local x = -w / 2 + 1.4 + i * 2.6
		if x < w / 2 - 0.8 then
			k:cylX(P.wood.m, 1.6, 0.5, x, top - 0.9, -d / 2 - 0.3, 90)
		end
	end
	local door = o.door or P.wood.d
	k:block(door, 2.8, 4.6, 0.3, 0, 0.8 + 2.3, -d / 2 - 0.1, 0, { name = "Door" })
	k:block(P.wood.l, 3.4, 0.4, 0.5, 0, 0.8 + 4.8, -d / 2 - 0.15)
	for _, s in { -1, 1 } do
		if w > 8 then
			local x = s * (w / 4 + 0.6)
			k:block(P.ink, 1.4, 1.4, 0.2, x, 0.4 + h * 0.62, -d / 2 - 0.05, 0, { smooth = true })
			k:block(P.teal.m, 1.8, 0.3, 0.4, x, 0.4 + h * 0.62 - 0.85, -d / 2 - 0.15)
		end
	end
	if o.awning then
		k:block(o.awning, w * 0.7, 0.25, 3.2, 0, 0.8 + 5.6, -d / 2 - 1.5, 0, { pitch = 12, smooth = true })
		for _, s in { -1, 1 } do
			k:cylV(P.wood.m, 5.4, 0.4, s * w * 0.33, 0.8, -d / 2 - 2.9)
		end
	end
	if o.pots then
		k:merge(C.pot(P.adobe.l, P.teal.m, 0.8), w / 2 - 1, 0.8, -d / 2 - 1.2)
		k:merge(C.pot(P.adobe.m, P.saffron.m, 0.6), w / 2 - 2.2, 0.8, -d / 2 - 1.0)
	end
	return k
end

-- low mud wall with rounded caps every few studs
function J.wall(len, h, seed)
	local rng = Rng.new(seed or 1)
	local k = Kit.prop("MudWall")
	k:block(P.adobe.ml, len, h, 1.2, 0, h / 2, 0)
	local n = math.floor(len / 6)
	for i = 0, n do
		local x = -len / 2 + i * (len / math.max(n, 1))
		k:block(P.adobe.m, 1.6, h + 0.5 + rng:range(0, 0.3), 1.6, x, (h + 0.5) / 2, 0)
	end
	return k
end

function J.fence(len, h)
	local k = Kit.prop("Fence")
	h = h or 3
	local n = math.max(1, math.floor(len / 4))
	for i = 0, n do
		local x = -len / 2 + i * len / n
		k:block(P.wood.d, 0.5, h, 0.5, x, h / 2, 0)
	end
	k:block(P.wood.l, len, 0.3, 0.25, 0, h * 0.75, 0)
	k:block(P.wood.l, len, 0.3, 0.25, 0, h * 0.4, 0)
	return k
end

-- rectangular pen of fence pieces with a gap on the -Z side
function J.pen(w, d)
	local k = Kit.prop("Pen")
	k:merge(J.fence(w), 0, 0, d / 2)
	k:merge(J.fence(d), -w / 2, 0, 0, 90)
	k:merge(J.fence(d), w / 2, 0, 0, 90)
	k:merge(J.fence(w / 2 - 2), -w / 4 - 1, 0, -d / 2)
	k:merge(J.fence(w / 2 - 2), w / 4 + 1, 0, -d / 2)
	return k
end

function J.sheep(seed)
	local rng = Rng.new(seed or 1)
	local k = Kit.prop("Sheep")
	local yaw = rng:range(0, 360)
	local f = CFrame.Angles(0, rad(yaw), 0)
	local function b(col, sx, sy, sz, x, y, z)
		k:raw("Block", Vector3.new(sx, sy, sz), f * CFrame.new(x, y, z), col)
	end
	b(P.white, 2.2, 1.5, 3.0, 0, 1.75, 0)
	b(P.cream, 1.8, 0.6, 2.6, 0, 2.7, 0)
	b(P.ink, 0.9, 1.0, 1.0, 0, 2.2, -1.8)
	for _, sx in { -0.65, 0.65 } do
		for _, sz in { -1.0, 1.0 } do
			b(P.ink, 0.4, 1.0, 0.4, sx, 0.5, sz)
		end
	end
	return k
end

-- crop rows on a darker patch
function J.field(w, d, col, seed)
	local rng = Rng.new(seed or 1)
	local k = Kit.prop("Field")
	k:block(P.sand.d, w, 0.2, d, 0, 0.1, 0, 0, { smooth = true })
	local rows = math.floor(w / 3)
	for i = 0, rows - 1 do
		local x = -w / 2 + 1.5 + i * 3
		k:block(col or (rng:next() < 0.5 and P.palm.m or P.palm.l), 1.4, 0.8 + rng:range(0, 0.4), d - 2, x, 0.6, 0)
	end
	return k
end

-- irrigation canal along Z: mud banks and water
function J.canal(len, wide)
	wide = wide or 5
	local k = Kit.prop("Canal")
	k:block(P.water, wide, 0.3, len, 0, 0.15, 0, 0, { smooth = true, name = "Water" })
	for _, s in { -1, 1 } do
		k:block(P.adobe.md, 1.4, 0.8, len, s * (wide / 2 + 0.7), 0.4, 0)
	end
	return k
end

-- wooden footbridge across the canal (canal runs along Z, bridge along X)
function J.bridge(span, width)
	width = width or 6
	local k = Kit.prop("Bridge")
	k:block(P.wood.m, span, 0.5, width, 0, 0.95, 0, 0, { name = "Deck" })
	for i = 0, math.floor(span / 1.6) do
		k:block(i % 2 == 0 and P.wood.l or P.wood.ml, 0.9, 0.12, width + 0.4, -span / 2 + 0.6 + i * 1.6, 1.26, 0, 0, { smooth = true })
	end
	for _, s in { -1, 1 } do
		k:block(P.wood.d, span, 0.4, 0.4, 0, 2.6, s * (width / 2 - 0.2))
		for _, x in { -span / 2 + 0.3, 0, span / 2 - 0.3 } do
			k:block(P.wood.d, 0.5, 2.0, 0.5, x, 1.8, s * (width / 2 - 0.2))
		end
	end
	return k
end

function J.well()
	local k = Kit.prop("Well")
	k:octo(P.stone.m, 2.4, 6, 0, 0, 0)
	k:octo(P.stone.l, 0.5, 6.6, 0, 2.4, 0)
	k:octo(P.cobalt.d, 0.12, 4.6, 0, 2.86, 0)
	for _, s in { -1, 1 } do
		k:block(P.wood.d, 0.7, 6, 0.7, s * 2.9, 3, 0)
	end
	k:cylX(P.wood.m, 6.6, 0.6, 0, 5.4, 0, 0)
	k:block(P.wood.ml, 1.2, 1.2, 1.2, 0.6, 4.3, 0)
	k:block(P.brass.m, 1.3, 0.25, 1.3, 0.6, 4.95, 0)
	k:gable(P.madder.m, 7.6, 4.6, 1.6, 0, 6.0, 0, 90, P.wood.d)
	k:merge(C.pot(P.adobe.m, P.teal.m, 0.8), 3.8, 0, 2.2)
	k:anchor("WellPoint", 0, 3, -4, 0, { Water = true })
	return k
end

-- water mill: a house beside a canal with a turning-wheel look (spoked disc on the canal side)
function J.mill()
	local k = Kit.prop("WaterMill")
	k:merge(J.house(14, 12, 10, 41, { name = "Mill", wall = P.adobe.ml }))
	k:block(P.stone.ml, 6, 0.3, 30, 10.5, 0.15, 0, 0, { smooth = true })
	k:merge(J.canal(40, 4.5), 10.5, 0, 0)
	local hub = CFrame.new(10.5, 5.2, 0)
	k:raw("Cylinder", Vector3.new(1.4, 9.6, 9.6), hub, P.wood.m)
	k:raw("Cylinder", Vector3.new(1.6, 2, 2), hub, P.wood.d)
	for i = 0, 7 do
		local c = hub * CFrame.Angles(rad(i * 45), 0, 0)
		k:raw("Block", Vector3.new(1.9, 0.5, 10.4), c, P.wood.d)
		k:raw("Block", Vector3.new(2.2, 1.4, 0.4), c * CFrame.new(0, 0, -5.0), P.wood.l)
	end
	k:cylX(P.wood.d, 4, 0.8, 8.2, 5.2, 0, 0)
	return k
end

function J.hut(seed)
	local k = Kit.prop("ShepherdHut")
	k:merge(J.house(9, 8, 7, seed or 5, { name = "Hut", wall = P.stone.ml }))
	k:block(P.wood.l, 9, 0.3, 4, 0, 6.2, -6, 0, { pitch = 14, smooth = true })
	for _, s in { -1, 1 } do
		k:cylV(P.wood.d, 6.2, 0.45, s * 4, 0, -7.6)
	end
	k:merge(C.sack(P.saffron.m), -3, 0, -6)
	k:merge(C.crate(3), 3.2, 0, -6, 20)
	return k
end

-- tall adobe dovecote tower, a landmark seen from far
function J.tower(h)
	local k = Kit.prop("Dovecote")
	k:octo(P.adobe.d, 1, 9, 0, 0, 0)
	k:octo(P.adobe.m, h, 7.6, 0, 1, 0)
	k:octo(P.adobe.l, 1.2, 8.6, 0, h + 1, 0)
	k:octo(P.adobe.m, 2.2, 5.6, 0, h + 2.2, 0)
	for i = 0, 3 do
		local y = 4 + i * (h - 4) / 4
		for j = 0, 5 do
			local a = rad(j * 60 + i * 30)
			k:block(P.ink, 0.6, 0.7, 0.2, math.cos(a) * 3.85, y, math.sin(a) * 3.85, -math.deg(a) + 90, { smooth = true })
		end
	end
	for i = 0, 3 do
		local a = rad(i * 90 + 45)
		k:ball(P.white, 0.8, math.cos(a) * 2.6, h + 4.8, math.sin(a) * 2.6)
	end
	k:block(P.wood.d, 2.6, 4, 0.3, 0, 3, -3.8, 0, { name = "Door" })
	return k
end

function J.scarecrow(seed)
	local rng = Rng.new(seed or 1)
	local k = Kit.prop("Scarecrow")
	k:block(P.wood.d, 0.5, 6, 0.5, 0, 3, 0)
	k:block(P.wood.d, 4.4, 0.4, 0.4, 0, 4.6, 0)
	k:block(rng:next() < 0.5 and P.madder.m or P.cobalt.m, 2, 2.2, 1, 0, 4.2, 0)
	k:ball(P.saffron.l, 1.4, 0, 6.2, 0)
	k:cylV(P.saffron.d, 0.3, 2.4, 0, 6.8, 0)
	k:cylV(P.saffron.d, 0.6, 1.2, 0, 7.0, 0)
	return k
end

-- signpost with one arm (front -Z): text on the board
function J.signpost(text, w)
	local k = Kit.prop("Signpost")
	w = w or 7
	k:chamfer(P.stone.m, 1.6, 0.7, 1.6, 0, 0, 0, 0.25)
	k:block(P.wood.d, 0.6, 6.5, 0.6, 0, 3.9, 0)
	S.signBoard(k, text, 0, 6.2, -0.5, w, 0)
	return k
end

-- gateway arch over the road (road along Z): two towers and a lintel with a sign facing -Z
function J.gate(text, span)
	span = span or 22
	local k = Kit.prop("Gateway")
	for _, s in { -1, 1 } do
		local x = s * (span / 2 + 2)
		k:block(P.adobe.d, 5.2, 1, 5.2, x, 0.5, 0)
		k:block(P.adobe.m, 4.4, 13, 4.4, x, 7.5, 0)
		k:block(P.adobe.l, 5.2, 0.8, 5.2, x, 14.4, 0)
		k:block(P.adobe.m, 3.6, 1.8, 3.6, x, 15.7, 0)
		k:block(P.teal.m, 4.5, 0.6, 4.5, x, 10, 0)
		k:merge(C.lantern(1, 1), x, 9.6, -2.6)
	end
	k:block(P.adobe.m, span + 2, 3, 3.6, 0, 12.5, 0)
	k:block(P.adobe.l, span + 3, 0.6, 4.2, 0, 14.3, 0)
	for i = 0, 6 do
		k:block(P.teal.m, 1.2, 1.2, 0.3, -6 + i * 2, 12.6, -1.95, 0, { roll = 45 })
	end
	S.signBoard(k, text, 0, 16.6, -1.8, math.min(18, #text * 1.1 + 2), 0)
	return k
end

-- a layered dune (long axis along X)
function J.dune(rx, rz, layers, seed)
	local rng = Rng.new(seed or 1)
	local k = Kit.prop("Dune")
	for l = 0, layers - 1 do
		local t = 1 - l / layers
		k:block(l % 2 == 0 and P.sand.m or P.sand.ml, rx * 2 * math.sqrt(t), 2.4, rz * 2 * (0.3 + 0.7 * math.sqrt(t)), l * rng:range(0.8, 2), l * 2.4 + 1.2, 0, 0, { smooth = l > 0 })
	end
	return k
end

-- flat date garden: low walls, palms in rows, a pool
function J.pond(rx, rz, seed)
	local rng = Rng.new(seed or 1)
	local k = Kit.prop("Pond")
	k:block(P.palm.d, rx * 2 + 4, 0.2, rz * 2 + 4, 0, 0.1, 0, 0, { smooth = true })
	k:block(P.water, rx * 2, 0.3, rz * 2, 0, 0.25, 0, 0, { smooth = true, name = "Water" })
	for i = 1, 6 do
		local a = rng:range(0, math.pi * 2)
		k:merge(J.reeds(i + (seed or 0)), math.cos(a) * (rx + 1.2), 0, math.sin(a) * (rz + 1.2))
	end
	return k
end

-- milestone carved with "N km" (front -Z)
function J.milestone()
	local k = Kit.prop("Milestone")
	k:chamfer(P.stone.m, 2.2, 0.6, 1.6, 0, 0, 0, 0.2)
	k:block(P.stone.l, 1.6, 3.2, 1.0, 0, 2.2, 0)
	k:block(P.stone.m, 1.8, 0.5, 1.2, 0, 4.05, 0)
	return k
end

-- lobby props passed through for chunk dressing
J.C, J.S = C, S
return J
