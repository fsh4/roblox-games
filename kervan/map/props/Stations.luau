local R = require("../lib/rbx")
local Kit = require("../lib/Kit")
local P = require("../lib/Pal")
local C = require("./Common")

local Color3 = R.Color3

local F = require("../../src/shared/Fountain")

local S = {}

local function signBoard(k, text, x, y, z, w, yaw)
	w = w or 6
	k:chamfer(P.wood.m, w + 0.6, 2.0, 0.6, x, y - 1.0, z, 0.2, yaw)
	k:block(P.brass.m, w + 0.8, 0.25, 0.7, x, y + 0.9, z, yaw)
	k:block(P.wood.d, w, 1.4, 0.2, x, y - 0.1, z - 0.32, yaw, { name = "Sign", sign = { text = text, color = P.cream, max = 48 }, face = "Front" })
end
S.signBoard = signBoard

local function goodsOn(k, kind, x0, y, z, w)
	if kind == "pots" then
		local cols = { P.teal.m, P.saffron.m, P.cobalt.m, P.madder.m }
		for i = 0, 3 do
			k:merge(C.pot(i % 2 == 0 and P.adobe.m or P.stone.ml, cols[i + 1], 0.75), x0 + (i - 1.5) * (w / 4), y, z)
		end
	elseif kind == "spice" then
		local cols = { P.saffron.m, P.madder.m, P.palm.m, P.adobe.l, P.saffron.l }
		for i = 0, 4 do
			local x = x0 + (i - 2) * (w / 5)
			k:cylV(P.wood.l, 0.6, 1.4, x, y, z)
			k:cylV(cols[i + 1], 0.35, 1.2, x, y + 0.6, z)
			k:cylV(cols[i + 1], 0.3, 0.8, x, y + 0.95, z)
			k:cylV(cols[i + 1], 0.2, 0.4, x, y + 1.25, z)
		end
	elseif kind == "cloth" then
		local cols = { P.madder.m, P.cobalt.m, P.saffron.m, P.teal.m, P.plum.m }
		for i = 0, 2 do
			k:cylX(cols[i + 1], w * 0.8, 0.6, x0, y + 0.3, z + (i - 1) * 0.64, 0)
		end
		for i = 0, 1 do
			k:cylX(cols[i + 4], w * 0.7, 0.6, x0, y + 0.82, z + (i - 0.5) * 0.64, 0)
		end
	elseif kind == "gear" then
		k:merge(C.sack(P.saffron.m), x0 - w * 0.38, y, z)
		k:cylX(P.saffron.l, 1.2, 0.9, x0 - w * 0.14, y + 0.45, z, 90)
		k:cylX(P.saffron.d, 0.2, 0.95, x0 - w * 0.14, y + 0.45, z - 0.3, 90)
		k:merge(C.pot(P.adobe.m, P.cobalt.m, 0.6), x0 + w * 0.06, y, z)
		k:merge(C.lantern(0.55), x0 + w * 0.22, y, z)
		k:cylX(P.wood.l, 1.8, 0.25, x0 + w * 0.38, y + 0.13, z - 0.2, 30)
		k:block(P.brass.m, 0.6, 0.5, 0.4, x0 + w * 0.4, y + 0.25, z + 0.5)
	end
end

function S.stall(name, clothA, clothB, goods, signText)
	local k = Kit.prop(name or "Stall")
	local W, D = 10, 8
	k:merge(C.stepPlinth(W, D, 1.0))
	local y0 = 1.0
	k:block(P.wood.m, W - 1, 3.0, 1.4, 0, y0 + 1.5, -D / 2 + 1.2)
	for i = 0, 2 do
		local x = -W / 2 + 0.5 + (W - 1) * (i + 0.5) / 3
		k:block(P.wood.l, (W - 1) / 3 - 0.6, 2.2, 0.2, x, y0 + 1.4, -D / 2 + 0.42)
		k:block(clothA, 0.9, 0.9, 0.2, x, y0 + 1.4, -D / 2 + 0.3, 0, { roll = 45 })
	end
	k:block(P.wood.l, W - 0.4, 0.35, 1.9, 0, y0 + 3.15, -D / 2 + 1.2)
	goodsOn(k, goods, 0, y0 + 3.3, -D / 2 + 1.2, W - 2)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local x, z = sx * (W / 2 - 0.5), sz * (D / 2 - 0.5)
			k:octo(P.wood.d, 8.2, 0.7, x, y0, z)
			k:octo(P.brass.m, 0.3, 0.95, x, y0 + 3.5, z)
			k:octo(P.brass.m, 0.3, 0.95, x, y0 + 7.6, z)
		end
	end
	for _, sz in { -1, 1 } do
		k:block(P.wood.m, W + 0.4, 0.5, 0.5, 0, y0 + (sz < 0 and 7.8 or 8.6), sz * (D / 2 - 0.5))
	end
	local n = 7
	local sw = (W + 1) / n
	local slope = math.deg(math.atan(1.6 / (D + 1.6)))
	for i = 0, n - 1 do
		local x = -(W + 1) / 2 + sw * (i + 0.5)
		local col = i % 2 == 0 and clothA or clothB
		k:block(col, sw + 0.02, 0.3, D + 1.8, x, y0 + 8.75, -0.6, 0, { pitch = -slope, smooth = true })
		k:block(col, sw - 0.1, 0.9, 0.2, x, y0 + 7.5, -D / 2 - 1.45, 0, { smooth = true })
		k:wedge(col, sw - 0.1, 0.5, 0.2, x, y0 + 6.8, -D / 2 - 1.45, 0, { roll = 180, smooth = true })
		k:ball(P.saffron.l, 0.3, x, y0 + 6.5, -D / 2 - 1.45)
	end
	k:block(P.wood.m, W - 1, 0.3, 1.2, 0, y0 + 4.3, D / 2 - 1.0)
	k:block(P.wood.m, W - 1, 0.3, 1.2, 0, y0 + 6.2, D / 2 - 1.0)
	k:block(P.wood.d, W - 1, 6.0, 0.3, 0, y0 + 3.2, D / 2 - 0.35)
	goodsOn(k, goods == "cloth" and "pots" or goods, 0, y0 + 4.45, D / 2 - 1.0, W - 2)
	k:merge(C.lantern(0.8, 0.8), 0, y0 + 4.7, -0.5)
	k:merge(C.crate(), W / 2 + 1.6, 0, -1.5, 15)
	k:merge(C.sack(clothB), W / 2 + 1.5, 0, 1.2)
	signBoard(k, signText or name, 0, y0 + 10.4, -D / 2 - 0.6, 6.5)
	k:anchor("Station", 0, y0, -D / 2 - 2, 0, { Station = name })
	return k
end

-- the lobby shop: a plain stall in the lobby's own style. The seven goods are brick meshes the server puts on
-- the "ShopItem" anchors on two shelves behind the merchant, laid out like the shop window's grid as the buyer
-- sees it (top row on the upper boards). The counter stays clear but for a brass tray ("ShopDisplay") where
-- the merchant sets down whatever the buyer picks. He rises out of the trap door in the long step behind.
S.SHOP_ITEMS = { "water", "feed", "torch", "bandage", "shovel", "padlock", "bell" }
S.SHOP_SLOTS = { -- { x, tier }; the buyer faces +z, so +x is on their left
	water = { 5.0, 1 },
	feed = { 3.3, 1 },
	torch = { -3.3, 1 },
	bandage = { -5.0, 1 },
	shovel = { 5.0, 0 },
	padlock = { 3.3, 0 },
	bell = { -3.3, 0 },
}
S.SHOP_SHELF_Z = 2.3
S.SHOP_TIER_Y = { [0] = 3.2, [1] = 5.4 } -- board tops above the plinth

function S.shop()
	local k = Kit.prop("Shop")
	local W, D = 13, 7
	local y0 = 0.8
	k:merge(C.stepPlinth(W, D, y0))
	-- counter: sandstone body, teal tile band with saffron diamonds, light wood top
	local cz, cd, ch = -D / 2 + 1.4, 2.4, 2.6
	k:block(P.stone.l, W - 1, ch, cd, 0, y0 + ch / 2, cz)
	k:block(P.stone.m, W - 0.8, 0.4, cd + 0.2, 0, y0 + 0.2, cz)
	k:block(P.teal.m, W - 1.02, 0.5, 0.1, 0, y0 + 1.75, cz - cd / 2 - 0.02)
	for i = 0, 7 do
		local x = -(W - 2) / 2 + i * (W - 2) / 7
		k:block(P.saffron.m, 0.42, 0.42, 0.1, x, y0 + 1.75, cz - cd / 2 - 0.08, 0, { roll = 45 })
	end
	local top = y0 + ch + 0.15
	k:block(P.wood.l, W - 0.6, 0.3, cd + 0.4, 0, top, cz - 0.1)
	k:block(P.wood.m, W - 0.6, 0.12, 0.12, 0, top - 0.2, cz - cd / 2 - 0.25)
	local surf = top + 0.15
	-- the display tray in the middle of the counter: a small rug under a round brass plate
	local tz = cz + 0.35
	k:block(P.madder.m, 2.6, 0.06, 1.7, 0, surf + 0.03, tz)
	k:block(P.saffron.m, 2.2, 0.07, 1.3, 0, surf + 0.04, tz)
	k:cylV(P.brass.m, 0.1, 1.9, 0, surf + 0.06, tz)
	k:cylV(P.brass.l, 0.05, 1.5, 0, surf + 0.16, tz)
	-- a little at each end: a pile of coins and an open ledger
	for i, c in { { -4.6, 0 }, { -4.25, 0.12 }, { -4.45, 0.24 } } do
		k:cylV(if i == 2 then P.brass.l else P.brass.m, 0.12, 0.6, c[1], surf + c[2], tz - 0.2)
	end
	k:block(P.madder.d, 1.5, 0.12, 1.0, 4.5, surf + 0.06, tz - 0.1, -12)
	k:block(P.cream, 1.36, 0.06, 0.88, 4.5, surf + 0.15, tz - 0.1, -12)
	k:block(P.ink, 0.04, 0.07, 0.86, 4.5, surf + 0.16, tz - 0.1, -12)
	-- the merchant's long step with its trap door (he walks along it to the shelves)
	k:block(P.wood.m, W - 1.6, 0.6, 2.6, 0, y0 + 0.3, 0.9)
	k:block(P.ink, 2.2, 0.05, 1.5, 0, y0 + 0.62, 0.9)
	-- posts, beams, a striped awning in the lobby's teal and cream, scalloped front edge
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local x, z = sx * (W / 2 - 0.5), sz * (D / 2 - 0.5)
			k:octo(P.wood.d, 7.6, 0.7, x, y0, z)
			k:octo(P.brass.m, 0.3, 0.95, x, y0 + 3.2, z)
			k:octo(P.brass.m, 0.3, 0.95, x, y0 + 7.0, z)
		end
	end
	for _, sz in { -1, 1 } do
		k:block(P.wood.m, W + 0.4, 0.5, 0.5, 0, y0 + (sz < 0 and 7.2 or 8.0), sz * (D / 2 - 0.5))
	end
	local n = 9
	local sw = (W + 1) / n
	local slope = math.deg(math.atan(1.0 / (D + 1.6)))
	for i = 0, n - 1 do
		local x = -(W + 1) / 2 + sw * (i + 0.5)
		local col = i % 2 == 0 and P.teal.m or P.cream
		k:block(col, sw + 0.02, 0.3, D + 1.8, x, y0 + 8.05, -0.6, 0, { pitch = -slope, smooth = true })
		-- a short valance, high enough that the top shelf shows under it from the buyer's eye
		k:block(col, sw - 0.1, 0.5, 0.2, x, y0 + 7.45, -D / 2 - 1.42, 0, { smooth = true })
		k:wedge(col, sw - 0.1, 0.4, 0.2, x, y0 + 7.0, -D / 2 - 1.42, 0, { roll = 180, smooth = true })
	end
	-- back wall with a narrow hanging rug between the two shelves
	k:block(P.stone.l, W - 1, 7.2, 0.4, 0, y0 + 3.6, D / 2 - 0.4)
	k:block(P.teal.m, 3.8, 4.6, 0.08, 0, y0 + 4.2, D / 2 - 0.64)
	k:block(P.madder.m, 3.3, 4.0, 0.1, 0, y0 + 4.2, D / 2 - 0.68)
	k:block(P.saffron.m, 1.0, 1.0, 0.1, 0, y0 + 4.2, D / 2 - 0.74, 0, { roll = 45 })
	k:block(P.cream, 0.4, 0.4, 0.1, 0, y0 + 4.2, D / 2 - 0.8, 0, { roll = 45 })
	-- the shelves: two boards each side on brass-capped brackets, a lip along the front
	local sz = S.SHOP_SHELF_Z
	for _, sx in { -1, 1 } do
		local cx = sx * 4.15
		for tier = 0, 1 do
			local by = y0 + S.SHOP_TIER_Y[tier]
			k:block(P.wood.l, 3.7, 0.25, 1.3, cx, by - 0.125, sz + 0.1)
			k:block(P.wood.d, 3.7, 0.18, 0.12, cx, by + 0.02, sz - 0.5)
			for _, bx in { -1.4, 1.4 } do
				k:block(P.wood.d, 0.25, 0.7, 0.9, cx + bx, by - 0.6, sz + 0.3)
				k:block(P.brass.m, 0.3, 0.12, 0.3, cx + bx, by - 0.98, sz + 0.55)
			end
		end
	end
	for _, sx in { -1, 1 } do
		k:merge(C.lantern(0.6, 0.6), sx * (W / 2 + 0.45), y0 + 5.3, -D / 2 - 0.5)
		k:merge(C.pot(P.adobe.m, P.teal.m, 1.1), sx * (W / 2 + 1.1), 0, -D / 2 + 0.8)
	end
	signBoard(k, "SUPPLIES", 0, y0 + 9.6, -D / 2 - 0.9, 6)
	for i, id in S.SHOP_ITEMS do
		local sl = S.SHOP_SLOTS[id]
		k:anchor("ShopItem", sl[1], y0 + S.SHOP_TIER_Y[sl[2]] + 0.02, sz, 0, { Item = id, Slot = i, Tier = sl[2] })
	end
	k:anchor("ShopDisplay", 0, surf + 0.21, tz, 0)
	k:anchor("Station", 0, 0, -D / 2 - 3, 0, { Station = "Shop" })
	k:anchor("ShopkeeperSpot", 0, y0 + 0.6, 0.9, 0)
	return k
end

function S.stableStall(i)
	local k = Kit.prop("StableStall")
	local W, D, H = 10, 12, 12 -- tall enough for a standing camel (head ~9.5 studs)
	k:block(P.saffron.l, W - 0.6, 0.3, D - 0.6, 0, 0.15, 0, 0, { smooth = true })
	for j = 0, 5 do
		k:block(P.saffron.m, 1.6, 0.35, 0.3, -3 + (j % 3) * 2.6, 0.32, -3 + j * 1.4, j * 37, { smooth = true })
	end
	for _, sx in { -1, 1 } do
		for _, z in { -D / 2 + 0.4, D / 2 - 0.4 } do
			k:block(P.wood.d, 0.8, H, 0.8, sx * (W / 2 - 0.4), H / 2, z)
		end
		for r = 0, 3 do
			k:block(r % 2 == 0 and P.wood.m or P.wood.l, 0.4, 0.7, D - 0.8, sx * (W / 2 - 0.4), 0.8 + r * 1.1, 0)
		end
	end
	for r = 0, 4 do
		k:block(r % 2 == 0 and P.wood.m or P.wood.l, W - 0.8, 0.9, 0.4, 0, 0.6 + r * 1.2, D / 2 - 0.4)
	end
	k:block(P.wood.m, 4, 1.4, 1.6, 2.4, 0.7, D / 2 - 1.4)
	k:block(P.water, 3.4, 0.2, 1.0, 2.4, 1.35, D / 2 - 1.4, 0, { smooth = true, tr = 0.2 })
	k:block(P.wood.d, 3.6, 0.8, 0.5, -2.4, 4.5, D / 2 - 0.9)
	k:block(P.saffron.l, 3.2, 1.6, 0.8, -2.4, 3.6, D / 2 - 1.1)
	for j = 0, 3 do
		k:block(P.wood.d, 0.25, 1.8, 0.25, -3.6 + j * 0.8, 3.6, D / 2 - 1.5)
	end
	k:block(P.saffron.l, 2.6, 1.6, 1.8, -3.7, 0.8, -2, 20)
	k:block(P.saffron.m, 2.65, 0.25, 1.85, -3.7, 1.0, -2, 20)
	k:block(P.wood.m, W + 0.4, 0.6, 0.6, 0, H - 0.3, -D / 2 + 0.4)
	k:block(P.wood.m, W + 0.4, 0.6, 0.6, 0, H - 0.3, D / 2 - 0.4)
	for j = 0, 4 do
		k:block(j % 2 == 0 and P.palm.d or P.palm.m, 2.2, 0.4, D + 1.2, -W / 2 + 1 + j * 2, H + 0.2, 0, 0, { smooth = true })
	end
	k:block(P.wood.d, 3.2, 1.2, 0.3, 0, H - 1.5, -D / 2 + 0.05, 0, { name = "Plaque", sign = { text = "STALL " .. tostring(i), color = P.cream, max = 30 }, face = "Front" })
	k:anchor("CamelSlot", 0, 0.3, 0, 0, { Slot = i })
	return k
end

function S.noticeBoard(text)
	local k = Kit.prop("NoticeBoard")
	k:merge(C.stepPlinth(10, 3, 1.0))
	for _, sx in { -1, 1 } do
		k:octo(P.wood.d, 9.4, 0.8, sx * 4.4, 1, 0)
	end
	k:block(P.wood.m, 9.4, 6.2, 0.6, 0, 5.6, 0)
	k:block(P.cobalt.d, 8.4, 5.2, 0.2, 0, 5.6, -0.35)
	k:block(P.brass.m, 9.6, 0.3, 0.8, 0, 8.8, 0)
	k:block(P.brass.m, 9.6, 0.3, 0.8, 0, 2.4, 0)
	local papers = { { -3, 6.8, 4 }, { -0.9, 7.0, -3 }, { 1.4, 6.7, 6 }, { 3.2, 7.1, -5 }, { -2.6, 4.3, -4 }, { -0.2, 4.4, 3 }, { 2.2, 4.2, -2 } }
	for idx, p in papers do
		k:block(idx % 3 == 0 and P.sand.l or P.cream, 1.7, 2.1, 0.1, p[1], p[2], -0.5, 0, { roll = p[3], smooth = true })
		k:block(P.madder.m, 0.35, 0.35, 0.12, p[1], p[2] + 0.75, -0.58)
		k:block(P.ink, 1.1, 0.12, 0.1, p[1], p[2] + 0.1, -0.57, 0, { roll = p[3], smooth = true })
		k:block(P.ink, 0.8, 0.12, 0.1, p[1], p[2] - 0.3, -0.57, 0, { roll = p[3], smooth = true })
	end
	k:gable(P.madder.d, 10.6, 2.6, 1.6, 0, 9.0, 0, 0, P.wood.d)
	signBoard(k, text or "QUEST BOARD", 0, 11.8, -0.2, 6)
	k:anchor("Station", 0, 1, -2.5, 0, { Station = "Board" })
	return k
end

function S.ledger(text)
	local k = Kit.prop("Ledger")
	k:merge(C.stepPlinth(9, 6, 1.0))
	k:chamfer(P.wood.m, 4, 3.2, 2.2, 0, 1, -0.6, 0.3)
	k:block(P.wood.l, 3.4, 2.2, 0.2, 0, 2.4, -1.75)
	k:block(P.cobalt.m, 5.0, 0.3, 3.2, 0, 4.4, -0.6, 0, { pitch = -12 })
	for _, sx in { -1, 1 } do
		k:block(P.cream, 2.2, 0.3, 2.8, sx * 1.2, 4.65, -0.6, 0, { pitch = -12, roll = sx * -6, smooth = true })
		for r = 0, 3 do
			k:block(P.ink, 1.4, 0.05, 0.12, sx * 1.2, 4.83, -1.5 + r * 0.55, 0, { pitch = -12, roll = sx * -6, smooth = true })
		end
		k:block(P.brass.l, 0.5, 0.35, 0.5, sx * 2.35, 4.5, -2.0, 0, { pitch = -12 })
	end
	k:block(P.madder.m, 0.25, 0.1, 1.6, 0.2, 4.8, 0.4, 0, { pitch = -12 })
	k:cylV(P.brass.d, 0.5, 0.6, 2.8, 4.2, -0.2)
	k:cylV(P.ink, 0.2, 0.4, 2.8, 4.7, -0.2)
	for _, x in { -3.2, 3.6 } do
		k:cylV(P.brass.m, 0.3, 0.9, x, 1, -2)
		k:cylV(P.cream, 1.4, 0.45, x, 1.3, -2)
		k:neon(P.flameHot, 0.25, 0.5, 0.25, x, 2.95, -2)
	end
	k:block(P.wood.d, 8.4, 7, 0.6, 0, 4.5, 2.3)
	for r = 0, 2 do
		k:block(P.wood.m, 8.4, 0.35, 1.4, 0, 2.2 + r * 2.2, 1.6)
		for j = 0, 6 do
			k:cylX(j % 3 == 0 and P.sand.l or P.cream, 1.2, 0.55, -3.3 + j * 1.1, 2.7 + r * 2.2, 1.6, 90)
			k:cylX(P.madder.m, 0.2, 0.6, -3.3 + j * 1.1, 2.7 + r * 2.2, 1.6, 90)
		end
	end
	k:block(P.wood.m, 9, 0.6, 1.4, 0, 8.3, 2.0)
	signBoard(k, text or "CARAVAN LEDGER", 0, 10.4, 2.0, 6.4)
	k:anchor("Station", 0, 1, -3.5, 0, { Station = "Ledger" })
	return k
end

function S.storyFire()
	local k = Kit.prop("StoryFire")
	k:merge(C.carpet(P.plum.m, P.saffron.m, P.madder.l, 14, 14))
	for i = 0, 7 do
		local a = math.rad(i * 45)
		k:chamfer(i % 2 == 0 and P.stone.m or P.stone.d, 1.3, 0.9, 1.0, math.cos(a) * 1.9, 0.3, math.sin(a) * 1.9, 0.3, -i * 45)
	end
	for i = 0, 2 do
		k:cylX(P.wood.d, 3.0, 0.5, 0, 0.75 + i * 0.12, 0, i * 60)
	end
	local flames = { { 0, 1.4, 0, 1.2, 1.8, 0 }, { 0.3, 1.2, -0.2, 0.8, 1.4, 30 }, { -0.3, 1.2, 0.3, 0.8, 1.3, -25 }, { 0, 2.2, 0, 0.5, 1.0, 45 } }
	for i, f in flames do
		k:neon(i == 4 and P.flameHot or P.flame, f[4], f[5], f[4], f[1], f[2], f[3], f[6], { nc = true })
	end
	k:neon(P.flameHot, 0.5, 0.8, 0.5, 0, 1.3, 0, 45, { nc = true })
	local seats = { { -4.5, -2, P.madder.m }, { -4.5, 2.5, P.saffron.m }, { 4.5, -2, P.cobalt.m }, { 4.5, 2.5, P.madder.m }, { 0, -4.8, P.teal.m } }
	for _, s in seats do
		k:merge(C.cushion(s[3], P.saffron.l), s[1], 0.36, s[2])
	end
	k:merge(C.cushion(P.plum.l, P.brass.l), 0, 0.36, 4.5)
	k:merge(C.cushion(P.plum.l, P.brass.l), 0, 1.06, 4.5)
	for _, sx in { -1, 1 } do
		k:octo(P.wood.d, 8, 0.6, sx * 6.2, 0, 6.6)
		k:octo(P.wood.d, 6, 0.5, sx * 6.2, 0, 1.4)
	end
	for i = 0, 6 do
		k:block(i % 2 == 0 and P.plum.m or P.saffron.m, 13.4 / 7, 0.3, 6.4, -6.7 + 13.4 / 7 * (i + 0.5), 7.0, 4.0, 0, { pitch = -18, smooth = true })
	end
	k:block(P.plum.d, 13.2, 7.6, 0.3, 0, 3.9, 6.8, 0, { smooth = true })
	for i = 0, 2 do
		k:block(P.saffron.m, 13.25, 0.5, 0.35, 0, 1.5 + i * 2.2, 6.8, 0, { smooth = true })
	end
	for i = 0, 3 do
		k:block(P.saffron.l, 0.6, 0.6, 0.2, -4.5 + i * 3, 5.0, 6.6, 0, { roll = 45 })
	end
	k:merge(C.lantern(0.8, 1), -5.2, 4.3, 5.3)
	k:merge(C.pot(P.adobe.m, P.teal.m, 0.7), 5.4, 0.3, 5.4)
	k:anchor("Storyteller", 0, 0.4, 4.5, 180, { NPC = "Storyteller" })
	k:anchor("Station", 0, 0.4, -6.5, 0, { Station = "Story" })
	return k
end

function S.tailor(text)
	local k = Kit.prop("Tailor")
	k:merge(S.stall("Tailor", P.madder.m, P.cream, "cloth", text or "TAILOR"))
	for _, x in { -7.5, 7.5 } do
		k:octo(P.wood.d, 0.4, 1.6, x, 0, -2)
		k:octo(P.wood.d, 4.2, 0.35, x, 0.4, -2)
		k:block(x < 0 and P.cobalt.m or P.saffron.m, 1.8, 2.2, 1.0, x, 4.8, -2)
		k:block(x < 0 and P.cobalt.l or P.madder.m, 2.1, 0.4, 1.2, x, 5.9, -2)
		k:block(P.brass.m, 0.5, 0.4, 0.5, x, 6.3, -2)
		k:wedge(x < 0 and P.cobalt.m or P.saffron.m, 2.4, 1.6, 1.4, x, 3.2, -2.3, 0, { smooth = true })
	end
	k:block(P.wood.m, 3.2, 6.2, 0.5, -8.2, 3.6, 2.4, 30)
	k:raw("Block", R.Vector3.new(2.4, 5.2, 0.2), Kit.cf(-8.1, 3.7, 2.1, 30), Color3.fromRGB(200, 226, 232), { mat = "Glass", tr = 0.15, smooth = true })
	k:block(P.brass.m, 3.4, 0.4, 0.7, -8.2, 6.8, 2.4, 30)
	k:anchor("Mirror", -7, 0.3, 0.5, 30, { Interact = "Mirror" })
	return k
end

local function tint(prop, col)
	local out = Kit.prop(prop.name .. "Statue")
	for _, p in prop.parts do
		local q = table.clone(p)
		local c = p.color
		local l = 0.55 + 0.6 * (0.3 * c.R + 0.59 * c.G + 0.11 * c.B)
		q.color = Color3.new(math.min(1, col.R * l), math.min(1, col.G * l), math.min(1, col.B * l))
		q.smooth = true
		table.insert(out.parts, q)
	end
	return out
end
S.tint = tint

-- v44: a low three-step podium; on each step a small camel facing the courtyard, and on it the avatar of one of the
-- three best travellers by merit (LeaderboardService seats them on the PodiumSeat anchors, small to match)
S.PODIUM_CAMEL = 0.42
S.PODIUM_SCALE = 1.6 -- the whole stand; LeaderboardService.SCALE sizes the riders to match
function S.rankStone()
	local k = Kit.prop("RankStone")
	local s = S.PODIUM_CAMEL
	k:chamfer(P.stone.d, 24, 0.8, 9, 0, 0, 0, 0.4)
	local pods = { { 0, 2.6, P.gold, 1 }, { -7.4, 1.8, P.silver, 2 }, { 7.4, 1.1, P.bronze, 3 } }
	for _, p in pods do
		local x, h, col, n = p[1], p[2], p[3], p[4]
		k:chamfer(P.stone.m, 6.6, h, 6.6, x, 0.8, 0, 0.35)
		k:block(col, 6.7, 0.35, 6.7, x, 0.8 + h - 0.6, 0)
		k:block(P.stone.l, 1.7, 1.7, 0.3, x, 0.8 + h / 2 - 0.15, -3.35, 0, { roll = 45 })
		k:block(col, 1.0, 1.0, 0.35, x, 0.8 + h / 2 - 0.15, -3.45, 0, { roll = 45 })
		local top = 0.8 + h - 0.25
		k:merge(tint(C.camel("stand"), col), x, top, 0.4, 0, s)
		k:anchor("PodiumSeat", x, top + 8.9 * s, 0.4 + 0.5 * s, 0, { Place = n })
	end
	return k
end

function S.carpetPost(idx)
	local k = Kit.prop("CarpetPost")
	k:chamfer(P.stone.m, 1.8, 0.8, 1.8, 0, 0, 0, 0.3)
	k:octo(P.wood.d, 7, 0.6, 0, 0.8, 0)
	k:octo(P.brass.m, 0.3, 0.9, 0, 6.2, 0)
	k:block(P.wood.m, 3.4, 2.2, 0.4, 0, 5.0, -0.5)
	k:block(P.wood.d, 3.0, 1.8, 0.1, 0, 5.0, -0.75, 0, { name = "Info", sign = { text = "CARAVAN " .. tostring(idx), color = P.cream, max = 30 }, face = "Front" })
	k:merge(C.lantern(0.7), 0, 7.8, 0)
	return k
end

-- a ring of eight straight stones; r = the middle of the stone
local function ring(k, col, r, t, h, y0, o)
	local seg = 2 * (r + t / 2) * math.tan(math.rad(22.5))
	for i = 0, 7 do
		local a = i * 45
		-- every other stone a hair taller, so the tops that meet in the corners never share a plane
		k:block(col, seg, h + (i % 2) * 0.03, t, math.cos(math.rad(a)) * r, y0 + h / 2, math.sin(math.rad(a)) * r, 90 - a, o)
	end
end

-- the courtyard fountain: a stepped pool, two carved bowls, a brass nozzle. Sizes from Shared.Fountain; the client
-- (FountainController) adds the moving water on the "FountainCore" anchor.
function S.fountain()
	local k = Kit.prop("Fountain")
	local R = F.RIM_R
	local flat = { smooth = true }
	k:octo(P.stone.m, 0.4, 2 * (R + 2.4), 0, 0, 0)
	ring(k, P.stone.l, R, 2.0, 1.7, 0.4)
	ring(k, P.teal.m, R + 0.06, 2.0, 0.36, 1.0, flat)
	ring(k, P.stone.l, R, 2.5, 0.4, 2.1)
	-- the tiled bed under the water
	k:octo(P.cobalt.m, 0.2, 2 * (R - 0.9), 0, 0.42, 0)
	k:octo(P.teal.m, 0.1, 13, 0, 0.62, 0)
	k:octo(P.cobalt.d, 0.1, 9, 0, 0.72, 0)
	for i = 0, 7 do
		local a = math.rad(i * 45 + 22.5)
		k:block(P.white, 0.9, 0.12, 0.9, math.cos(a) * 7.5, 0.64, math.sin(a) * 7.5, 45 - math.deg(a), flat)
	end
	local wet = { tr = 0.32, nc = true, name = "FountainWater" }
	local function disc(w)
		k:cylV(P.water, 0.12, w.r * 2, 0, w.y - 0.12, 0, wet)
	end
	disc(F.POOL)
	-- foot, stem and the two bowls, each widening upward
	k:octo(P.stone.m, 1.5, 4.6, 0, 0.4, 0)
	k:octo(P.teal.m, 0.35, 4.8, 0, 1.95, 0)
	k:octo(P.stone.l, 0.5, 3.4, 0, 2.3, 0)
	k:octo(P.stone.l, 1.5, 1.7, 0, 2.8, 0)
	local function bowl(w, t, h, steps)
		local top = w.y - h * 0.45
		for i, f in steps do
			local sh = h * 0.72
			k:octo(i % 2 == 0 and P.stone.m or P.stone.l, sh + 0.12, 2 * w.rim * f, 0, top - (#steps - i + 1) * sh, 0)
		end
		k:octo(P.teal.d, 0.08, 2 * w.rim, 0, top, 0)
		ring(k, P.stone.l, w.rim, t, h, top - 0.02, flat)
		ring(k, P.teal.m, w.rim + 0.05, t, h * 0.3, top + h * 0.2, flat)
		disc(w)
	end
	bowl(F.LOWER, 0.6, 0.75, { 0.45, 0.72, 0.95 })
	k:octo(P.stone.l, 2.1, 1.2, 0, F.LOWER.y - 0.2, 0)
	bowl(F.UPPER, 0.42, 0.55, { 0.5, 0.85 })
	k:octo(P.stone.l, 0.9, 0.7, 0, F.UPPER.y - 0.2, 0)
	k:cylV(P.brass.m, 0.3, 0.9, 0, F.NOZZLE - 0.8, 0)
	k:cylV(P.brass.l, 0.5, 0.45, 0, F.NOZZLE - 0.5, 0)
	k:anchor("FountainCore", 0, 0, 0, 0, {})
	return k
end

function S.camelPen(W, D)
	local k = Kit.prop("CamelPen")
	W, D = W or 26, D or 18
	for i = 0, 6 do
		for _, sz in { -1, 1 } do
			local x = -W / 2 + i * W / 6
			if not (sz < 0 and math.abs(x) < 3) then
				k:octo(P.wood.d, 4.2, 0.7, x, 0, sz * D / 2)
			end
		end
	end
	for i = 1, 3 do
		for _, sx in { -1, 1 } do
			k:octo(P.wood.d, 4.2, 0.7, sx * W / 2, 0, -D / 2 + i * D / 4)
		end
	end
	for _, y in { 1.6, 3.2 } do
		k:block(P.wood.m, W / 2 - 3, 0.4, 0.4, -W / 4 - 1.5, y, -D / 2)
		k:block(P.wood.m, W / 2 - 3, 0.4, 0.4, W / 4 + 1.5, y, -D / 2)
		k:block(P.wood.m, W, 0.4, 0.4, 0, y, D / 2)
		k:block(P.wood.m, 0.4, 0.4, D, -W / 2, y, 0)
		k:block(P.wood.m, 0.4, 0.4, D, W / 2, y, 0)
	end
	for _, sx in { -1, 1 } do
		k:octo(P.wood.d, 6, 0.9, sx * 3, 0, -D / 2)
		k:merge(C.lantern(0.6), sx * 3, 6, -D / 2)
	end
	k:block(P.wood.m, 6.9, 0.6, 0.6, 0, 5.4, -D / 2)
	k:block(P.sand.m, W - 1, 0.25, D - 1, 0, 0.12, 0, 0, { smooth = true })
	k:block(P.wood.m, 6, 1.2, 1.6, -7, 0.6, D / 2 - 2)
	k:block(P.water, 5.4, 0.2, 1.0, -7, 1.25, D / 2 - 2, 0, { smooth = true, tr = 0.2 })
	k:block(P.saffron.l, 2.6, 1.6, 1.8, 8, 0.8, D / 2 - 2.5, 10)
	-- live camels stand here (CamelService): a shared pack camel, kneeling at rest
	k:anchor("PackSlot", 1, 0.3, -0.5, 90, { Slot = 1 })
	signBoard(k, "CAMEL MARKET", 0, 8.4, -D / 2 - 0.4, 6.5)
	k:anchor("Station", 0, 0.3, -D / 2 - 3, 0, { Station = "CamelMarket" })
	return k
end

function S.ustaSpot()
	local k = Kit.prop("UstaSpot")
	k:merge(C.carpet(P.cobalt.m, P.saffron.m, P.madder.m, 7, 9))
	k:merge(C.crate(), 2.2, 0.36, 2.4, 20)
	k:block(P.sand.l, 1.6, 0.1, 1.2, 2.2, 2.42, 2.4, 10, { smooth = true })
	k:cylX(P.sand.l, 1.3, 0.35, 2.0, 2.6, 2.0, 100)
	k:merge(C.lampPost(8), -3.2, 0, 3.5)
	k:merge(C.cushion(P.madder.m), -1, 0.36, 2.8)
	k:anchor("Usta", 0, 0.4, 1, 180, { NPC = "Usta" })
	return k
end

function S.caravanZone(idx, clothA, clothB, clothC)
	local k = Kit.prop("CaravanZone")
	k:merge(C.stepPlinth(10, 10, 0.8))
	for _, sz in { -1, 1 } do
		k:neon(P.lamp, 10.2, 0.12, 0.35, 0, 0.86, sz * 5.1)
		k:neon(P.lamp, 0.35, 0.12, 10.2, sz * 5.1, 0.86, 0)
	end
	k:merge(C.carpet(clothA, clothB, clothC, 8, 8), 0, 0.8, 0)
	for _, sx in { -1, 1 } do
		k:chamfer(P.stone.m, 1.6, 0.8, 1.6, sx * 5.6, 0, -5.6, 0.3)
		k:octo(P.wood.d, 9.6, 0.9, sx * 5.6, 0.8, -5.6)
		k:octo(P.brass.m, 0.35, 1.2, sx * 5.6, 4.0, -5.6)
		k:octo(P.brass.m, 0.35, 1.2, sx * 5.6, 9.6, -5.6)
		k:merge(C.lantern(0.7, 0.9), sx * 6.5, 6.4, -5.6)
	end
	k:block(P.wood.m, 13.7, 0.8, 0.9, 0, 10.6, -5.6)
	k:block(P.brass.m, 13.8, 0.25, 1.0, 0, 11.1, -5.6)
	k:chamfer(P.wood.m, 9.4, 3.6, 0.6, 0, 6.6, -5.6, 0.2)
	k:block(P.wood.d, 8.8, 3.0, 0.15, 0, 8.4, -5.98, 0, { name = "ZoneSign", sign = { text = "CARAVAN " .. tostring(idx), color = P.cream, max = 70 }, face = "Front" })
	k:merge(C.crate(), -3.5, 0, 7.4, 0)
	k:merge(C.crate(), -1.2, 0, 7.4, 0)
	k:merge(C.crate(), -2.35, 2, 7.4, 6)
	k:merge(C.barrel(), 1.3, 0, 7.3)
	k:merge(C.barrel(), 3.5, 0, 7.3)
	k:merge(C.sack(clothB), 4.1, 0, 9.3, 20)
	k:merge(C.sack(clothA), 0.9, 0, 9.6, -15)
	k:anchor("CaravanZone", 0, 3, 0, 0, { CaravanIndex = idx })
	return k
end

return S
