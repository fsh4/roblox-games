local R = require("./lib/rbx")
local Kit = require("./lib/Kit")
local P = require("./lib/Pal")
local Rng = require("./lib/Rng")
local C = require("./props/Common")
local A = require("./props/Arch")
local S = require("./props/Stations")

local Instance, Vector3, CFrame, Enum = R.Instance, R.Vector3, R.CFrame, R.Enum

local Lobby = {}

local CY = 0.3
local WALL_H = 18
local ROOF = 17

local function folder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function put(parent, prop, x, y, z, yaw, s, name)
	return Kit.build(prop, parent, CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0), s, name)
end

local function slab(parent, name, col, x0, y0, z0, x1, y1, z1, o)
	local k = Kit.prop(name)
	k:box(col, x0, y0, z0, x1, y1, z1, o)
	return put(parent, k, 0, 0, 0, 0)
end

local function ground(root)
	local f = folder(root, "Ground")
	local k = Kit.prop("Sand")
	k:block(P.sand.m, 1400, 2, 1400, 0, -1, 0)
	local rng = Rng.new(11)
	for i = 1, 40 do
		local a = rng:range(0, math.pi * 2)
		local r = rng:range(120, 520)
		local x, z = math.cos(a) * r, math.sin(a) * r
		if not (math.abs(x) < 24 and z < -90) then
			local c = rng:next() < 0.5 and P.sand.ml or P.sand.md
			local yaw = rng:range(0, 90)
			for j = 0, 2 do
				k:block(c, rng:range(14, 30) - j * 4, 0.12 + j * 0.02, rng:range(10, 20) - j * 3, x + j * 3, 0.06 + j * 0.01, z + j * 2, yaw, { smooth = true })
			end
		end
	end
	put(f, k, 0, 0, 0, 0)
	local t = Kit.prop("CourtFloor")
	for i = 0, 24 do
		for j = 0, 19 do
			local x = -100 + 8 * (i + 0.5)
			local z = -98 + 8 * (j + 0.5)
			local inCourt = math.abs(x) < 64 and z < 64
			local inYard = z < -56 and math.abs(x) < 98
			if inCourt or inYard then
				local axis = math.abs(x) < 10 and z < -4
				local c
				if axis then
					c = (i + j) % 2 == 0 and P.stone.l or P.stone.ml
				else
					c = (i + j) % 2 == 0 and P.stone.m or P.stone.md
				end
				local d = math.min(8, 64 - (z - 4))
				t:block(c, 8, CY, d, x, CY / 2, z - (8 - d) / 2)
			end
		end
	end
	for _, sx in { -1, 1 } do
		t:block(P.teal.m, 0.8, 0.12, 90, sx * 10.4, CY + 0.06, -49, 0, { smooth = true })
	end
	put(f, t, 0, 0, 0, 0)
end

local function wallsAndTowers(root)
	local f = folder(root, "HanWalls")
	put(f, A.wall(80, WALL_H, 4, 1, { both = true }), -60, 0, -100, 0)
	put(f, A.wall(80, WALL_H, 4, 2, { both = true }), 60, 0, -100, 0)
	put(f, A.wall(200, WALL_H, 4, 3, { both = true }), 0, 0, 100, 180)
	put(f, A.wall(200, WALL_H, 4, 4, { both = true }), 100, 0, 0, 270)
	put(f, A.wall(12, WALL_H, 4, 5, { both = true }), -100, 0, -94, 90)
	put(f, A.wall(172, WALL_H, 4, 6, { both = true }), -100, 0, 14, 90)
	put(f, A.sideGate("ANTRENMAN YOLU"), -100, 0, -80, 90)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			put(f, A.tower(14, 28), sx * 100, 0, sz * 100, 0)
		end
	end
	for _, z in { -40, 40 } do
		put(f, A.tower(8, 22), -102, 0, z, 0)
		put(f, A.tower(8, 22), 102, 0, z, 0)
	end
	for _, x in { -50, 50 } do
		put(f, A.tower(8, 22), x, 0, 102, 0)
	end
	for _, x in { -60, 60 } do
		put(f, A.tower(8, 22), x, 0, -102, 0)
	end
end

local function roofSlab(k, x0, z0, x1, z1)
	k:box(P.stone.md, x0, ROOF - 1, z0, x1, ROOF, z1)
end

local function wings(root)
	local f = folder(root, "Wings")
	put(f, A.arcade(8, 12, 16, 13), -64, 0, -8, 270, 1, "WestArcade")
	put(f, A.arcade(2, 12, 16, 13, { parapet = false, skipFirst = true }), -64, 0, 52, 270, 1, "WestArcadeStair")
	put(f, A.arcade(10, 12, 16, 13), 64, 0, 4, 90, 1, "EastArcade")
	put(f, A.arcade(10, 12.8, 16, 13), 0, 0, 64, 0, 1, "SouthArcade")
	put(f, A.roomFront(120, 16, { -48, -24, 0, 24, 48 }), -77, 0, 4, 270, 1, "WestRooms")
	put(f, A.roomFront(120, 16, { -48, -24, 0, 24, 48 }), 77, 0, 4, 90, 1, "EastRooms")
	put(f, A.roomFront(128, 16, { -40, -16, 16, 40 }), 0, 0, 77, 0, 1, "SouthRooms")
	for _, sx in { -1, 1 } do
		put(f, A.roomFront(40, 16, { sx * -8 }), sx * 44, 0, -79, 180, 1, sx < 0 and "NorthRoomsW" or "NorthRoomsE")
		put(f, A.fountainWall(), sx * 34, 0, -77.6, 180, 1, "Cesme")
	end
	local k = Kit.prop("Roofs")
	roofSlab(k, -98, -56, -76, 64)
	roofSlab(k, 76, -56, 98, 64)
	roofSlab(k, -98, 76, 98, 98)
	roofSlab(k, -98, 64, -64, 76)
	roofSlab(k, 64, 64, 98, 76)
	for _, sx in { -1, 1 } do
		roofSlab(k, sx * 64, -98, sx * 24, -78)
		k:box(P.adobe.m, sx * 64, 0, -98, sx * 24, ROOF - 1, -82.5)
		k:box(P.stone.m, sx * 76, 0, 64, sx * 64, ROOF, 76)
		k:box(P.adobe.md, sx * 98, 0, -57, sx * 64, ROOF - 1, -56)
		k:box(P.stone.l, sx * 98, ROOF - 1, -57.4, sx * 64, ROOF + 0.4, -56)
	end
	put(f, k, 0, 0, 0, 0)
	local domes = {}
	for _, z in { -44, -20, 28, 52 } do
		table.insert(domes, { -87, z })
	end
	for _, z in { -44, -20, 4, 28, 52 } do
		table.insert(domes, { 87, z })
	end
	for _, x in { -48, -24, 0, 24, 48 } do
		table.insert(domes, { x, 87 })
	end
	table.insert(domes, { -44, -89 })
	table.insert(domes, { 44, -89 })
	for _, d in domes do
		local dk = Kit.prop("Kubbe")
		dk:octo(P.stone.m, 1.2, 10, 0, 0, 0)
		dk:octo(P.teal.m, 0.4, 10.2, 0, 1.0, 0)
		dk:octo(P.stone.l, 1.4, 8.6, 0, 1.4, 0)
		dk:octo(P.stone.l, 1.2, 7.0, 0, 2.8, 0)
		dk:octo(P.stone.ml, 1.0, 5.2, 0, 4.0, 0)
		dk:octo(P.stone.l, 0.8, 3.2, 0, 5.0, 0)
		dk:octo(P.brass.m, 0.6, 1.2, 0, 5.8, 0)
		dk:ball(P.brass.l, 0.9, 0, 6.8, 0)
		put(f, dk, d[1], ROOF, d[2], 0)
	end
	for _, sx in { -1, 1 } do
		put(f, C.parapet(34, 1.4, true), sx * 81, ROOF + 0.4, -56.7, 0)
		put(f, C.parapet(40, 1.4, false), sx * 44, ROOF, -79.3, 180)
	end
end

local function roofStair(root)
	local f = folder(root, "DamSeyir")
	put(f, A.stair(6, 17, 26, false), -61, 0, 27, 0, 1, "RoofStair")
	local k = Kit.prop("Landing")
	k:box(P.stone.m, -64, 0, 40, -58, ROOF, 64)
	k:box(P.stone.l, -64.4, ROOF - 0.6, 39.6, -57.6, ROOF + 0.01, 64)
	put(f, k, 0, 0, 0, 0)
	put(f, C.parapet(24, 0.8, true), -57.8, ROOF, 52, 90)
	local view = Kit.prop("SeyirKosesi")
	view:merge(C.carpet(P.madder.m, P.saffron.m, P.teal.m, 10, 16))
	for _, z in { -5, 0, 5 } do
		view:merge(C.cushion(z == 0 and P.cobalt.m or P.madder.l, P.saffron.l), -3, 0.36, z)
	end
	view:merge(C.lantern(0.9), 4, 0.3, -7)
	view:merge(C.lantern(0.9), 4, 0.3, 7)
	view:merge(C.pot(P.adobe.m, P.teal.m, 0.8), 4, 0.3, 0)
	put(f, view, -88, ROOF, 10, 0)
	local mark = Instance.new("Part")
	mark.Name = "SunsetSpot"
	mark.Anchored = true
	mark.CanCollide = false
	mark.Transparency = 1
	mark.Size = Vector3.new(10, 1, 16)
	mark.CFrame = CFrame.new(-88, ROOF + 0.5, 10)
	mark:SetAttribute("Interact", "SunsetView")
	mark.Parent = f
end

local function gateAndCarpets(root)
	local f = folder(root, "KervanKapisi")
	put(f, A.gate(), 0, 0, -100, 180, 1, "TacKapi")
	local cols = {
		{ P.madder.m, P.saffron.m, P.cobalt.m },
		{ P.cobalt.m, P.saffron.m, P.madder.m },
		{ P.madder.d, P.cream, P.teal.m },
		{ P.teal.d, P.saffron.l, P.madder.m },
		{ P.plum.m, P.saffron.m, P.teal.l },
		{ P.madder.m, P.cream, P.cobalt.d },
	}
	local idx = 0
	for _, z in { -84, -66 } do
		for _, x in { -14, 0, 14 } do
			idx += 1
			local c = cols[idx]
			local m = put(f, C.carpet(c[1], c[2], c[3], 8, 12), x, CY, z, 0, 1, "Carpet" .. idx)
			local pad = Instance.new("Part")
			pad.Name = "CarpetZone"
			pad.Anchored = true
			pad.CanCollide = false
			pad.Transparency = 1
			pad.Size = Vector3.new(8, 4, 12)
			pad.CFrame = CFrame.new(x, CY + 2, z)
			pad:SetAttribute("CarpetIndex", idx)
			pad.Parent = m
			put(f, S.carpetPost(idx), x + 5.4, CY, z - 4.5, 180, 1, "CarpetPost" .. idx)
		end
	end
	for _, sx in { -1, 1 } do
		for _, z in { -50, -34 } do
			put(f, C.lampPost(9), sx * 13.5, CY, z, 0)
		end
	end
end

local function center(root)
	local f = folder(root, "OrtaAvlu")
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 0.4, 10)
	spawn.CFrame = CFrame.new(0, CY + 0.2, -20)
	spawn.Color = P.teal.m
	spawn.Material = Enum.Material.Plastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = root
	local ring = Kit.prop("SpawnRing")
	for i = 0, 7 do
		local a = i * 45
		ring:block(P.stone.l, 5.2, 0.5, 1.2, math.cos(math.rad(a)) * 6.4, 0.25, math.sin(math.rad(a)) * 6.4, 90 - a)
	end
	ring:block(P.white, 3, 0.45, 3, 0, 0.22, 0, 45, { smooth = true })
	put(f, ring, 0, CY, -20, 0)
	put(f, S.pool(13), 0, CY, 12, 0, 1, "Havuz")
	put(f, S.ustaSpot(), -12, CY, -16, 270, 1, "Usta")
	put(f, S.rankStone(), 0, CY, 48, 0, 1, "SiralamaTasi")
	for _, p in { { -26, 30 }, { 26, 30 }, { -26, -40 }, { 26, -40 } } do
		local k = Kit.prop("Planter")
		k:chamfer(P.stone.m, 5, 1.4, 5, 0, 0, 0, 0.4)
		k:block(P.teal.m, 5.05, 0.3, 5.05, 0, 0.9, 0)
		k:block(P.palm.d, 4.2, 0.2, 4.2, 0, 1.45, 0, 0, { smooth = true })
		k:merge(C.palm(16, math.floor(p[1] * 3 + p[2])), 0, 1.4, 0)
		put(f, k, p[1], CY, p[2], 0)
	end
	for _, p in { { 18, 0, 70, "kneel", P.madder.m, P.teal.m }, { 24, -14, 180, "kneel", P.cobalt.m, P.saffron.m }, { -22, 8, 20, "stand", P.teal.m, P.madder.m } } do
		put(f, C.camel(p[4], p[5], p[6]), p[1], CY, p[2], p[3], 1, "SusDevesi")
	end
	local ball = Kit.prop("DeriTop")
	ball:ball(P.camel.d, 1.8, 0, 0.9, 0)
	ball.parts[1].attrs = { Interact = "Ball" }
	put(f, ball, 14, CY, -28, 0)
	for _, p in { { -9, 31, 0 }, { 9, 31, 0 } } do
		local b = Kit.prop("Bench")
		b:chamfer(P.stone.m, 6, 1.6, 2, 0, 0, 0, 0.3)
		b:block(P.teal.m, 6.05, 0.25, 2.05, 0, 1.2, 0)
		put(f, b, p[1], CY, p[2], p[3])
	end
	for _, p in { { -18, -2 }, { 18, -2 }, { -18, 28 }, { 18, 28 } } do
		put(f, C.lampPost(8), p[1], CY, p[2], 0)
	end
end

local function westBand(root)
	local f = folder(root, "BatiKanat")
	local stable = Kit.prop("Ahir")
	for i = 0, 3 do
		stable:merge(S.stableStall(i + 1), -15 + i * 10, 0, 0)
	end
	put(f, stable, -50, CY, 42, 270, 1, "Ahir")
	put(f, S.camelPen(), -52, CY, -5, 270, 1, "DevePazari")
	put(f, S.ledger(), -55, CY, -38, 270, 1, "KervanDefteri")
	put(f, C.crate(), -46, CY, -48, 10)
	put(f, C.barrel(), -48, CY, -51, 0)
	put(f, C.sack(P.madder.m), -44, CY, -51, 0)
end

local function eastBand(root)
	local f = folder(root, "DoguKanat")
	put(f, S.stall("Pazar", P.saffron.m, P.cream, "gear", "PAZAR"), 54, CY, 48, 90, 1, "Pazar")
	put(f, S.stall("Baharat", P.teal.m, P.cream, "spice", "PAZAR"), 54, CY, 32, 90, 1, "Pazar2")
	put(f, S.tailor("TERZİ"), 54, CY, 10, 90, 1, "Terzi")
	put(f, S.noticeBoard("GÖREV PANOSU"), 56, CY, -18, 90, 1, "GorevPanosu")
	put(f, S.storyFire(), 80, CY, -80, 135, 1, "Hikayeci")
	put(f, C.palm(18, 7), 92, CY, -92, 0)
	put(f, C.palm(15, 8), 70, CY, -95, 0)
	for _, p in { { 46, 40, 0 }, { 46, 22, 30 } } do
		put(f, C.crate(), p[1], CY, p[2], p[3])
		put(f, C.pot(P.adobe.m, P.cobalt.m, 1), p[1] + 0.5, CY, p[2] + 3, 0)
	end
	local nw = folder(root, "AntrenmanAvlusu")
	put(nw, C.palm(17, 3), -92, CY, -92, 0)
	put(nw, C.palm(14, 5), -72, CY, -95, 0)
	put(nw, C.lampPost(9), -88, CY, -70, 0)
	put(nw, C.lampPost(9), -88, CY, -90, 0)
	local cargo = Kit.prop("CargoDrill")
	cargo:merge(C.crate(), 0, 0, 0, 5)
	cargo:merge(C.crate(), 2.3, 0, 0.2, -8)
	cargo:merge(C.crate(), 1.1, 2, 0, 20)
	cargo:merge(C.sack(P.saffron.m), -2, 0, 1)
	cargo:merge(C.barrel(), 4.5, 0, 1)
	put(nw, cargo, -80, CY, -64, 30)
end

local function outside(root)
	local f = folder(root, "Disari")
	local road = Kit.prop("KervanYolu")
	local rng = Rng.new(21)
	road:block(P.stone.ml, 48, CY, 24, 0, CY / 2, -118)
	for i = 0, 7 do
		local z = -130 - i * 40
		road:block(i % 2 == 0 and P.sand.md or P.sand.d, 16, 0.25, 40, 0, 0.12, z - 20, 0, { smooth = true })
		for _, sx in { -1, 1 } do
			for j = 0, 9 do
				local c = (j % 2 == 0) and P.stone.m or P.stone.l
				road:block(c, 1.2, 0.7 + rng:range(0, 0.3), 3.6, sx * 8.6, 0.35, z - 2 - j * 4, rng:range(-6, 6))
			end
		end
	end
	put(f, road, 0, 0, 0, 0)
	for i = 0, 6 do
		for _, sx in { -1, 1 } do
			put(f, C.lampPost(9), sx * 11.5, 0, -140 - i * 45, 0)
		end
	end
	for _, sx in { -1, 1 } do
		for _, z in { -110, -126 } do
			local k = Kit.prop("GateYard")
			k:merge(C.palm(15, math.floor(z * sx)), 0, 0, 0)
			put(f, k, sx * 30, 0, z, 0)
		end
	end
	local pad = Kit.prop("YolOnizleme")
	pad:merge(C.stepPlinth(14, 14, 0.8))
	pad:neon(P.lamp, 13.4, 0.1, 0.4, 0, 0.85, -6.8)
	pad:neon(P.lamp, 13.4, 0.1, 0.4, 0, 0.85, 6.8)
	pad:neon(P.lamp, 0.4, 0.1, 13.4, -6.8, 0.85, 0)
	pad:neon(P.lamp, 0.4, 0.1, 13.4, 6.8, 0.85, 0)
	S.signBoard(pad, "YOL ÖNİZLEME (TEST)", 0, 6, 7.4, 9)
	pad:octo(P.wood.d, 6.2, 0.6, -5, 0.8, 7.4)
	pad:octo(P.wood.d, 6.2, 0.6, 5, 0.8, 7.4)
	local padModel = put(f, pad, 34, 0, -170, 0, 1, "YolOnizlemePad")
	local trig = Instance.new("Part")
	trig.Name = "YolOnizlemePad"
	trig.Anchored = true
	trig.CanCollide = false
	trig.Transparency = 1
	trig.Size = Vector3.new(12, 2, 12)
	trig.CFrame = CFrame.new(34, 1.8, -170)
	trig:SetAttribute("TeleportTo", "RoadPreview")
	trig.Parent = padModel
	local link = Kit.prop("YanYol")
	link:block(P.sand.md, 18, 0.25, 10, 0, 0.12, 0, 0, { smooth = true })
	put(f, link, 19, 0, -170, 0)
	local tr = folder(root, "AntrenmanYolu")
	local path = Kit.prop("AntrenmanPatika")
	path:block(P.sand.md, 40, 0.25, 8, -122, 0.12, -80, 0, { smooth = true })
	local cx, cz, rx, rz = -190, -80, 46, 34
	local n = 40
	for i = 0, n - 1 do
		local a0, a1 = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
		local x0, z0 = cx + math.cos(a0) * rx, cz + math.sin(a0) * rz
		local x1, z1 = cx + math.cos(a1) * rx, cz + math.sin(a1) * rz
		local len = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2) + 0.4
		local yaw = math.deg(math.atan2(x1 - x0, z1 - z0))
		path:block(i % 2 == 0 and P.sand.md or P.sand.d, 9, 0.25, len, (x0 + x1) / 2, 0.12, (z0 + z1) / 2, yaw - 90 + 90, { smooth = true })
		if i % 4 == 0 then
			local ox, oz = math.cos(a0) * 6, math.sin(a0) * 6
			path:merge(C.lantern(0.8), x0 + ox, 0, z0 + oz)
		end
	end
	for k2 = 0, 2 do
		local a = math.rad(200 + k2 * 55)
		local x, z = cx + math.cos(a) * rx, cz + math.sin(a) * rz
		for j = -1, 1 do
			path:merge(C.crate(), x + j * 2.6 * math.sin(a), 0, z - j * 2.6 * math.cos(a) * -1, 0)
		end
	end
	put(tr, path, 0, 0, 0, 0)
	local arch = Kit.prop("BitisKemeri")
	A.archBay(arch, 0, 0, 0, 16, 14, 10, 5, 2, { wall = P.stone.m, frame = P.saffron.m, key = P.madder.m })
	arch:merge(C.parapet(16, 2, true), 0, 14, 0)
	S.signBoard(arch, "REKOR: --", 0, 18.2, 0, 7)
	put(tr, arch, cx + rx, 0, cz, 90, 1, "BitisKemeri")
	local oasis = folder(root, "Vaha")
	local ok = Kit.prop("Vaha")
	local R0 = 18
	for i = 0, 15 do
		local a = math.rad(i * 22.5)
		ok:chamfer(i % 3 == 0 and P.stone.m or P.sand.l, 7.6, 1.2, 3, math.cos(a) * R0, 0, math.sin(a) * R0, 0.4, 90 - i * 22.5)
	end
	ok:block(P.teal.d, R0 * 2 - 2, 0.3, R0 * 2 - 2, 0, 0.15, 0, 0, { smooth = true })
	ok:raw("Block", Vector3.new(R0 * 1.95, 0.3, R0 * 1.95), Kit.cf(0, 0.7, 0, 0), P.water, { tr = 0.25, nc = true, smooth = true })
	ok:raw("Block", Vector3.new(R0 * 1.95, 0.3, R0 * 1.95), Kit.cf(0, 0.7, 0, 45), P.water, { tr = 0.25, nc = true, smooth = true })
	local orng = Rng.new(5)
	for i = 0, 8 do
		local a = math.rad(i * 40 + 10)
		local r = R0 + orng:range(5, 11)
		ok:merge(C.palm(orng:range(14, 22), i + 30), math.cos(a) * r, 0, math.sin(a) * r)
	end
	ok:merge(C.camel("kneel", P.madder.m, P.teal.m), 30, 0, -6, 200)
	ok:merge(C.camel("stand", P.cobalt.m, P.saffron.m), -28, 0, 14, 40)
	put(oasis, ok, 190, 0, 40, 0)
end

local function horizon(root)
	local f = folder(root, "Ufuk")
	local k = Kit.prop("Kumtepeleri")
	local rng = Rng.new(33)
	local n = 26
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2 + rng:range(-0.05, 0.05)
		local x, z = math.cos(a) * rng:range(340, 470), math.sin(a) * rng:range(340, 470)
		if not (math.abs(x) < 70 and z < 0) then
			local rx, rz = rng:range(60, 110), rng:range(40, 80)
			local layers = rng:int(7, 12)
			local yaw = math.deg(a) + rng:range(-20, 20)
			for l = 0, layers - 1 do
				local t = 1 - l / layers
				local c = (l % 2 == 0) and P.sand.m or P.sand.ml
				k:block(c, rx * 2 * math.sqrt(t), 2.5, rz * 2 * (0.3 + 0.7 * math.sqrt(t)), x + l * 1.5, l * 2.5 + 1.25, z, yaw)
			end
		end
	end
	for _, m in { { -420, -300, 70, 1 }, { 440, -220, 56, 2 }, { -360, 330, 48, 3 } } do
		local x, z, h = m[1], m[2], m[3]
		local ws = { 1.0, 0.94, 0.9, 0.86 }
		for l = 0, 3 do
			local w = 110 * ws[l + 1] * (h / 70)
			k:block(l % 2 == 0 and P.adobe.m or P.adobe.l, w, h / 4, w * 0.62, x, h / 8 + l * h / 4, z, m[4] * 20)
		end
		k:block(P.adobe.d, 120 * (h / 70), 3, 120 * 0.66 * (h / 70), x, 1.5, z, m[4] * 20)
	end
	local cz = -400
	k:block(P.sand.ml, 160, 10, 40, 0, 5, cz, 0)
	k:block(P.sand.m, 110, 6, 28, 0, 13, cz, 0)
	put(f, k, 0, 0, 0, 0)
	for i = 0, 4 do
		put(f, C.camel("stand", P.madder.m, P.saffron.m), -22 + i * 11, 16, cz, 90, 0.9, "UfukKatari")
	end
	local barrier = Kit.prop("HorizonBarrier")
	local B = 300
	for _, s in { { 0, -B, 2 * B, 4 }, { 0, B, 2 * B, 4 }, { -B, 0, 4, 2 * B }, { B, 0, 4, 2 * B } } do
		barrier:raw("Block", Vector3.new(s[3], 80, s[4]), CFrame.new(s[1], 40, s[2]), P.sand.m, { tr = 1 })
	end
	put(f, barrier, 0, 0, 0, 0)
end

function Lobby.build(parent)
	local root = Instance.new("Model")
	root.Name = "Lobby"
	ground(root)
	wallsAndTowers(root)
	wings(root)
	roofStair(root)
	gateAndCarpets(root)
	center(root)
	westBand(root)
	eastBand(root)
	outside(root)
	horizon(root)
	root.Parent = parent
	return root
end

return Lobby
