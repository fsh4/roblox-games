local S = require("./Stations")
local A = require("./Arch")
local P = require("../lib/Pal")

local stable = require("../lib/Kit").prop("Stable")
stable:merge(S.stableStall(1))

return {
	{ name = "zone", prop = S.caravanZone(2, P.madder.m, P.saffron.m, P.cobalt.m), w = 16, h = 13, yaw = 180 },
	{ name = "stall", prop = S.stall("Market", P.saffron.m, P.cream, "gear", "MARKET"), w = 16, h = 13 },
	{ name = "spice", prop = S.stall("Spice", P.teal.m, P.cream, "spice", "SPICES"), w = 16, h = 13 },
	{ name = "tailor", prop = S.tailor(), w = 22, h = 13 },
	{ name = "stable", prop = stable, w = 12, h = 12 },
	{ name = "board", prop = S.noticeBoard(), w = 13, h = 14 },
	{ name = "ledger", prop = S.ledger(), w = 12, h = 12 },
	{ name = "story", prop = S.storyFire(), w = 16, h = 10 },
	{ name = "rank", prop = S.rankStone(), w = 32, h = 18 },
	{ name = "post", prop = S.carpetPost(1), w = 5, h = 9 },
	{ name = "fountain", prop = S.fountain(), w = 30, h = 10 },
	{ name = "pen", prop = S.camelPen(), w = 28, h = 12 },
	{ name = "usta", prop = S.ustaSpot(), w = 10, h = 9 },
}
