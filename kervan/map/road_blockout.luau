local R = require("./lib/rbx")
local Brick = require("./lib/Brick")
local Blockout = require("./lib/Blockout")
local Palette = require("./lib/Palette")
local Rng = require("./lib/Rng")

local B = Palette.Blockout

local OX = 3000
local ROAD_W = 14
local CHUNK = 450

local function box(model, name, color, x0, y0, z0, x1, y1, z1, label, extra)
	local part = Blockout.add(model, name, color, OX + x0, y0, z0, OX + x1, y1, z1, extra)
	if label then
		Brick.label(part, label)
	end
	return part
end

local function bands(model, z0, z1)
	local ghost = { transparency = 0.8, collide = false, castShadow = false }
	for _, side in { -1, 1 } do
		local function band(name, color, a, b)
			local x0, x1 = side * a, side * b
			box(model, name .. side, color, math.min(x0, x1), 0.05, z0, math.max(x0, x1), 0.3, z1, nil, table.clone(ghost))
		end
		band("BandNear", B.Gameplay, 10, 40)
		band("BandMid", B.Station, 60, 150)
		band("BandFar", B.Loot, 200, 400)
	end
	local tag = { transparency = 0.8, collide = false, castShadow = false }
	box(model, "BandLabelNear", B.Gameplay, 20, 0.3, z0 + 20, 30, 0.4, z0 + 30, "10-40 yol kenari", table.clone(tag))
	box(model, "BandLabelMid", B.Station, 100, 0.3, z0 + 20, 110, 0.4, z0 + 30, "60-150 sapak", table.clone(tag))
	box(model, "BandLabelFar", B.Loot, 290, 0.3, z0 + 20, 300, 0.4, z0 + 30, "200-400 uzak", table.clone(tag))
end

local function house(model, name, label, cx, cz, w, d, h)
	box(model, name, B.Building, cx - w / 2, 0, cz - d / 2, cx + w / 2, h, cz + d / 2, label)
	box(model, name .. "Door", B.Danger, cx - 2, 0, cz + d / 2, cx + 2, 8, cz + d / 2 + 0.4)
end

local function sideRoad(model, name, x0, z0, x1, z1, width)
	local hw = width / 2
	if z0 == z1 then
		box(model, name, B.Path, math.min(x0, x1), 0, z0 - hw, math.max(x0, x1), 0.5, z0 + hw)
	else
		box(model, name, B.Path, x0 - hw, 0, math.min(z0, z1), x0 + hw, 0.5, math.max(z0, z1))
	end
end

local function palms(model, prefix, cx, cz, count, spread, seed)
	local rng = Rng.new(seed)
	for i = 1, count do
		local x = cx + rng:range(-spread, spread)
		local z = cz + rng:range(-spread, spread)
		box(model, prefix .. "Trunk" .. i, B.Building, x - 1, 0, z - 1, x + 1, 16, z + 1)
		box(model, prefix .. "Crown" .. i, B.Green, x - 5, 16, z - 5, x + 5, 19, z + 5)
	end
end

local function chunkA(root)
	local model = Brick.model(root, "BLOCKOUT_ChunkA_HurmalikKenari")
	local z0 = 0
	box(model, "Title", B.Station, -6, 0.5, z0 + 4, 6, 1, z0 + 10, "CHUNK A: HURMALIK KENARI")
	bands(model, z0, z0 + CHUNK)
	box(model, "Cuval", B.Loot, 14, 0, 120, 18, 3, 124, "dusmus cuval")
	box(model, "KirikAraba", B.Building, -24, 0, 180, -14, 4, 192, "kirik araba")
	box(model, "Tabela", B.Building, 11, 0, 300, 12, 8, 302, "yol tabelasi")
	box(model, "Cali1", B.Green, -18, 0, 60, -12, 4, 66)
	box(model, "Cali2", B.Green, 20, 0, 380, 26, 4, 386)
	sideRoad(model, "KuyuSapak", ROAD_W / 2, 250, 100, 250, 8)
	box(model, "Kuyu", B.Water, 94, 0, 244, 106, 4, 256, "KUYU (su)")
	palms(model, "Hurma", -100, 150, 9, 30, 11)
	box(model, "Hurmalik", B.Green, -132, 0, 118, -68, 0.4, 182, "HURMALIK (meyve)")
end

local function chunkB(root)
	local model = Brick.model(root, "BLOCKOUT_ChunkB_KerpicEvSapagi")
	local z0 = CHUNK
	box(model, "Title", B.Station, -6, 0.5, z0 + 4, 6, 1, z0 + 10, "CHUNK B: KERPIC EV SAPAGI")
	bands(model, z0, z0 + CHUNK)
	sideRoad(model, "EvSapak", -ROAD_W / 2, 600, -96, 600, 8)
	house(model, "TekEv", "TEK KERPIC EV (aranir)", -110, 600, 18, 16, 12)
	sideRoad(model, "CobanSapak", ROAD_W / 2, 760, 116, 760, 8)
	house(model, "CobanKulubesi", "COBAN KULUBESI", 130, 760, 14, 12, 10)
	box(model, "Agil", B.Wall, 140, 0, 772, 170, 3, 800, "AGIL (koyun)")
	box(model, "HirsizIni", B.Danger, 82, 0, 512, 98, 6, 528, "HIRSIZ INI (gizli)")
	box(model, "Kaya1", B.Hill, -40, 0, 680, -26, 8, 694)
	box(model, "Kaya2", B.Hill, 30, 0, 840, 46, 10, 856)
end

local function chunkC(root)
	local model = Brick.model(root, "BLOCKOUT_ChunkC_TerkEdilmisKoy")
	local z0 = CHUNK * 2
	box(model, "Title", B.Station, -6, 0.5, z0 + 4, 6, 1, z0 + 10, "CHUNK C: TERK EDILMIS KOY")
	bands(model, z0, z0 + CHUNK)
	sideRoad(model, "KoySapak", -ROAD_W / 2, 980, -200, 980, 10)
	box(model, "KoyZemin", B.Path, -400, 0, 950, -200, 0.4, 1250, "TERK EDILMIS KOY")
	box(model, "Meydan", B.Wall, -320, 0.4, 1060, -280, 0.8, 1100, "KOY MEYDANI")
	box(model, "KoyKuyu", B.Water, -304, 0.8, 1074, -296, 4, 1086, "kuyu")
	local spots = { { -360, 1000 }, { -240, 1010 }, { -370, 1130 }, { -230, 1140 }, { -340, 1210 }, { -260, 1215 } }
	for i, p in spots do
		house(model, "KoyEv" .. i, "EV " .. i, p[1], p[2], 18, 16, 12)
	end
	box(model, "Degirmen", B.Building, -390, 0, 1160, -374, 22, 1176, "DEGIRMEN")
	box(model, "DizCokmeAlani", B.Gameplay, -40, 0, 1000, -20, 0.6, 1030, "DEVE COKME ALANI")
	box(model, "YolOlayi", B.Danger, -8, 0.5, 1150, 8, 1, 1160, "YOL OLAYI noktasi")
end

local Road = {}

function Road.build(parent)
	local root = R.Instance.new("Model")
	root.Name = "RoadPreview"
	Blockout.add(root, "Ground", B.Ground, OX - 450, -4, -60, OX + 450, 0, CHUNK * 3 + 60)
	local spine = box(root, "RoadSpine", B.Path, -ROAD_W / 2, 0, 0, ROAD_W / 2, 0.6, CHUNK * 3, nil)
	spine:SetAttribute("Label", "YOL OMURGASI")
	for z = CHUNK, CHUNK * 2, CHUNK do
		box(root, "ChunkSeam" .. z, B.Danger, -ROAD_W / 2 - 4, 0.6, z - 0.5, ROAD_W / 2 + 4, 0.8, z + 0.5)
	end
	chunkA(root)
	chunkB(root)
	chunkC(root)
	local arrive = box(root, "ArrivePad", B.Station, -8, 0.6, -40, 8, 1.2, -24, "ONIZLEME GIRISI")
	arrive:SetAttribute("ArrivePoint", true)
	local back = box(root, "ReturnPad", B.Danger, -8, 0.6, CHUNK * 3 + 10, 8, 1.2, CHUNK * 3 + 26, "LOBIYE DON")
	back:SetAttribute("TeleportTo", "Lobby")
	local back2 = box(root, "ReturnPadStart", B.Danger, 14, 0.6, -40, 26, 1.2, -28, "LOBIYE DON")
	back2:SetAttribute("TeleportTo", "Lobby")
	root.Parent = parent
	return root
end

return Road
