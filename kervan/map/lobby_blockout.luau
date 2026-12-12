local R = require("./lib/rbx")
local Brick = require("./lib/Brick")
local Blockout = require("./lib/Blockout")
local Palette = require("./lib/Palette")

local B = Palette.Blockout
local Vector3, CFrame = R.Vector3, R.CFrame

local FLOOR = 2
local WALL = 2
local DOOR_W = 12
local DOOR_H = 12

local function wallSplit(model, name, color, axis, fixed0, fixed1, from, to, y0, y1, gapCenter, gapWidth, gapTop)
	local function seg(a, b, ya, yb, suffix)
		if b - a < 0.05 or yb - ya < 0.05 then
			return
		end
		if axis == "x" then
			Blockout.add(model, name .. suffix, color, a, ya, fixed0, b, yb, fixed1)
		else
			Blockout.add(model, name .. suffix, color, fixed0, ya, a, fixed1, yb, b)
		end
	end
	if not gapCenter then
		seg(from, to, y0, y1, "")
		return
	end
	local g0, g1 = gapCenter - gapWidth / 2, gapCenter + gapWidth / 2
	seg(from, g0, y0, y1, "A")
	seg(g1, to, y0, y1, "B")
	seg(g0, g1, gapTop, y1, "Lintel")
end

local function room(parent, name, label, color, x0, z0, x1, z1, height, doors)
	local model = Brick.model(parent, "BLOCKOUT_" .. name)
	local y0, y1 = FLOOR, FLOOR + height
	doors = doors or {}
	Blockout.add(model, "Floor", B.Path, x0, FLOOR - 0.4, z0, x1, FLOOR + 0.0001, z1)
	wallSplit(model, "WallN", color, "x", z0, z0 + WALL, x0, x1, y0, y1, doors.N, DOOR_W, y0 + DOOR_H)
	wallSplit(model, "WallS", color, "x", z1 - WALL, z1, x0, x1, y0, y1, doors.S, DOOR_W, y0 + DOOR_H)
	wallSplit(model, "WallW", color, "z", x0, x0 + WALL, z0 + WALL, z1 - WALL, y0, y1, doors.W, DOOR_W, y0 + DOOR_H)
	wallSplit(model, "WallE", color, "z", x1 - WALL, x1, z0 + WALL, z1 - WALL, y0, y1, doors.E, DOOR_W, y0 + DOOR_H)
	local roof = Blockout.add(model, "Roof", color, x0 - 1, y1, z0 - 1, x1 + 1, y1 + 2, z1 + 1)
	Brick.label(roof, label)
	return model
end

local function tower(model, name, cx, cz, size, top)
	local h = size / 2
	Blockout.add(model, name, B.Wall, cx - h, FLOOR, cz - h, cx + h, top, cz + h)
	Blockout.add(model, name .. "Cap", B.Building, cx - h - 1, top, cz - h - 1, cx + h + 1, top + 2, cz + h + 1)
end

local function marker(parent, name, label, color, x, z, w, d, h)
	local _, part = Blockout.zone(parent, name, label, color, x - w / 2, FLOOR, z - d / 2, x + w / 2, FLOOR + h, z + d / 2)
	return part
end

local function ground(parent)
	local model = Brick.model(parent, "BLOCKOUT_Ground")
	Blockout.add(model, "Sand", B.Ground, -520, -4, -520, 520, 0, 560)
	Blockout.add(model, "HanPad", B.Path, -108, 0, -128, 108, FLOOR, 108)
	local roadGap = function(angle)
		return math.abs(angle - math.pi / 2) < 0.2
	end
	Blockout.ring(model, "Dune", B.Hill, 0, 20, 400, 480, 0, 24, 40, 7, roadGap)
	Blockout.add(model, "HorizonBarrier", B.Danger, -90, 0, 418, 90, 40, 422, { transparency = 1 })
end

local function walls(parent)
	local model = Brick.model(parent, "BLOCKOUT_HanWalls")
	local top = 26
	Blockout.add(model, "WallN", B.Wall, -100, FLOOR, -120, 100, top, -114)
	Blockout.add(model, "WallW", B.Wall, -100, FLOOR, -114, -94, top, 60)
	Blockout.add(model, "WallWNorthDoor", B.Wall, -100, FLOOR, 72, -94, top, 94)
	Blockout.add(model, "WallWLintel", B.Wall, -100, FLOOR + DOOR_H, 60, -94, top, 72)
	Blockout.add(model, "TrainingLink", B.Path, -124, 0, 59, -100, FLOOR, 73)
	Blockout.add(model, "WallE", B.Wall, 94, FLOOR, -114, 100, top, 94)
	Blockout.add(model, "WallSW", B.Wall, -100, FLOOR, 94, -22, top, 100)
	Blockout.add(model, "WallSE", B.Wall, 22, FLOOR, 94, 100, top, 100)
	tower(model, "TowerNW", -100, -120, 16, 32)
	tower(model, "TowerNE", 100, -120, 16, 32)
	tower(model, "TowerSW", -100, 100, 16, 32)
	tower(model, "TowerSE", 100, 100, 16, 32)

	local gate = Brick.model(parent, "BLOCKOUT_TacKapi")
	Blockout.add(gate, "PylonW", B.Building, -22, FLOOR, 92, -7, 44, 108)
	Blockout.add(gate, "PylonE", B.Building, 7, FLOOR, 92, 22, 44, 108)
	local lintel = Blockout.add(gate, "Arch", B.Building, -7, 22, 92, 7, 44, 108)
	Blockout.add(gate, "Crown", B.Gameplay, -24, 44, 90, 24, 47, 110)
	Brick.label(lintel, "TAC KAPI (kahraman)")
end

local function westWing(parent)
	room(parent, "Ahir", "AHIR (deve)", B.Building, -94, -114, -62, -52, 16, { E = -83 })
	room(parent, "DevePazari", "DEVE PAZARI", B.Building, -94, -48, -62, -8, 16, { E = -28 })
	room(parent, "KervanDefteri", "KERVAN DEFTERI (rekor)", B.Building, -94, -4, -62, 36, 16, { E = 16 })
	room(parent, "AntrenmanKapisi", "ANTRENMAN YOLU GIRIS", B.Station, -94, 40, -62, 92, 16, { E = 66, W = 66 })
end

local function eastWing(parent)
	room(parent, "Terzi", "TERZI (kozmetik)", B.Building, 62, -114, 94, -52, 16, { W = -83 })
	room(parent, "GorevPanosu", "GOREV PANOSU", B.Building, 62, -48, 94, -8, 16, { W = -28 })
	room(parent, "Pazar", "PAZAR (cikista)", B.Station, 62, -4, 94, 52, 16, { W = 24 })
	room(parent, "Hikayeci", "HIKAYECI ATESI", B.Building, 62, 56, 94, 92, 16, { W = 74 })
end

local function arcades(parent)
	local model = Brick.model(parent, "BLOCKOUT_Revaklar")
	for _, side in { { -62, -52 }, { 52, 62 } } do
		local x0, x1 = side[1], side[2]
		local roof = Blockout.add(model, "Roof" .. x0, B.Wall, x0, 14, -114, x1, 16, 92)
		if x0 < 0 then
			Brick.label(roof, "REVAK (golge)")
		end
		local inner = x0 < 0 and x1 - 1.5 or x0
		for z = -108, 88, 14 do
			Blockout.add(model, "Pillar" .. x0 .. "_" .. z, B.Building, inner, FLOOR, z - 0.75, inner + 1.5, 14, z + 0.75)
		end
	end
end

local function courtyard(parent)
	local model = Brick.model(parent, "BLOCKOUT_Avlu")
	Blockout.add(model, "Paving", B.Path, -52, FLOOR, -96, 52, FLOOR + 0.2, 92)

	local iwan = Brick.model(parent, "BLOCKOUT_Eyvan")
	Blockout.add(iwan, "Back", B.Building, -24, FLOOR, -114, 24, 30, -110)
	Blockout.add(iwan, "SideW", B.Building, -24, FLOOR, -110, -16, 30, -96)
	Blockout.add(iwan, "SideE", B.Building, 16, FLOOR, -110, 24, 30, -96)
	local cap = Blockout.add(iwan, "Arch", B.Building, -16, 22, -110, 16, 30, -96)
	Brick.label(cap, "EYVAN")

	local terrace = Brick.model(parent, "BLOCKOUT_SiralamaTasi")
	local step = Blockout.add(terrace, "Terrace", B.Wall, -20, FLOOR, -96, 20, FLOOR + 3, -80)
	Blockout.add(terrace, "Step", B.Wall, -14, FLOOR, -80, 14, FLOOR + 1.5, -77)
	Blockout.add(terrace, "Obelisk", B.Gameplay, -2, FLOOR + 3, -92, 2, FLOOR + 21, -88)
	for i, x in { -12, 0, 12 } do
		Blockout.add(terrace, "StatueSpot" .. i, B.Loot, x - 2, FLOOR + 3, -86, x + 2, FLOOR + 10, -82)
	end
	Brick.label(step, "SIRALAMA TASI + heykeller")

	local pool = Brick.model(parent, "BLOCKOUT_Havuz")
	Blockout.add(pool, "Rim", B.Wall, -13, FLOOR, -53, 13, FLOOR + 1.6, -27)
	local water = Blockout.add(pool, "Water", B.Water, -12, FLOOR + 0.2, -52, 12, FLOOR + 1.2, -28)
	Brick.label(water, "HAVUZ")

	marker(parent, "UstaKerem", "USTA KEREM (rehber)", B.Gameplay, -10, -6, 3, 3, 6)
	marker(parent, "Cesme", "CESME", B.Water, 40, 90, 8, 3, 6)
	marker(parent, "Top", "TOP", B.Gameplay, 22, 10, 3, 3, 3)
	marker(parent, "Kedi", "KEDI", B.Loot, -30, -60, 2, 3, 2)
	marker(parent, "LoiterNode", "OTURMA KOSESI", B.Green, -36, 20, 10, 10, 1.5)

	local stairs = Brick.model(parent, "BLOCKOUT_Merdiven")
	for i = 0, 8 do
		local y = FLOOR + (i + 1) * 2
		Blockout.add(stairs, "Step" .. i, B.Wall, -30 - (i + 1) * 2.5, FLOOR, 80, -30 - i * 2.5, y, 92)
	end
	local landing = Blockout.add(stairs, "Bridge", B.Wall, -62, 18, 80, -52.5, 20, 92)
	Brick.label(landing, "MERDIVEN -> DAM SEYIR")
	local view = Blockout.add(stairs, "DamSeyir", B.Gameplay, -94, 20, 76, -62, 20.6, 92)
	Brick.label(view, "DAM SEYIR (gun batimi)")
end

local function spawnPoint(parent)
	local spawn = R.Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 0.4, 12)
	spawn.CFrame = CFrame.new(0, FLOOR + 0.4, -14)
	spawn.Color = B.Station
	spawn.Material = R.Enum.Material.Plastic
	spawn.TopSurface = R.Enum.SurfaceType.Smooth
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = parent
	Brick.label(spawn, "DOGUS (kapiya bakar)")
end

local function forecourt(parent)
	local model = Brick.model(parent, "BLOCKOUT_KalkisMeydani")
	local plaza = Blockout.add(model, "Plaza", B.Path, -60, 0, 108, 60, FLOOR, 176)
	for i = 0, 2 do
		Blockout.add(model, "PlazaStep" .. i, B.Wall, -12, 0, 176, 12, FLOOR - (i + 1) * 0.5, 176 + (i + 1) * 3)
	end
	Brick.label(plaza, "KALKIS MEYDANI")
	local slot = 0
	for _, x in { -24, 24 } do
		for _, z in { 120, 142, 164 } do
			slot += 1
			local carpet = Blockout.add(model, "Carpet" .. slot, B.Gameplay, x - 7, FLOOR, z - 9, x + 7, FLOOR + 0.6, z + 9)
			Brick.label(carpet, "HALI " .. slot)
			local side = x < 0 and -1 or 1
			Blockout.add(model, "Sign" .. slot, B.Building, x + side * 9, FLOOR, z - 1, x + side * 10, FLOOR + 8, z + 1)
		end
	end
	local road = Blockout.add(model, "DepartureRoad", B.Path, -12, 0, 176, 12, 0.6, 418)
	Brick.label(road, "KERVAN YOLU (ufka)")
	local ridge = Blockout.add(model, "UfukKatari", B.Building, -40, 0, 370, 40, 14, 392)
	Brick.label(ridge, "UFUK KATARI siluet")
	local preview = Blockout.add(model, "YolOnizlemePad", B.Danger, 40, FLOOR, 158, 56, FLOOR + 0.8, 172)
	preview:SetAttribute("TeleportTo", "RoadPreview")
	Brick.label(preview, "YOL ONIZLEME (test)")
end

local function outside(parent)
	local training = Brick.model(parent, "BLOCKOUT_AntrenmanYolu")
	local path = {
		{ -130, 66, -170, 66 },
		{ -170, 66, -250, 66 },
		{ -250, 66, -250, -50 },
		{ -250, -50, -150, -50 },
		{ -150, -50, -150, 140 },
		{ -150, 140, -250, 140 },
		{ -250, 140, -250, 66 },
	}
	for i, seg in path do
		local x0, z0, x1, z1 = math.min(seg[1], seg[3]), math.min(seg[2], seg[4]), math.max(seg[1], seg[3]), math.max(seg[2], seg[4])
		Blockout.add(training, "Lane" .. i, B.Path, x0 - 7, 0, z0 - 7, x1 + 7, 0.5, z1 + 7)
	end
	local start = Blockout.add(training, "Start", B.Station, -136, 0, 58, -124, 0.8, 74)
	Brick.label(start, "ANTRENMAN YOLU")
	for i, p in { { -210, 66 }, { -250, 10 }, { -200, -50 } } do
		local bush = Blockout.add(training, "Cali" .. i, B.Green, p[1] - 3, 0.5, p[2] - 3, p[1] + 3, 4, p[2] + 3)
		Brick.label(bush, "CALI " .. i)
	end
	local dummy = Blockout.add(training, "Tulum", B.Danger, -152, 0.5, 40, -148, 7, 44)
	Brick.label(dummy, "TULUM (vurma)")
	local thief = Blockout.add(training, "Yankesici", B.Danger, -152, 0.5, 100, -148, 6, 104)
	Brick.label(thief, "YANKESICI baslangic")
	local camp = Blockout.add(training, "KampYeri", B.Gameplay, -210, 0.5, 130, -190, 1.2, 150)
	Brick.label(camp, "KAMP YERI")
	local record = Blockout.add(training, "RekorTabelasi", B.Building, -125, 0.5, 80, -123, 10, 86)
	Brick.label(record, "REKOR TABELASI")

	local oasis = Brick.model(parent, "BLOCKOUT_Vaha")
	local pond = Blockout.add(oasis, "Pond", B.Water, 180, 0, -220, 260, 0.8, -140)
	Brick.label(pond, "VAHA")
	for i, p in { { 170, -230 }, { 270, -200 }, { 175, -130 }, { 265, -135 }, { 220, -250 }, { 150, -170 } } do
		Blockout.add(oasis, "PalmTrunk" .. i, B.Building, p[1] - 1, 0, p[2] - 1, p[1] + 1, 18, p[2] + 1)
		Blockout.add(oasis, "PalmCrown" .. i, B.Green, p[1] - 6, 18, p[2] - 6, p[1] + 6, 21, p[2] + 6)
	end
end

local Lobby = {}

function Lobby.build(parent)
	local root = R.Instance.new("Model")
	root.Name = "Lobby"
	ground(root)
	walls(root)
	westWing(root)
	eastWing(root)
	arcades(root)
	courtyard(root)
	spawnPoint(root)
	forecourt(root)
	outside(root)
	root.Parent = parent
	return root
end

return Lobby
