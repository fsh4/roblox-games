-- D3 Region 1, Oasis Shore (0-20 km): 13 hand-made road chunks. Each chunk is built in its own frame: the road runs
-- from z = 0 to z = -Length (travellers head to -Z, so signs face +Z), +X is the right-hand side. A journey lays the
-- chunks end to end in a seeded order (Oasis Gate first, Caravanserai Road last), so nothing here may sit near the
-- chunk ends: the road turns a few degrees at every joint.
local R = require("../lib/rbx")
local Kit = require("../lib/Kit")
local P = require("../lib/Pal")
local Rng = require("../lib/Rng")
local J = require("./Props")

local C, S = J.C, J.S
local Instance = R.Instance

local ROAD_W = 16
local END_MARGIN = 45

local Region = {}

local Chunk = {}
Chunk.__index = Chunk

local function newChunk(id, title, length, seed, roadFrom)
	local self = setmetatable({ k = Kit.prop(id), id = id, title = title, L = length, rng = Rng.new(seed), busy = {}, stops = 0 }, Chunk)
	self:road(roadFrom)
	return self
end

-- along = distance from the chunk entry (positive), x = lateral (+ right)
function Chunk:put(prop, x, along, yaw, s, y)
	self.k:merge(prop, x, y or 0, -along, yaw or 0, s)
end

function Chunk:reserve(x0, a0, x1, a1)
	table.insert(self.busy, { math.min(x0, x1), math.min(a0, a1), math.max(x0, x1), math.max(a0, a1) })
end

function Chunk:free(x, along, r)
	if math.abs(x) < ROAD_W / 2 + 2 + r or along < END_MARGIN or along > self.L - END_MARGIN then
		return false
	end
	for _, b in self.busy do
		if x + r > b[1] and x - r < b[3] and along + r > b[2] and along - r < b[4] then
			return false
		end
	end
	return true
end

function Chunk:road(from)
	local k, L = self.k, self.L
	local a = from or 0
	local i = 0
	while a < L - 0.01 do
		local len = math.min(40, L - a)
		k:block(i % 2 == 0 and P.sand.md or P.sand.d, ROAD_W, 0.25, len, 0, 0.125, -(a + len / 2), 0, { smooth = true, name = "Road" })
		a += len
		i += 1
	end
	local rng = Rng.new(#self.id * 13 + L)
	for _, sx in { -1, 1 } do
		local z = (from or 0) + 6
		while z < L - 6 do
			k:block(rng:next() < 0.5 and P.stone.m or P.stone.ml, 1.2, 0.55 + rng:range(0, 0.25), 3.4, sx * (ROAD_W / 2 + 0.7), 0.3, -z, rng:range(-6, 6))
			z += rng:range(7, 12)
		end
	end
end

-- a stop (D4/D5 side trail): path from the road edge out to the place, a signpost at the turn, and the anchor the
-- journey server rests at. side = -1 left / 1 right.
function Chunk:stop(name, side, along, dist, kind)
	local k = self.k
	local x0, x1 = side * (ROAD_W / 2), side * dist
	k:block(P.sand.d, math.abs(x1 - x0), 0.2, 7, (x0 + x1) / 2, 0.1, -along, 0, { smooth = true, name = "Trail" })
	self:put(J.signpost(name, math.min(10, #name * 0.75 + 2)), side * (ROAD_W / 2 + 3), along + 6, 180)
	k:anchor("StopPoint", side * (ROAD_W / 2 + 4), 0.5, -along, 0, { Stop = name, Kind = kind or "Sapak", Side = side, Dist = dist })
	self:reserve(x0, along - 6, x1, along + 8)
	self.stops += 1
end

function Chunk:scatter(n, kinds, band0, band1)
	local rng = self.rng
	band0, band1 = band0 or 12, band1 or 60
	local tries = 0
	while n > 0 and tries < n * 30 do
		tries += 1
		local side = rng:next() < 0.5 and -1 or 1
		local x = side * rng:range(ROAD_W / 2 + band0 - 8, ROAD_W / 2 + band1)
		local along = rng:range(END_MARGIN, self.L - END_MARGIN)
		if self:free(x, along, 3) then
			local kind = kinds[rng:int(1, #kinds)]
			local seed = rng:int(1, 9999)
			if kind == "bush" then
				self:put(J.bush(seed, rng:range(0.8, 1.3)), x, along)
			elseif kind == "rock" then
				self:put(J.rock(seed, rng:range(0.7, 1.4)), x, along)
			elseif kind == "palm" then
				self:put(J.palm(rng:range(11, 17), seed), x, along)
			elseif kind == "reeds" then
				self:put(J.reeds(seed), x, along)
			end
			self:reserve(x - 3, along - 3, x + 3, along + 3)
			n -= 1
		end
	end
end

-- far dunes on both sides: the horizon of the region
function Chunk:dunes(count)
	local rng = self.rng
	for _, side in { -1, 1 } do
		local a = END_MARGIN + rng:range(0, 40)
		for _ = 1, count or 4 do
			if a > self.L - END_MARGIN - 20 then
				break
			end
			local rx, rz = rng:range(40, 75), rng:range(22, 40)
			self:put(J.dune(rx, rz, rng:int(4, 7), rng:int(1, 999)), side * rng:range(230, 330), a + rz, rng:range(-15, 15))
			a += rz * 2 + rng:range(20, 70)
		end
	end
end

function Chunk:grove(x0, a0, x1, a1, step, seed)
	local rng = Rng.new(seed)
	local x = x0
	while x <= x1 do
		local a = a0
		while a <= a1 do
			local px, pa = x + rng:range(-step * 0.3, step * 0.3), a + rng:range(-step * 0.3, step * 0.3)
			if self:free(px, pa, 1) or math.abs(px) > 40 then
				self:put(J.palm(rng:range(12, 17), rng:int(1, 999)), px, pa)
			end
			a += step
		end
		x += step
	end
	self:reserve(x0 - 3, a0 - 3, x1 + 3, a1 + 3)
end

function Chunk:build()
	local model = Kit.build(self.k, nil, nil, nil, self.id)
	model:SetAttribute("ChunkId", self.id)
	model:SetAttribute("Title", self.title)
	model:SetAttribute("Length", self.L)
	if self.fixed then
		model:SetAttribute("Fixed", self.fixed)
	end
	return model
end

local B = {}

function B.OasisGate()
	local c = newChunk("R1_OasisGate", "Oasis Gate", 330, 101, 70)
	c.fixed = "first"
	local k = c.k
	k:block(P.stone.ml, 46, 0.35, 70, 0, 0.175, -35, 0, { name = "Plaza" })
	k:block(P.stone.m, 48, 0.3, 72, 0, 0.15, -35, 0, { smooth = true })
	c:reserve(-26, 0, 26, 75)
	c:put(J.gate("OASIS SHORE"), 0, 78, 180)
	c:reserve(-18, 72, 18, 84)
	k:anchor("SpawnPoint", 14, 0.4, -24, 180, { Spawn = true })
	k:block(P.madder.m, 10, 0.5, 10, -15, 0.6, -14, 0, { name = "ReturnPad", attrs = { TeleportTo = "Lobby" } })
	c:put(J.signpost("BACK TO THE HAN", 9), -15, 21, 180)
	for _, sx in { -1, 1 } do
		for i = 0, 2 do
			c:put(C.lampPost(9), sx * 21, 8 + i * 25, 0)
		end
	end
	c:put(J.well(), 13, 52, 90)
	c:grove(-90, 20, -36, 120, 18, 3)
	c:grove(36, 90, 100, 200, 19, 4)
	c:put(J.pond(14, 10, 6), -60, 170)
	c:reserve(-80, 155, -40, 185)
	c:put(J.house(12, 10, 9, 7, { awning = P.madder.m, pots = true }), 46, 40, 90)
	c:put(J.house(10, 9, 8, 8), 50, 62, 90)
	c:scatter(14, { "bush", "rock", "palm" })
	c:dunes(3)
	return c
end

function B.DateGrove()
	local c = newChunk("R1_DateGrove", "Date Grove", 440, 202)
	c:stop("DATE GARDEN", -1, 230, 90, "Sapak")
	c:put(J.wall(70, 2.4, 3), -55, 190, 90)
	c:put(J.wall(70, 2.4, 4), -125, 190, 90)
	c:grove(-118, 160, -62, 300, 16, 21)
	c:put(J.hut(9), -90, 236, -90)
	c:grove(30, 70, 90, 170, 18, 22)
	c:grove(30, 290, 110, 390, 19, 23)
	c:scatter(18, { "bush", "palm", "rock" })
	c:dunes(4)
	return c
end

function B.Canals()
	local c = newChunk("R1_Canals", "Irrigation Canals", 460, 303)
	local k = c.k
	for _, x in { 34, -42 } do
		k:merge(J.canal(c.L - 2 * END_MARGIN - 20), x, 0, -c.L / 2)
		c:reserve(x - 4, END_MARGIN, x + 4, c.L - END_MARGIN)
	end
	c:put(J.bridge(10, 6), 34, 230, 0)
	c.k:block(P.sand.d, 18, 0.2, 6, 34 + 14, 0.1, -230, 0, { smooth = true, name = "Trail" })
	for i = 0, 3 do
		c:put(J.field(22, 30, nil, i), 62, 90 + i * 72)
		c:put(J.field(24, 28, P.saffron.m, i + 9), -72, 110 + i * 70)
		c:reserve(50, 74 + i * 72, 74, 106 + i * 72)
		c:reserve(-85, 94 + i * 70, -59, 126 + i * 70)
	end
	c:put(J.scarecrow(2), 62, 165)
	c:put(J.scarecrow(5), -72, 250)
	c:scatter(12, { "reeds", "bush" }, 10, 30)
	c:dunes(4)
	return c
end

function B.WaterMill()
	local c = newChunk("R1_WaterMill", "Water Mill", 420, 404)
	c:stop("WATER MILL", 1, 210, 70, "Sapak")
	c:put(J.mill(), 82, 210, 90)
	c:reserve(64, 180, 104, 240)
	c.k:merge(J.canal(150, 4.5), 82, 0, -120)
	c.k:merge(J.canal(110, 4.5), 82, 0, -310)
	c:reserve(78, 45, 86, 375)
	c:put(J.pond(18, 12, 4), -70, 140)
	c:reserve(-95, 125, -45, 155)
	c:grove(-110, 250, -50, 340, 14, 41)
	c:put(J.sheep(1), -45, 190)
	c:put(J.sheep(2), -50, 196)
	c:scatter(14, { "bush", "rock", "reeds" })
	c:dunes(4)
	return c
end

function B.MudVillage()
	local c = newChunk("R1_MudVillage", "Mud-Brick Village", 480, 505)
	c:stop("VILLAGE MARKET", 1, 240, 60, "Buyuk")
	local stalls = {
		{ "Dates", P.madder.m, P.saffron.l, "spice", "DATES" },
		{ "Water", P.cobalt.m, P.cream, "pots", "WATER" },
		{ "Cloth", P.teal.m, P.saffron.m, "cloth", "CLOTH" },
	}
	for i, s in stalls do
		c:put(S.stall(s[1], s[2], s[3], s[4], s[5]), 60 + (i - 2) * 16, 268, 180)
	end
	c:reserve(30, 255, 90, 282)
	c.k:block(P.stone.ml, 56, 0.3, 40, 60, 0.15, -246, 0, { smooth = true, name = "MarketSquare" })
	c:reserve(30, 226, 90, 266)
	c:put(J.well(), 60, 238, 0)
	local houses = { { 1, 120, 34 }, { 1, 160, 30 }, { 1, 330, 36 }, { 1, 372, 32 }, { -1, 110, 30 }, { -1, 150, 36 }, { -1, 205, 30 }, { -1, 260, 34 }, { -1, 320, 30 }, { -1, 365, 38 } }
	for i, h in houses do
		local w, d, hh = 10 + (i % 3) * 2, 9 + (i % 2) * 2, 8 + (i % 4)
		c:put(J.house(w, d, hh, 50 + i, { awning = if i % 3 == 0 then P.teal.m else nil, pots = i % 2 == 0 }), h[1] * (h[3] + d / 2), h[2], h[1] > 0 and 90 or -90)
		c:reserve(h[1] * h[3], h[2] - w / 2 - 2, h[1] * (h[3] + d + 2), h[2] + w / 2 + 2)
	end
	c:put(J.tower(16), -70, 240, 0)
	c:reserve(-78, 232, -62, 248)
	c:scatter(10, { "palm", "bush" })
	c:dunes(4)
	return c
end

function B.OldWell()
	local c = newChunk("R1_OldWell", "Old Well", 400, 606)
	c:stop("OLD WELL", 1, 200, 100, "Sapak")
	c:put(J.well(), 104, 200, 90)
	c:put(J.wall(16, 2.2, 6), 104, 186, 0)
	c:put(J.palm(15, 61), 116, 212)
	c:put(J.palm(13, 62), 96, 214)
	c:reserve(92, 180, 122, 220)
	for i = 1, 6 do
		c:put(J.rock(600 + i, 1.4 + (i % 3) * 0.4), (i % 2 == 0 and -1 or 1) * (40 + i * 9), 80 + i * 45)
	end
	c:scatter(16, { "rock", "bush", "rock" })
	c:dunes(5)
	return c
end

function B.Shepherd()
	local c = newChunk("R1_Shepherd", "Shepherd's Hill", 460, 707)
	c:stop("SHEPHERD'S HUT", -1, 220, 80, "Sapak")
	c:put(J.hut(71), -86, 226, -90)
	c:put(J.pen(26, 20), -86, 190, 90)
	c:reserve(-104, 170, -70, 240)
	for i = 1, 5 do
		c:put(J.sheep(70 + i), -86 + (i - 3) * 4, 190 + (i % 2) * 4)
	end
	for i = 1, 4 do
		c:put(J.sheep(80 + i), 40 + i * 6, 300 + (i % 2) * 6)
	end
	c:put(J.rock(77, 2.2), 70, 120)
	c:put(J.rock(78, 1.8), 82, 130)
	c:scatter(16, { "bush", "rock", "palm" })
	c:dunes(5)
	return c
end

function B.ReedPond()
	local c = newChunk("R1_ReedPond", "Reed Pond", 380, 808)
	c:put(J.pond(30, 18, 81), 60, 190)
	c:reserve(25, 165, 95, 215)
	c:put(J.pond(14, 10, 82), -50, 120)
	c:reserve(-68, 106, -32, 134)
	c:scatter(20, { "reeds", "bush", "palm" }, 8, 40)
	c:dunes(4)
	return c
end

function B.Fields()
	local c = newChunk("R1_Fields", "Barley Fields", 480, 909)
	for i = 0, 4 do
		local a = 80 + i * 70
		c:put(J.field(30, 40, i % 2 == 0 and P.saffron.m or nil, 90 + i), 45, a)
		c:put(J.field(30, 40, i % 2 == 1 and P.saffron.m or nil, 95 + i), -45, a + 20)
		c:reserve(28, a - 22, 62, a + 22)
		c:reserve(-62, a - 2, -28, a + 42)
	end
	c:put(J.scarecrow(9), 45, 150)
	c:put(J.scarecrow(10), -45, 300)
	c:put(J.fence(60), 25, 240, 90)
	c:scatter(8, { "bush", "palm" }, 50, 90)
	c:dunes(5)
	return c
end

function B.Dovecote()
	local c = newChunk("R1_Dovecote", "Dovecote Rise", 440, 1010)
	c:put(J.tower(22), 52, 210)
	c:put(J.tower(16), -64, 300)
	c:reserve(42, 200, 62, 220)
	c:reserve(-74, 290, -54, 310)
	c:put(J.house(10, 9, 8, 101), -48, 150, -90)
	c:put(J.wall(40, 2.2, 102), 70, 260, 90)
	c:reserve(-58, 140, -38, 160)
	c:reserve(66, 238, 74, 282)
	c:scatter(16, { "bush", "rock", "palm" })
	c:dunes(4)
	return c
end

function B.PalmPass()
	local c = newChunk("R1_PalmPass", "Palm Pass", 420, 1111)
	c:grove(-66, 60, -26, 360, 17, 111)
	c:grove(26, 66, 66, 360, 17, 112)
	c:scatter(10, { "bush", "reeds" }, 6, 14)
	c:dunes(4)
	return c
end

function B.DryWash()
	local c = newChunk("R1_DryWash", "Dry Wash", 460, 1212)
	local k = c.k
	k:block(P.sand.d, 30, 0.2, 260, -70, 0.1, -230, 0, { smooth = true, name = "Wash" })
	c:reserve(-86, 100, -54, 360)
	for i = 1, 9 do
		c:put(J.rock(1200 + i, 1.2 + (i % 4) * 0.5), (i % 2 == 0 and -1 or 1) * (30 + (i * 17) % 60), 70 + i * 36)
	end
	c:scatter(14, { "rock", "rock", "bush" })
	c:dunes(5)
	return c
end

function B.SerayRoad()
	local c = newChunk("R1_SerayRoad", "Caravanserai Road", 330, 1313)
	c.fixed = "last"
	local k = c.k
	local a = c.L - 60
	c:put(J.gate("CARAVANSERAI", 24), 0, a, 180)
	for _, sx in { -1, 1 } do
		k:block(P.adobe.m, 90, 12, 4, sx * 61, 6, -a)
		k:block(P.adobe.l, 92, 0.8, 5, sx * 61, 12.4, -a)
		for i = 0, 3 do
			k:block(P.adobe.m, 6, 15, 6, sx * (20 + i * 26), 7.5, -a)
		end
	end
	c:reserve(-110, a - 8, 110, a + 8)
	k:block(P.madder.m, 10, 0.5, 10, 18, 0.6, -(a - 22), 0, { name = "ReturnPad", attrs = { TeleportTo = "Lobby" } })
	c:put(J.signpost("BACK TO THE HAN", 9), 18, a - 30, 180)
	k:anchor("RegionEnd", 0, 0.5, -(a - 14), 0, { RegionEnd = true })
	c:put(J.signpost("REGION 2 SOON", 9), -18, a - 30, 180)
	for _, sx in { -1, 1 } do
		for i = 0, 3 do
			c:put(C.lampPost(9), sx * 12, 80 + i * 45, 0)
		end
	end
	c:scatter(12, { "palm", "bush" })
	c:dunes(3)
	return c
end

Region.ORDER = { "OasisGate", "DateGrove", "Canals", "WaterMill", "MudVillage", "OldWell", "Shepherd", "ReedPond", "Fields", "Dovecote", "PalmPass", "DryWash", "SerayRoad" }

function Region.build(parent)
	local folder = Instance.new("Folder")
	folder.Name = "Region1"
	folder:SetAttribute("Title", "Oasis Shore")
	local stats = {}
	for _, name in Region.ORDER do
		local c = B[name]()
		local m = c:build()
		m:SetAttribute("Stops", c.stops)
		m.Parent = folder
		table.insert(stats, { id = c.id, parts = #c.k.parts, length = c.L, stops = c.stops })
	end
	folder.Parent = parent
	return folder, stats
end

return Region
