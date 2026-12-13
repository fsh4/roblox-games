local C = require("./Common")
local P = require("../lib/Pal")

return {
	{ name = "lantern", prop = C.lantern(1), w = 4, h = 4 },
	{ name = "lamppost", prop = C.lampPost(9), w = 5, h = 12 },
	{ name = "crate", prop = C.crate(), w = 4, h = 3 },
	{ name = "sack", prop = C.sack(), w = 3, h = 3 },
	{ name = "pot", prop = C.pot(), w = 3, h = 3 },
	{ name = "barrel", prop = C.barrel(), w = 3, h = 3 },
	{ name = "cushion", prop = C.cushion(P.madder.m), w = 3, h = 2 },
	{ name = "carpet", prop = C.carpet(P.madder.m, P.saffron.m, P.cobalt.m), w = 10, h = 3 },
	{ name = "parapet", prop = C.parapet(16, 3, true), w = 18, h = 5 },
	{ name = "column", prop = C.column(14), w = 5, h = 15 },
	{ name = "palm", prop = C.palm(16, 4), w = 18, h = 22 },
	{ name = "camel", prop = C.camel("stand"), w = 12, h = 12, yaw = 90 },
	{ name = "camelkneel", prop = C.camel("kneel", nil, nil), w = 12, h = 8, yaw = 90 },
	{ name = "flowerpot", prop = C.flowerPot(2), w = 3, h = 4 },
}
