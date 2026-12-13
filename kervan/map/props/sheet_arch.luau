local A = require("./Arch")

return {
	{ name = "gate", prop = A.gate(), w = 50, h = 58 },
	{ name = "arcade", prop = A.arcade(3, 12, 16, 12), w = 38, h = 20 },
	{ name = "wall", prop = A.wall(24, 20, 3, 5), w = 26, h = 24 },
	{ name = "room", prop = A.roomFront(24, 12, { -6, 6 }), w = 26, h = 14 },
	{ name = "tower", prop = A.tower(12, 30), w = 16, h = 34 },
	{ name = "cesme", prop = A.fountainWall(), w = 10, h = 12 },
	{ name = "stair", prop = A.stair(6, 12, 20), w = 10, h = 14, yaw = 90 },
}
