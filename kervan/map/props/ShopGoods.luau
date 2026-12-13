-- The supplies sold at the lobby shop: one small prop per item (sits on a shelf, origin at its base centre).
local Kit = require("../lib/Kit")
local P = require("../lib/Pal")

local G = {}

function G.water()
	local k = Kit.prop("WaterSkin")
	k:ball(P.wood.l, 1.1, 0, 0.55, 0)
	k:ball(P.wood.l, 0.9, 0, 0.85, 0.05)
	k:cylV(P.wood.m, 0.35, 0.32, 0, 1.2, 0)
	k:cylV(P.brass.m, 0.12, 0.4, 0, 1.3, 0)
	k:cylX(P.madder.m, 1.15, 0.12, 0, 0.75, -0.02, 0)
	return k
end

function G.feed()
	local k = Kit.prop("FeedSack")
	k:block(P.sand.md, 1.0, 1.0, 0.75, 0, 0.5, 0)
	k:ball(P.sand.md, 0.8, 0, 1.0, 0)
	k:cylV(P.wood.m, 0.14, 0.42, 0, 1.2, 0)
	k:ball(P.palm.l, 0.3, 0, 1.4, 0)
	k:block(P.madder.m, 0.6, 0.3, 0.05, 0, 0.5, -0.4)
	return k
end

function G.rope()
	local k = Kit.prop("Rope")
	for i = 0, 3 do
		k:cylV(i % 2 == 0 and P.saffron.l or P.sand.d, 0.2, 1.3 - i * 0.12, 0, i * 0.2, 0)
	end
	k:cylV(P.wood.d, 0.82, 0.5, 0, 0, 0)
	k:cylX(P.saffron.l, 0.7, 0.15, 0.55, 0.3, -0.3, 40)
	return k
end

function G.torch()
	local k = Kit.prop("Torch")
	k:block(P.wood.d, 0.25, 1.3, 0.25, 0, 0.65, 0, 0, { roll = 12 })
	k:block(P.madder.d, 0.42, 0.35, 0.42, -0.14, 1.35, 0, 0, { roll = 12 })
	k:ball(P.flame, 0.4, -0.18, 1.7, 0, { mat = "Neon" })
	k:ball(P.lamp, 0.25, -0.2, 1.9, 0, { mat = "Neon" })
	k:block(P.wood.m, 0.8, 0.12, 0.5, 0, 0.06, 0)
	return k
end

function G.bandage()
	local k = Kit.prop("Bandage")
	k:cylX(P.white, 0.7, 0.7, -0.25, 0.35, 0, 90)
	k:cylX(P.cream, 0.72, 0.3, -0.25, 0.35, 0, 90)
	k:cylX(P.white, 0.6, 0.55, 0.45, 0.28, 0.1, 70)
	k:block(P.madder.m, 0.3, 0.1, 0.3, 0.45, 0.6, 0.1)
	return k
end

function G.shovel()
	local k = Kit.prop("Shovel")
	k:block(P.wood.m, 0.18, 1.5, 0.18, 0, 0.95, 0, 0, { roll = -14 })
	k:block(P.wood.d, 0.5, 0.14, 0.18, 0.19, 1.72, 0, 0, { roll = -14 })
	k:block(P.silver, 0.6, 0.65, 0.1, -0.13, 0.3, 0, 0, { roll = -14 })
	k:wedge(P.silver, 0.6, 0.2, 0.1, -0.08, 0.0, 0, 0, { roll = 166 })
	return k
end

function G.padlock()
	local k = Kit.prop("Padlock")
	k:block(P.brass.m, 0.8, 0.65, 0.35, 0, 0.33, 0)
	k:block(P.brass.d, 0.2, 0.3, 0.05, 0, 0.35, -0.19)
	for _, sx in { -1, 1 } do
		k:block(P.silver, 0.12, 0.45, 0.12, sx * 0.26, 0.85, 0)
	end
	k:block(P.silver, 0.64, 0.12, 0.12, 0, 1.08, 0)
	return k
end

function G.bell()
	local k = Kit.prop("CamelBell")
	k:cylV(P.brass.m, 0.75, 0.85, 0, 0.1, 0)
	k:cylV(P.brass.l, 0.3, 0.6, 0, 0.85, 0)
	k:cylV(P.brass.d, 0.12, 1.0, 0, 0.05, 0)
	k:ball(P.brass.d, 0.25, 0, 0.0, 0)
	k:block(P.madder.m, 0.12, 0.5, 0.12, 0, 1.35, 0)
	k:cylX(P.madder.m, 0.6, 0.12, 0, 1.6, 0, 0)
	return k
end

return G
