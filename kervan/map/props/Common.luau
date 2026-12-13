local R = require("../lib/rbx")
local Kit = require("../lib/Kit")
local P = require("../lib/Pal")
local Rng = require("../lib/Rng")

local CFrame, Vector3 = R.CFrame, R.Vector3
local rad = math.rad

local C = {}

function C.lantern(s, hang)
	s = s or 1
	local k = Kit.prop("Lantern")
	k:block(P.brass.d, 1.2, 0.3, 1.2, 0, 0.15, 0)
	k:block(P.brass.m, 0.8, 0.2, 0.8, 0, 0.4, 0)
	k:neon(P.lamp, 0.7, 1.1, 0.7, 0, 1.05, 0, 0, { name = "LampCore" })
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		k:block(P.brass.m, 0.18, 1.3, 0.18, c[1] * 0.48, 1.0, c[2] * 0.48)
	end
	k:block(P.brass.d, 1.4, 0.3, 1.4, 0, 1.8, 0)
	k:block(P.brass.m, 0.95, 0.3, 0.95, 0, 2.1, 0)
	k:block(P.brass.l, 0.5, 0.3, 0.5, 0, 2.4, 0)
	k:ball(P.brass.l, 0.45, 0, 2.7, 0)
	if hang then
		k:block(P.brass.d, 0.14, hang, 0.14, 0, 2.9 + hang / 2, 0)
	end
	if s ~= 1 then
		local out = Kit.prop("Lantern")
		out:merge(k, 0, 0, 0, 0, s)
		return out
	end
	return k
end

function C.stepPlinth(w, d, h, trim)
	local k = Kit.prop("Plinth")
	local h1 = h * 0.5
	k:chamfer(P.stone.m, w + 1.6, h1, d + 1.6, 0, 0, 0, 0.3)
	k:chamfer(P.stone.l, w, h - h1, d, 0, h1, 0, 0.3)
	if trim ~= false then
		k:block(P.teal.m, w + 0.1, 0.3, d + 0.1, 0, h - 0.55, 0, 0, { name = "Trim" })
	end
	return k
end

function C.lampPost(h)
	h = h or 9
	local k = Kit.prop("LampPost")
	k:chamfer(P.stone.m, 2.6, 1.0, 2.6, 0, 0, 0, 0.4)
	k:chamfer(P.stone.l, 1.9, 0.8, 1.9, 0, 1.0, 0, 0.3)
	k:octo(P.wood.m, h - 2.6, 0.9, 0, 1.8, 0)
	for _, y in { 2.2, h - 2.2 } do
		k:octo(P.brass.m, 0.35, 1.2, 0, y, 0)
	end
	k:chamfer(P.stone.l, 1.5, 0.6, 1.5, 0, h - 0.8, 0, 0.2)
	k:merge(C.lantern(1), 0, h - 0.2, 0)
	return k
end

function C.crate(seed)
	local k = Kit.prop("Crate")
	k:block(P.wood.l, 2, 2, 2, 0, 1, 0)
	for _, y in { 0.25, 1.75 } do
		k:block(P.wood.m, 2.1, 0.35, 2.1, 0, y, 0)
	end
	for _, z in { -1.06, 1.06 } do
		k:block(P.wood.m, 2.3, 0.3, 0.12, 0, 1, z, 0, { roll = 45 })
	end
	for _, x in { -1.06, 1.06 } do
		k:block(P.wood.m, 0.12, 0.3, 2.3, x, 1, 0, 0, { pitch = 45 })
	end
	return k
end

function C.sack(col)
	local k = Kit.prop("Sack")
	k:block(P.sand.l, 1.5, 0.9, 1.2, 0, 0.45, 0)
	k:block(P.sand.l, 1.3, 0.4, 1.0, 0, 1.1, 0)
	k:block(P.sand.m, 0.9, 0.25, 0.7, 0, 1.42, 0)
	k:block(P.wood.d, 0.7, 0.18, 0.55, 0, 1.6, 0)
	k:block(col or P.saffron.m, 1.0, 0.3, 0.8, 0, 1.82, 0)
	k:block(col or P.saffron.m, 0.6, 0.2, 0.5, 0, 2.05, 0)
	k:block(P.sand.m, 1.55, 0.2, 1.25, 0, 0.6, 0)
	return k
end

function C.pot(body, band, h)
	h = h or 1
	local k = Kit.prop("Pot")
	body = body or P.adobe.m
	k:cylV(P.adobe.d, 0.2 * h, 0.8, 0, 0, 0)
	k:cylV(body, 0.35 * h, 1.2, 0, 0.2 * h, 0)
	k:cylV(body, 0.5 * h, 1.5, 0, 0.55 * h, 0)
	k:cylV(band or P.teal.m, 0.18, 1.54, 0, 0.75 * h, 0)
	k:cylV(body, 0.3 * h, 1.15, 0, 1.05 * h, 0)
	k:cylV(body, 0.35 * h, 0.6, 0, 1.35 * h, 0)
	k:cylV(P.adobe.l, 0.15, 0.85, 0, 1.7 * h, 0)
	return k
end

function C.barrel()
	local k = Kit.prop("Barrel")
	k:cylV(P.wood.m, 2.2, 1.8, 0, 0, 0)
	for _, y in { 0.25, 1.75 } do
		k:cylV(P.wood.d, 0.22, 1.88, 0, y, 0)
	end
	k:cylV(P.wood.l, 0.1, 1.6, 0, 2.2, 0)
	return k
end

function C.cushion(col, trim)
	local k = Kit.prop("Cushion")
	k:chamfer(col, 1.8, 0.7, 1.8, 0, 0, 0, 0.25)
	k:block(trim or P.saffron.m, 1.85, 0.15, 1.85, 0, 0.3, 0)
	for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		k:ball(trim or P.saffron.m, 0.35, c[1] * 0.9, 0.35, c[2] * 0.9)
	end
	return k
end

function C.carpet(a, b, c, w, d)
	w = w or 8
	d = d or 12
	local k = Kit.prop("Carpet")
	k:block(a, w, 0.2, d, 0, 0.1, 0, 0, { smooth = true })
	k:block(b, w - 1, 0.24, d - 1, 0, 0.12, 0, 0, { smooth = true })
	k:block(a, w - 2, 0.28, d - 2, 0, 0.14, 0, 0, { smooth = true })
	k:block(c, 3.2, 0.32, 3.2, 0, 0.16, 0, 45, { smooth = true })
	k:block(b, 1.6, 0.36, 1.6, 0, 0.18, 0, 45, { smooth = true })
	for _, sz in { -1, 1 } do
		k:block(c, 1.6, 0.32, 1.6, 0, 0.16, sz * (d / 2 - 2.6), 45, { smooth = true })
		for i = 0, math.floor(w / 0.8) - 1 do
			k:block(P.cream, 0.22, 0.12, 0.6, -w / 2 + 0.4 + i * 0.8, 0.06, sz * (d / 2 + 0.3), 0, { smooth = true, nc = true })
		end
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			k:block(c, 0.8, 0.32, 0.8, sx * (w / 2 - 1.5), 0.16, sz * (d / 2 - 1.5), 0, { smooth = true })
		end
	end
	return k
end

function C.parapet(len, th, both)
	th = th or 3
	local k = Kit.prop("Parapet")
	k:block(P.stone.l, len, 0.6, th + 0.6, 0, 0.3, 0)
	local faces = both and { -1, 1 } or { -1 }
	for _, sz in faces do
		k:block(P.teal.m, len, 0.8, 0.2, 0, -1.0, sz * (th / 2 + 0.1), 0, { name = "TileBand" })
	end
	local n = math.max(1, math.floor(len / 4 + 0.001))
	local step = len / n
	for i = 0, n - 1 do
		local x = -len / 2 + step * (i + 0.5)
		k:block(P.stone.m, 2.2, 1.4, th - 0.4, x, 1.3, 0)
		k:block(P.stone.l, 1.4, 0.8, th - 0.9, x, 2.4, 0)
		for _, sz in faces do
			k:block(P.cobalt.m, 0.45, 0.45, 0.2, x - step / 2, -1.0, sz * (th / 2 + 0.2), 0, { roll = 45 })
		end
	end
	return k
end

function C.column(h, band)
	local k = Kit.prop("Column")
	k:chamfer(P.stone.m, 2.6, 1.0, 2.6, 0, 0, 0, 0.35)
	k:octo(P.stone.l, 0.5, 2.0, 0, 1.0, 0)
	k:octo(P.stone.l, h - 3.4, 1.6, 0, 1.5, 0)
	k:octo(band or P.teal.m, 0.45, 1.75, 0, h - 3.0, 0)
	k:octo(P.stone.m, 0.35, 1.8, 0, h - 2.5, 0)
	k:block(P.stone.m, 2.3, 0.8, 2.3, 0, h - 1.75, 0)
	k:block(P.stone.l, 2.8, 0.6, 2.8, 0, h - 1.05, 0)
	k:block(P.stone.m, 2.6, 0.5, 2.6, 0, h - 0.5, 0)
	return k
end

function C.palm(h, seed)
	local rng = Rng.new(seed or 1)
	local k = Kit.prop("Palm")
	local lean = rng:range(-0.035, 0.035)
	local leanZ = rng:range(-0.035, 0.035)
	k:chamfer(P.sand.m, 3.2, 0.6, 3.2, 0, 0, 0, 0.3)
	local n = math.floor(h / 1.6)
	local tx, tz = 0, 0
	for i = 0, n - 1 do
		local y = 0.4 + i * 1.6
		tx = lean * i * i
		tz = leanZ * i * i
		local w = 1.5 - i * 0.03
		k:block(i % 2 == 0 and P.wood.l or P.camel.d, w, 1.7, w, tx, y + 0.85, tz, i * 17)
		k:block(P.wood.m, w + 0.25, 0.3, w + 0.25, tx, y + 0.15, tz, i * 17 + 45)
	end
	local top = 0.4 + n * 1.6
	k:block(P.palm.d, 1.8, 1.0, 1.8, tx, top + 0.3, tz)
	for i = 0, 2 do
		local a = rad(i * 120 + 20)
		k:ball(P.wood.m, 0.8, tx + math.cos(a) * 0.9, top - 0.2, tz + math.sin(a) * 0.9)
	end
	local function frond(yaw, len, w0, droop, col)
		local c = CFrame.new(tx, top + 0.6, tz) * CFrame.Angles(0, rad(yaw), 0) * CFrame.Angles(rad(32), 0, 0)
		local widths = { w0, w0 * 0.78, w0 * 0.5 }
		for j = 1, 3 do
			c = c * CFrame.Angles(rad(-droop * (0.5 + j * 0.5)), 0, 0)
			local seg = len / 3
			k:raw("Block", Vector3.new(widths[j], 0.28, seg + 0.2), c * CFrame.new(0, 0, -seg / 2), (j % 2 == 1) and col or P.palm.l)
			k:raw("Block", Vector3.new(0.25, 0.32, seg + 0.2), c * CFrame.new(0, 0.05, -seg / 2), P.palm.d)
			c = c * CFrame.new(0, 0, -seg)
		end
	end
	local nf = 7
	for i = 0, nf - 1 do
		frond(i * 360 / nf + rng:range(-10, 10), rng:range(8, 10), 2.4, rng:range(14, 19), P.palm.m)
	end
	for i = 0, 4 do
		frond(i * 72 + 36, 6, 1.8, 26, P.palm.d)
	end
	return k
end

local function chain(k, start, pitches, lens, thick, col)
	local c = start
	for i, p in pitches do
		c = c * CFrame.Angles(rad(p), 0, 0)
		k:raw("Block", Vector3.new(thick[i], thick[i], lens[i] + thick[i] * 0.6), c * CFrame.new(0, 0, -lens[i] / 2), col)
		c = c * CFrame.new(0, 0, -lens[i])
	end
	return c
end

function C.camel(pose, saddle, saddle2)
	saddle = saddle or P.madder.m
	saddle2 = saddle2 or P.teal.m
	local kneel = pose == "kneel"
	local k = Kit.prop(kneel and "CamelKneel" or "Camel")
	local dy = kneel and -3.4 or 0
	local hide, dark, light = P.camel.m, P.camel.d, P.camel.l
	k:chamfer(hide, 3.2, 3.0, 6.6, 0, 4.5 + dy, 0.2, 0.5)
	k:block(hide, 2.7, 0.9, 5.4, 0, 4.4 + dy, 0.2)
	k:block(hide, 2.9, 2.6, 1.4, 0, 5.9 + dy, -3.4)
	k:chamfer(hide, 2.6, 1.5, 3.0, 0, 7.4 + dy, 0.5, 0.5)
	k:chamfer(light, 1.7, 0.9, 1.9, 0, 8.6 + dy, 0.5, 0.35)
	local neckTop = chain(k, CFrame.new(0, 6.6 + dy, -3.7), { -40, 70, 40 }, { 2.6, 2.2, 1.4 }, { 1.4, 1.2, 1.1 }, hide)
	local head = neckTop * CFrame.Angles(rad(-75), 0, 0)
	k:raw("Block", Vector3.new(1.3, 1.25, 2.3), head * CFrame.new(0, 0, -0.9), hide)
	k:raw("Block", Vector3.new(1.1, 0.95, 1.0), head * CFrame.new(0, -0.2, -2.3), light)
	k:raw("Block", Vector3.new(1.0, 0.25, 0.9), head * CFrame.new(0, -0.65, -2.2), dark)
	for _, sx in { -1, 1 } do
		k:raw("Block", Vector3.new(0.25, 0.6, 0.35), head * CFrame.new(sx * 0.5, 0.85, 0.0) * CFrame.Angles(0, 0, rad(sx * -20)), dark)
		k:raw("Block", Vector3.new(0.12, 0.28, 0.28), head * CFrame.new(sx * 0.66, 0.25, -1.0), P.ink)
		k:raw("Block", Vector3.new(0.1, 0.18, 1.8), head * CFrame.new(sx * 0.67, -0.15, -1.3), saddle)
	end
	k:raw("Block", Vector3.new(1.45, 0.18, 0.18), head * CFrame.new(0, -0.15, -2.1), saddle)
	k:block(hide, 0.35, 2.2, 0.35, 0, 5.0 + dy, 3.6, 0, { pitch = -20 })
	k:block(dark, 0.45, 0.7, 0.45, 0, 3.9 + dy, 3.95, 0, { pitch = -20 })
	if kneel then
		for _, sx in { -1, 1 } do
			k:block(hide, 1.0, 0.9, 3.2, sx * 1.5, 0.45, -2.4)
			k:block(dark, 1.1, 0.7, 1.0, sx * 1.5, 0.35, -4.1)
			k:block(hide, 1.2, 1.0, 3.4, sx * 1.55, 0.5, 2.0)
			k:block(dark, 1.2, 0.8, 1.0, sx * 1.6, 0.4, 3.8)
		end
	else
		for _, leg in { { -1, -2.3, 0.95 }, { 1, -2.3, 0.95 }, { -1, 2.4, 1.15 }, { 1, 2.4, 1.15 } } do
			local x, z, t = leg[1] * 1.05, leg[2], leg[3]
			k:block(hide, t, 2.6, t, x, 3.3, z)
			k:block(dark, t + 0.15, 0.6, t + 0.15, x, 2.0, z)
			k:block(hide, t * 0.75, 1.9, t * 0.75, x, 0.9, z)
			k:block(dark, t + 0.25, 0.3, t + 0.55, x, 0.15, z - 0.12)
		end
	end
	k:block(saddle, 3.5, 0.25, 3.8, 0, 7.55 + dy, 0.4, 0, { smooth = true })
	for _, sx in { -1, 1 } do
		k:block(saddle, 0.25, 2.2, 3.8, sx * 1.72, 6.45 + dy, 0.4, 0, { smooth = true })
		k:block(saddle2, 0.28, 0.4, 3.8, sx * 1.74, 6.0 + dy, 0.4, 0, { smooth = true })
		k:block(P.saffron.m, 0.3, 0.2, 3.8, sx * 1.75, 5.45 + dy, 0.4, 0, { smooth = true })
		for i = 0, 4 do
			k:ball(P.saffron.l, 0.35, sx * 1.78, 5.2 + dy, -1.2 + i * 0.8)
		end
		k:chamfer(saddle2, 0.9, 1.5, 1.5, sx * 2.15, 4.4 + dy, 1.6, 0.3)
		k:block(P.brass.m, 0.95, 0.25, 0.3, sx * 2.15, 5.3 + dy, 1.6)
	end
	k:block(P.wood.d, 3.4, 0.25, 0.3, 0, 4.4 + dy, -0.9)
	return k
end

function C.flowerPot(seed)
	local k = Kit.prop("FlowerPot")
	k:merge(C.pot(P.adobe.m, P.cobalt.m, 0.9))
	local rng = Rng.new(seed or 3)
	for i = 0, 5 do
		local a = rad(i * 60 + rng:range(0, 30))
		k:block(P.palm.m, 0.25, 1.8, 0.25, math.cos(a) * 0.45, 2.5, math.sin(a) * 0.45, 0, { roll = -math.cos(a) * 28, pitch = math.sin(a) * 28 })
		k:block(i % 2 == 0 and P.madder.l or P.saffron.l, 0.55, 0.55, 0.55, math.cos(a) * 0.95, 3.35, math.sin(a) * 0.95, i * 20)
		k:block(P.palm.l, 0.7, 0.15, 0.35, math.cos(a) * 0.5, 2.1, math.sin(a) * 0.5, -i * 60 - 30)
	end
	return k
end

return C
