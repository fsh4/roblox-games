local Kit = require("../lib/Kit")
local P = require("../lib/Pal")
local Rng = require("../lib/Rng")
local C = require("./Common")

local A = {}

local function halfWidth(span, h)
	local r = 0.75 * span
	local q = r * r - h * h
	if q <= 0 then
		return -1
	end
	return -0.25 * span + math.sqrt(q)
end
A.halfWidth = halfWidth

function A.apex(span)
	return 0.7071 * span
end

function A.ashlar(k, x0, x1, y0, y1, z, th, seed, col, course)
	local rng = Rng.new(seed or 1)
	course = course or 2.5
	col = col or P.stone
	local rows = math.max(1, math.floor((y1 - y0) / course + 0.5))
	local ch = (y1 - y0) / rows
	for i = 0, rows - 1 do
		local x = x0 - ((i % 2 == 1) and 2.5 or 0)
		while x < x1 - 0.01 do
			local w = rng:range(4, 6.5)
			local a, b = math.max(x, x0), math.min(x + w, x1)
			x += w
			if b - a > 0.3 then
				local r = rng:next()
				local c = r < 0.18 and (col.ml or col.m) or (r > 0.88 and (col.md or col.m) or col.m)
				k:block(c, b - a, ch, th, (a + b) / 2, y0 + ch * (i + 0.5), z)
			end
		end
	end
end

function A.archBay(k, cx, y0, z, W, H, span, spring, th, o)
	o = o or {}
	local wall = o.wall or P.stone.m
	local frame = o.frame or P.stone.l
	local fw = o.frameW or 1
	local pw = (W - span) / 2
	for _, sx in { -1, 1 } do
		if pw > fw then
			k:block(wall, pw - fw, spring, th, cx + sx * (span / 2 + fw + (pw - fw) / 2), y0 + spring / 2, z)
		end
		k:block(frame, fw, spring, th + 0.4, cx + sx * (span / 2 + fw / 2), y0 + spring / 2, z)
		if o.impost then
			k:block(o.impost, fw + 0.6, 0.6, th + 0.8, cx + sx * (span / 2 + fw / 2), y0 + spring - 0.3, z)
		end
	end
	local ap = A.apex(span)
	local dh = o.rowH or math.max(0.5, math.min(1.2, span / 12))
	local rows = math.ceil(ap / dh)
	for i = 0, rows - 1 do
		local hy = (i + 0.5) * dh
		local hx = math.max(0, halfWidth(span, hy))
		local y = y0 + spring + hy
		for _, sx in { -1, 1 } do
			local w = W / 2 - hx - fw
			if w > 0.05 then
				k:block(wall, w, dh, th, cx + sx * (hx + fw + w / 2), y, z)
			end
		end
		if hx > 0.05 then
			for _, sx in { -1, 1 } do
				k:block(frame, fw, dh, th + 0.4, cx + sx * (hx + fw / 2), y, z)
			end
		else
			k:block(o.key or frame, 2 * fw + 0.4, dh, th + 0.6, cx, y, z)
		end
	end
	local top = y0 + spring + rows * dh
	if H > top - y0 + 0.05 then
		k:block(wall, W, y0 + H - top, th, cx, (top + y0 + H) / 2, z)
	end
	return top
end

function A.wall(len, h, th, seed, o)
	o = o or {}
	local k = Kit.prop("Wall")
	k:chamfer(P.stone.d, len + 0.01, 1.6, th + 1.2, 0, 0, 0, 0.4)
	A.ashlar(k, -len / 2, len / 2, 1.6, h, 0, th, seed, o.col)
	if o.parapet ~= false then
		k:merge(C.parapet(len, th, o.both), 0, h, 0)
	end
	return k
end

function A.arcade(nBays, bayW, H, depth, o)
	o = o or {}
	local k = Kit.prop("Arcade")
	local th = 2.4
	local span = bayW - 4
	local spring = H - A.apex(span) - 3.5
	local len = nBays * bayW
	k:chamfer(P.stone.m, len + 1, 0.8, depth + 1, 0, 0, depth / 2 - th / 2, 0.3)
	for i = 0, nBays - 1 do
		local cx = -len / 2 + bayW * (i + 0.5)
		A.archBay(k, cx, 0.8, 0, bayW, H - 0.8, span, spring, th, {
			wall = P.stone.m,
			frame = i % 2 == 0 and P.adobe.l or P.stone.l,
			key = P.teal.m,
			impost = P.stone.l,
			frameW = 0.9,
		})
		k:merge(C.lantern(0.8, 1.4), cx, 0.8 + spring + A.apex(span) - 3.4, 3)
	end
	k:block(P.stone.l, len + 0.4, 1.0, depth + 0.6, 0, H + 0.5, depth / 2 - th / 2)
	k:block(P.stone.d, len, 0.6, depth - th, 0, H - 0.3, depth / 2)
	if o.parapet ~= false then
		k:merge(C.parapet(len, th, false), 0, H + 1, 0)
	end
	for i = (o.skipFirst and 1 or 0), nBays do
		local x = -len / 2 + bayW * i
		k:block(P.stone.l, 1.6, H - 1, 1.0, x, 0.8 + (H - 1) / 2, -th / 2 - 0.5)
		k:block(P.teal.m, 1.7, 0.6, 1.1, x, H - 1.6, -th / 2 - 0.5)
	end
	return k
end

function A.roomFront(len, h, doors, o)
	o = o or {}
	local k = Kit.prop("RoomFront")
	local th = 2
	local col = o.col or P.adobe
	local x = -len / 2
	table.sort(doors)
	for _, dx in doors do
		local a = dx - 4
		if a > x then
			A.ashlar(k, x, a, 0, h, 0, th, math.floor(dx * 7), col)
		end
		A.archBay(k, dx, 0, 0, 8, h, 5, 5, th, { wall = col.m, frame = P.stone.l, key = P.teal.m })
		k:block(P.wood.d, 5.2, 5 + A.apex(5) - 0.6, 0.6, dx, (5 + A.apex(5) - 0.6) / 2, th / 2 + 0.6)
		k:block(P.wood.m, 2.4, 5.6, 0.4, dx - 1.25, 2.8, th / 2 + 0.25)
		k:block(P.wood.m, 2.4, 5.6, 0.4, dx + 1.25, 2.8, th / 2 + 0.25)
		k:block(P.brass.m, 0.3, 0.3, 0.3, dx - 0.4, 2.8, th / 2)
		k:block(P.brass.m, 0.3, 0.3, 0.3, dx + 0.4, 2.8, th / 2)
		k:block(P.stone.m, 6, 0.4, 2.6, dx, 0.2, -0.3)
		x = dx + 4
	end
	if x < len / 2 then
		A.ashlar(k, x, len / 2, 0, h, 0, th, 99, col)
	end
	k:block(P.stone.l, len, 0.8, th + 0.8, 0, h + 0.4, 0)
	return k
end

function A.tower(w, h)
	local k = Kit.prop("Tower")
	k:octo(P.stone.d, 2, w + 1.6, 0, 0, 0)
	local n = math.floor((h - 2) / 3)
	for i = 0, n - 1 do
		k:octo(i % 2 == 0 and P.stone.m or P.stone.l, 3, w, 0, 2 + i * 3, 0, i % 3 == 2 and 0 or 0)
	end
	local top = 2 + n * 3
	k:octo(P.teal.m, 0.8, w + 0.2, 0, top - 2.2, 0)
	k:octo(P.stone.l, 0.8, w + 1.2, 0, top, 0)
	local r = (w + 1.2) / 2 - 0.9
	for i = 0, 7 do
		local a = math.rad(i * 45 + 22.5)
		local x, z = math.cos(a) * r, math.sin(a) * r
		k:block(P.stone.m, 2.2, 1.6, 1.4, x, top + 1.6, z, -i * 45 - 22.5 + 90)
		k:block(P.stone.l, 1.4, 0.8, 1.0, x, top + 2.8, z, -i * 45 - 22.5 + 90)
	end
	k:octo(P.stone.m, 0.6, w - 1.5, 0, top + 0.8, 0)
	for i = 0, 3 do
		local a = math.rad(i * 90)
		for _, y in { h * 0.45, h * 0.75 } do
			k:block(P.ink, 0.8, 2.4, 0.4, math.cos(a) * (w / 2 + 0.05), y, math.sin(a) * (w / 2 + 0.05), -i * 90 + 90)
		end
	end
	return k
end

local function tileStrip(k, x, y0, y1, z, w, vertical)
	local n = math.floor((y1 - y0) / w)
	local step = (y1 - y0) / n
	for i = 0, n - 1 do
		local c = (i % 2 == 0) and P.teal.m or P.cobalt.m
		if vertical then
			k:block(c, w, step, 0.4, x, y0 + step * (i + 0.5), z)
			k:block(P.white, w * 0.42, w * 0.42, 0.3, x, y0 + step * (i + 0.5), z - 0.25, 0, { roll = 45 })
		else
			k:block(c, step, w, 0.4, y0 + step * (i + 0.5), x, z)
			k:block(P.white, w * 0.42, w * 0.42, 0.3, y0 + step * (i + 0.5), x, z - 0.25, 0, { roll = 45 })
		end
	end
end

local function star(k, x, y, z, s, col, core)
	k:block(col, s, s, 0.5, x, y, z)
	k:block(col, s, s, 0.5, x, y, z, 0, { roll = 45 })
	k:block(P.brass.l, s * 0.5, s * 0.5, 0.6, x, y, z - 0.1, 0, { roll = 45 })
	if core then
		k:neon(core, s * 0.28, s * 0.28, 0.7, x, y, z - 0.2)
	end
end

function A.gate()
	local k = Kit.prop("TacKapi")
	local W, H, D = 40, 50, 12
	local span, spring = 16, 17
	k:chamfer(P.stone.m, W + 6, 0.35, D + 6, 0, 0, 0, 0.1)
	local y0 = 0.35
	A.archBay(k, 0, y0, 0, W, H - y0, span, spring, D, { wall = P.stone.m, frame = P.teal.m, key = P.cobalt.m, frameW = 1.2, rowH = 1 })
	local zf = -D / 2 - 0.2
	for _, sx in { -1, 1 } do
		tileStrip(k, sx * (W / 2 - 2.5), y0, H - 5, zf, 3, true)
		k:block(P.brass.m, 0.6, H - 5 - y0, 0.5, sx * (W / 2 - 4.4), y0 + (H - 5 - y0) / 2, zf)
		for i = 0, 5 do
			local y = y0 + 1 + i * 2.6
			k:octo(i % 2 == 0 and P.teal.m or P.stone.l, 2.6, 2.0, sx * (span / 2 + 2.6), y, -D / 2 - 0.6)
		end
		k:block(P.stone.l, 3.2, 1.0, 3.2, sx * (span / 2 + 2.6), y0 + spring - 0.4, -D / 2 - 0.6)
		k:block(P.stone.m, 3.6, 1.2, 3.6, sx * (span / 2 + 2.6), y0 + 0.6, -D / 2 - 0.6)
		k:block(P.wood.m, 0.8, spring - 0.5, span / 2 - 0.4, sx * (span / 2 - 0.6), y0 + (spring - 0.5) / 2, -D / 2 + 2.4 + span / 4)
		for j = 0, 3 do
			k:block(P.brass.d, 0.9, 0.4, span / 2 - 0.4, sx * (span / 2 - 0.6), y0 + 2 + j * 4, -D / 2 + 2.4 + span / 4)
		end
		local ox = sx * (W / 2 + 0.5)
		k:octo(P.stone.l, H + 4, 3.2, ox, 0, 0)
		for i = 0, 3 do
			k:octo(P.teal.m, 0.6, 3.5, ox, 10 + i * 10, 0)
		end
		k:octo(P.stone.m, 1, 4.2, ox, H + 4, 0)
		k:octo(P.teal.m, 2.4, 2.4, ox, H + 5, 0)
		k:octo(P.brass.m, 1.2, 1.4, ox, H + 7.4, 0)
		k:ball(P.brass.l, 1.2, ox, H + 9.1, 0)
	end
	tileStrip(k, H - 3.5, -W / 2 + 1, W / 2 - 1, zf, 3, false)
	k:block(P.brass.m, W - 8, 0.6, 0.5, 0, H - 5.4, zf)
	local ap = y0 + spring + A.apex(span)
	k:block(P.cobalt.d, W - 10, H - 6 - ap - 1, 0.4, 0, (ap + 1 + H - 6) / 2, zf + 0.1)
	local py0, py1 = ap + 1, H - 6
	for i = 0, 5 do
		for j = 0, math.floor((py1 - py0) / 2.4) - 1 do
			local x = -12.5 + i * 5
			local y = py0 + 1.4 + j * 2.4
			if math.abs(x) > 4.5 or math.abs(y - (py0 + py1) / 2) > 4.2 then
				k:block((i + j) % 2 == 0 and P.teal.m or P.cobalt.l, 1.0, 1.0, 0.3, x, y, zf - 0.1, 0, { roll = 45 })
			end
		end
	end
	k:block(P.brass.m, W - 10, 0.4, 0.5, 0, py0 + 0.2, zf - 0.05)
	star(k, 0, (py0 + py1) / 2, zf - 0.3, 6, P.gold, P.lamp)
	for _, sx in { -1, 1 } do
		star(k, sx * 9.5, ap - 1.5, zf - 0.2, 3, P.teal.l, nil)
	end
	local yM = ap + 0.2
	for tier = 0, 2 do
		local nb = 7 - tier * 2
		local w = 1.8
		for i = 0, nb - 1 do
			local x = (i - (nb - 1) / 2) * w
			local zz = zf - 0.5 - tier * 0.7
			if math.abs(x) + w / 2 <= span / 2 + 2 then
				k:block(i % 2 == 0 and P.teal.l or P.stone.l, w - 0.2, 0.9, 0.8, x, yM - tier * 1.0, zz)
				k:wedge(P.stone.m, w - 0.2, 0.5, 0.6, x, yM - tier * 1.0 - 0.7, zz + 0.1, 180)
			end
		end
	end
	k:merge(C.parapet(W + 4, D, true), 0, H, 0)
	local apY = y0 + spring + A.apex(span)
	for i = 1, math.floor((H - 6) / 3) do
		local y = y0 + i * 3
		if y > apY + 1.6 then
			k:block(P.stone.ml, W, 0.25, 0.2, 0, y, D / 2 + 0.1)
		else
			local inner = span / 2 + 3
			k:block(P.stone.ml, W / 2 - inner, 0.25, 0.2, -(inner + W / 2) / 2, y, D / 2 + 0.1)
			k:block(P.stone.ml, W / 2 - inner, 0.25, 0.2, (inner + W / 2) / 2, y, D / 2 + 0.1)
		end
	end
	for _, sx in { -1, 1 } do
		k:block(P.teal.m, 1.4, spring + A.apex(span) * 0.6, 0.4, sx * (span / 2 + 2.2), y0 + (spring + A.apex(span) * 0.6) / 2, D / 2 + 0.2)
	end
	k:block(P.teal.m, span + 5.8, 1.4, 0.4, 0, y0 + spring + A.apex(span) + 0.9, D / 2 + 0.2)
	for _, sx in { -1, 1 } do
		k:block(P.teal.m, 2.6, H - 8, 0.4, sx * (W / 2 - 2.5), y0 + (H - 8) / 2 + 1, D / 2 + 0.25)
		k:block(P.brass.m, 0.5, H - 8, 0.4, sx * (W / 2 - 4.2), y0 + (H - 8) / 2 + 1, D / 2 + 0.25)
		star(k, sx * 10, H - 12, D / 2 + 0.35, 4, P.teal.m, nil)
	end
	k:block(P.teal.m, W - 2.4, 2.6, 0.4, 0, H - 5.5, D / 2 + 0.25)
	for _, sx in { -1, 1 } do
		k:block(P.brass.d, 0.4, 0.4, 2.2, sx * (span / 2 + 5.5), y0 + 12, D / 2 + 1.2)
		k:merge(C.lantern(1.1, 0.6), sx * (span / 2 + 5.5), y0 + 9, D / 2 + 2.2)
	end
	k:chamfer(P.wood.m, 14, 2.6, 0.6, 0, y0 + spring + A.apex(span) * 0.35, -D / 2 - 0.5, 0.2)
	k:block(P.brass.m, 14.4, 0.3, 0.7, 0, y0 + spring + A.apex(span) * 0.35 + 2.4, -D / 2 - 0.5)
	k:block(P.wood.d, 13, 2.0, 0.2, 0, y0 + spring + A.apex(span) * 0.35 + 1.2, -D / 2 - 0.85, 0, { name = "GateSign", sign = { text = "CARAVAN GATE", color = P.cream, max = 70 }, face = "Front" })
	for _, zz in { -D / 2 + 1.5, D / 2 - 1.5 } do
		k:merge(C.lantern(1.2, 2), 0, y0 + spring + A.apex(span) - 6.6, zz)
	end
	for _, sx in { -1, 1 } do
		k:block(P.brass.d, 0.4, 0.4, 2.2, sx * (span / 2 + 5.5), y0 + 12, -D / 2 - 1.2)
		k:merge(C.lantern(1.1, 0.6), sx * (span / 2 + 5.5), y0 + 9, -D / 2 - 2.2)
	end
	return k
end

function A.fountainWall()
	local k = Kit.prop("Cesme")
	A.archBay(k, 0, 0, 0, 8, 10, 4.4, 3.6, 1.6, { wall = P.stone.l, frame = P.teal.m, key = P.cobalt.m, frameW = 0.8 })
	k:block(P.cobalt.m, 4.4, 3.6 + A.apex(4.4), 0.4, 0, (3.6 + A.apex(4.4)) / 2, 0.6)
	for i = 0, 2 do
		for j = 0, 3 do
			k:block((i + j) % 2 == 0 and P.teal.l or P.white, 0.6, 0.6, 0.3, -1.2 + i * 1.2, 1.4 + j * 1.1, 0.4, 0, { roll = 45 })
		end
	end
	k:block(P.brass.m, 0.4, 0.4, 1.2, 0, 3.0, 0)
	k:block(P.water, 0.3, 1.3, 0.3, 0, 2.2, -0.5, 0, { tr = 0.35, nc = true, smooth = true, name = "SpoutStream" })
	k:chamfer(P.stone.m, 6, 1.4, 2.6, 0, 0, -1.8, 0.3)
	k:block(P.water, 5, 0.2, 1.6, 0, 1.35, -1.8, 0, { tr = 0.3, nc = true, smooth = true, name = "SpoutWater" })
	k:merge(C.parapet(8, 1.6, false), 0, 10, 0)
	k:anchor("DrinkSpot", 0, 1, -3.5, 0, { Interact = "Drink" })
	return k
end

function A.stair(w, rise, run, side)
	local k = Kit.prop("Stair")
	local n = math.floor(rise / 1)
	local dz = run / n
	for i = 0, n - 1 do
		k:block(i % 2 == 0 and P.stone.l or P.stone.m, w, 1, dz + 0.01, 0, i + 0.5, -run / 2 + dz * (i + 0.5))
		if i > 0 then
			k:block(P.stone.m, w, i, dz, 0, i / 2, -run / 2 + dz * (i + 0.5))
		end
	end
	if side ~= false then
		for _, sx in { -1, 1 } do
			for i = 0, n - 1, 2 do
				k:block(P.stone.d, 0.8, 2.6, dz * 2, sx * (w / 2 + 0.4), i + 1.6, -run / 2 + dz * (i + 1))
			end
		end
	end
	return k
end

function A.sideGate(text)
	local k = Kit.prop("SideGate")
	local W, H, th = 16, 18, 4
	A.archBay(k, 0, 0, 0, W, H, 8, 6, th, { wall = P.stone.m, frame = P.teal.m, key = P.cobalt.m, frameW = 1 })
	k:merge(C.parapet(W, th, true), 0, H, 0)
	for _, sx in { -1, 1 } do
		k:block(P.wood.m, 0.6, 5.6, 3.6, sx * 3.7, 2.8, -th / 2 - 1.6)
	end
	k:chamfer(P.wood.m, 7, 1.6, 0.5, 0, 12, -th / 2 - 0.3, 0.2)
	k:block(P.wood.d, 6.4, 1.2, 0.15, 0, 12.7, -th / 2 - 0.6, 0, { name = "Sign", sign = { text = text, color = P.cream, max = 40 }, face = "Front" })
	return k
end

return A

