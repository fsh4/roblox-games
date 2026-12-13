local R = require("./lib/rbx")
local Kit = require("./lib/Kit")
local P = require("./lib/Pal")
local Rng = require("./lib/Rng")
local C = require("./props/Common")
local A = require("./props/Arch")
local S = require("./props/Stations")
local ZFix = require("./lib/ZFix")

local Instance, Vector3, CFrame, Enum = R.Instance, R.Vector3, R.CFrame, R.Enum

local Lobby = {}

local CY = 0.3
local WALL_H = 18
local SPAWN_Z = 8
local ZONE_Z = -36
local ZONE_X = { -38, -24, -10, 10, 24, 38 }

local function folder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function put(parent, prop, x, y, z, yaw, s, name)
	return Kit.build(prop, parent, CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0), s, name)
end

local function invisibleWall(parent, name, x0, z0, x1, z1)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Transparency = 1
	p.CanQuery = false
	p.Size = Vector3.new(math.max(1, math.abs(x1 - x0)), 80, math.max(1, math.abs(z1 - z0)))
	p.CFrame = CFrame.new((x0 + x1) / 2, 40, (z0 + z1) / 2)
	p.Parent = parent
end

local function ground(root)
	local f = folder(root, "Ground")
	local k = Kit.prop("Sand")
	k:block(P.sand.m, 1400, 2, 1400, 0, -1, 0)
	local rng = Rng.new(11)
	for _ = 1, 36 do
		local a = rng:range(0, math.pi * 2)
		local r = rng:range(90, 420)
		local x, z = math.cos(a) * r, math.sin(a) * r
		if not (math.abs(x) < 20 and z < -60) then
			local c = rng:next() < 0.5 and P.sand.ml or P.sand.md
			local yaw = rng:range(0, 90)
			for j = 0, 2 do
				k:block(c, rng:range(14, 30) - j * 4, 0.12 + j * 0.02, rng:range(10, 20) - j * 3, x + j * 3, 0.06 + j * 0.01, z + j * 2, yaw, { smooth = true })
			end
		end
	end
	put(f, k, 0, 0, 0, 0)
	local t = Kit.prop("PlazaFloor")
	for i = 0, 13 do
		for j = 0, 13 do
			local x = -56 + 8 * (i + 0.5)
			local z = -58 + 8 * (j + 0.5)
			local platform = z > -46 and z < -26
			local axis = math.abs(x) < 8 and z > -26 and z < SPAWN_Z
			local c
			if platform or axis then
				c = (i + j) % 2 == 0 and P.stone.l or P.stone.ml
			else
				c = (i + j) % 2 == 0 and P.stone.m or P.stone.md
			end
			t:block(c, 8, CY, 8, x, CY / 2, z)
		end
	end
	for _, z in { -46.2, -25.8 } do
		t:block(P.teal.m, 108, 0.1, 0.6, 0, CY + 0.05, z, 0, { smooth = true })
	end
	put(f, t, 0, 0, 0, 0)
end

local function walls(root)
	local f = folder(root, "Walls")
	put(f, A.wall(36, WALL_H, 4, 1, { both = true }), -38, 0, -60, 0)
	put(f, A.wall(36, WALL_H, 4, 2, { both = true }), 38, 0, -60, 0)
	put(f, A.wall(112, WALL_H, 4, 3, { both = true }), 0, 0, 56, 180)
	put(f, A.wall(116, WALL_H, 4, 4, { both = true }), 56, 0, -2, 270)
	put(f, A.wall(18, WALL_H, 4, 5, { both = true }), -56, 0, -51, 90)
	put(f, A.wall(82, WALL_H, 4, 6, { both = true }), -56, 0, 15, 90)
	put(f, A.sideGate("TRAINING TRAIL"), -56, 0, -34, 90)
	for _, sx in { -1, 1 } do
		for _, z in { -60, 56 } do
			put(f, A.tower(12, 26), sx * 56, 0, z, 0)
		end
		put(f, A.tower(8, 22), sx * 58, 0, 8, 0)
	end
	put(f, A.arcade(4, 12, 16, 12), -42, 0, 14, 270, 1, "WestArcade")
	put(f, A.arcade(4, 12, 16, 12), 42, 0, 14, 90, 1, "EastArcade")
	for _, sx in { -1, 1 } do
		put(f, A.fountainWall(), sx * 24, 0, 53, 0, 1, "Fountain")
	end
	invisibleWall(f, "GateBarrier", -10, -63, 10, -62)
end

local function zones(root)
	local f = folder(root, "CaravanZones")
	put(f, A.gate(), 0, 0, -60, 180, 1, "CaravanGate")
	local cols = {
		{ P.madder.m, P.saffron.m, P.cobalt.m },
		{ P.cobalt.m, P.saffron.m, P.madder.m },
		{ P.teal.d, P.saffron.l, P.madder.m },
		{ P.madder.d, P.cream, P.teal.m },
		{ P.plum.m, P.saffron.m, P.teal.l },
		{ P.madder.m, P.cream, P.cobalt.d },
	}
	for i, x in ZONE_X do
		local c = cols[i]
		put(f, S.caravanZone(i, c[1], c[2], c[3]), x, CY, ZONE_Z, 180, 1, "Zone" .. i)
	end
	for _, sx in { -1, 1 } do
		for _, z in { -22, -10 } do
			put(f, C.lampPost(9), sx * 7, CY, z, 0)
		end
		local k = Kit.prop("Planter")
		k:chamfer(P.stone.m, 5, 1.4, 5, 0, 0, 0, 0.4)
		k:block(P.teal.m, 5.05, 0.3, 5.05, 0, 0.9, 0)
		k:block(P.palm.d, 4.2, 0.2, 4.2, 0, 1.45, 0, 0, { smooth = true })
		k:merge(C.palm(17, sx > 0 and 4 or 9), 0, 1.4, 0)
		put(f, k, sx * 48, CY, -51, 0)
	end
end

local function plaza(root)
	local f = folder(root, "Plaza")
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 0.2, 8)
	spawn.CFrame = CFrame.new(0, CY + 0.6, SPAWN_Z)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.Material = Enum.Material.Plastic
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = root
	local m = Kit.prop("SpawnMedallion")
	m:octo(P.stone.d, 0.2, 13, 0, 0, 0, 22.5)
	m:octo(P.stone.l, 0.37, 12, 0, 0.03, 0, 22.5)
	m:octo(P.teal.m, 0.54, 10.6, 0, 0.06, 0, 22.5)
	m:octo(P.sand.l, 0.71, 9.4, 0, 0.09, 0, 22.5)
	for i = 0, 3 do
		local long = i % 2 == 0
		local y0 = long and (0.15 + i * 0.01) or (0.12 + i * 0.01)
		local top = long and (1.0 - i * 0.01) or (0.9 - i * 0.01)
		m:block(long and P.saffron.m or P.madder.m, long and 1.4 or 1.0, top - y0, long and 9.2 or 7.0, 0, (top + y0) / 2, 0, i * 45)
	end
	m:octo(P.cobalt.m, 0.92, 3.2, 0, 0.18, 0, 22.5)
	m:octo(P.brass.m, 1.09, 1.6, 0, 0.21, 0, 22.5)
	for i = 0, 7 do
		local a = math.rad(i * 45 + 22.5)
		m:block(P.brass.l, 0.6, 0.6, 0.6, math.sin(a) * 5.6, 0.54, -math.cos(a) * 5.6, 45 + i * 45)
	end
	put(f, m, 0, CY, SPAWN_Z, 0)
	put(f, S.pool(7), 0, CY, 24, 0, 1, "Pool")
	put(f, S.ustaSpot(), -13, CY, -2, 270, 1, "CaravanMaster")
	put(f, S.rankStone(), 0, CY, 45, 0, 1, "Leaderboard")
	for _, sx in { -1, 1 } do
		local k = Kit.prop("Planter")
		k:chamfer(P.stone.m, 5, 1.4, 5, 0, 0, 0, 0.4)
		k:block(P.teal.m, 5.05, 0.3, 5.05, 0, 0.9, 0)
		k:block(P.palm.d, 4.2, 0.2, 4.2, 0, 1.45, 0, 0, { smooth = true })
		k:merge(C.palm(15, sx > 0 and 2 or 6), 0, 1.4, 0)
		put(f, k, sx * 17, CY, 24, 0)
		put(f, C.lampPost(8), sx * 11, CY, 12, 0)
	end
	put(f, C.camel("stand", P.teal.m, P.madder.m), 20, CY, 36, 200, 1, "DecorCamel")
	local ball = Kit.prop("LeatherBall")
	ball:ball(P.camel.d, 1.8, 0, 0.9, 0)
	ball.parts[1].attrs = { Interact = "Ball" }
	put(f, ball, 10, CY, -4, 0)
end

local function westSide(root)
	local f = folder(root, "WestSide")
	local stable = Kit.prop("Stable")
	for i = 0, 2 do
		stable:merge(S.stableStall(i + 1), -10 + i * 10, 0, 0)
	end
	put(f, stable, -36, CY, 38, 270, 1, "Stable")
	put(f, S.camelPen(22, 14), -33, CY, 8, 270, 1, "CamelMarket")
	put(f, S.ledger(), -36, CY, -15, 270, 1, "CaravanLedger")
end

local function eastSide(root)
	local f = folder(root, "EastSide")
	put(f, S.stall("Market", P.saffron.m, P.cream, "gear", "MARKET"), 36, CY, 42, 90, 1, "Market")
	put(f, S.tailor("TAILOR"), 36, CY, 22, 90, 1, "Tailor")
	put(f, S.noticeBoard("QUEST BOARD"), 38, CY, 2, 90, 1, "QuestBoard")
	put(f, S.storyFire(), 35, CY, -18, 90, 1, "Storyteller")
end

local function outside(root)
	local f = folder(root, "Outside")
	local road = Kit.prop("CaravanRoad")
	local rng = Rng.new(21)
	road:block(P.stone.ml, 40, CY, 16, 0, CY / 2, -74)
	for i = 0, 6 do
		local z = -82 - i * 40
		road:block(i % 2 == 0 and P.sand.md or P.sand.d, 16, 0.25, 40, 0, 0.12, z - 20, 0, { smooth = true })
		for _, sx in { -1, 1 } do
			for j = 0, 9 do
				local c = (j % 2 == 0) and P.stone.m or P.stone.l
				road:block(c, 1.2, 0.7 + rng:range(0, 0.3), 3.6, sx * 8.6, 0.35, z - 2 - j * 4, rng:range(-6, 6))
			end
		end
	end
	put(f, road, 0, 0, 0, 0)
	for i = 0, 5 do
		for _, sx in { -1, 1 } do
			put(f, C.lampPost(9), sx * 11.5, 0, -92 - i * 45, 0)
		end
	end
	for _, sx in { -1, 1 } do
		put(f, C.palm(16, sx > 0 and 11 or 12), sx * 26, 0, -72, 0)
		put(f, C.palm(14, sx > 0 and 13 or 14), sx * 34, 0, -84, 0)
	end
	local tr = folder(root, "TrainingTrail")
	local path = Kit.prop("TrainingPath")
	path:block(P.sand.md, 24, 0.25, 8, -70, 0.12, -34, 0, { smooth = true })
	local cx, cz, rx, rz = -108, -34, 28, 22
	local n = 36
	for i = 0, n - 1 do
		local a0, a1 = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
		local x0, z0 = cx + math.cos(a0) * rx, cz + math.sin(a0) * rz
		local x1, z1 = cx + math.cos(a1) * rx, cz + math.sin(a1) * rz
		local len = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2) + 0.4
		local yaw = math.deg(math.atan2(x1 - x0, z1 - z0))
		path:block(i % 2 == 0 and P.sand.md or P.sand.d, 8, i % 2 == 0 and 0.25 or 0.33, len, (x0 + x1) / 2, i % 2 == 0 and 0.12 or 0.18, (z0 + z1) / 2, yaw, { smooth = true })
		if i % 4 == 2 then
			path:merge(C.lantern(0.8), x0 + math.cos(a0) * 5.5, 0, z0 + math.sin(a0) * 5.5)
		end
	end
	for _, deg in { 150, 210, 270 } do
		local a = math.rad(deg)
		local x, z = cx + math.cos(a) * rx, cz + math.sin(a) * rz
		path:merge(C.crate(), x, 0, z, deg)
		path:merge(C.sack(P.saffron.m), x + math.cos(a) * 2.6, 0, z + math.sin(a) * 2.6)
	end
	put(tr, path, 0, 0, 0, 0)
	local arch = Kit.prop("FinishArch")
	A.archBay(arch, 0, 0, 0, 14, 13, 9, 5, 2, { wall = P.stone.m, frame = P.saffron.m, key = P.madder.m })
	arch:merge(C.parapet(14, 2, true), 0, 13, 0)
	S.signBoard(arch, "BEST TIME --", 0, 17.4, 0, 7)
	put(tr, arch, cx - rx, 0, cz, 90, 1, "FinishArch")
	invisibleWall(tr, "TrainBarrierN", -146, -68, -56, -67)
	invisibleWall(tr, "TrainBarrierS", -146, 0, -56, 1)
	invisibleWall(tr, "TrainBarrierW", -147, -68, -146, 1)
end

local function horizon(root)
	local f = folder(root, "Horizon")
	local k = Kit.prop("Dunes")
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
		put(f, C.camel("stand", P.madder.m, P.saffron.m), -22 + i * 11, 16, cz, 90, 0.9, "HorizonCaravan")
	end
end

function Lobby.build(parent)
	local root = Instance.new("Model")
	root.Name = "Lobby"
	ground(root)
	walls(root)
	zones(root)
	plaza(root)
	westSide(root)
	eastSide(root)
	outside(root)
	horizon(root)
	local all = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(all, d)
		end
	end
	ZFix.resolve(all)
	root.Parent = parent
	return root
end

return Lobby
