local S = require("./Stations")
local A = require("./Arch")
local P = require("../lib/Pal")

local stable = require("../lib/Kit").prop("Stable")
stable:merge(S.stableStall(1))

return {
	{ name = "gate", prop = A.gate(), w = 50, h = 58 },
	{ name = "stall", prop = S.stall("Pazar", P.saffron.m, P.cream, "gear", "PAZAR"), w = 16, h = 13 },
	{ name = "spice", prop = S.stall("Baharat", P.teal.m, P.cream, "spice", "BAHARAT"), w = 16, h = 13 },
	{ name = "tailor", prop = S.tailor(), w = 22, h = 13 },
	{ name = "stable", prop = stable, w = 12, h = 12 },
	{ name = "board", prop = S.noticeBoard(), w = 13, h = 14 },
	{ name = "ledger", prop = S.ledger(), w = 12, h = 12 },
	{ name = "story", prop = S.storyFire(), w = 16, h = 10 },
	{ name = "rank", prop = S.rankStone(), w = 32, h = 18 },
	{ name = "post", prop = S.carpetPost(1), w = 5, h = 9 },
	{ name = "pool", prop = S.pool(13), w = 30, h = 10 },
	{ name = "pen", prop = S.camelPen(), w = 28, h = 12 },
	{ name = "usta", prop = S.ustaSpot(), w = 10, h = 9 },
}
