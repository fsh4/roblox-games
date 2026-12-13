--!strict
-- Brick meshes of the lobby shop (tools/models/shop_stall.py, tools/models/shop_goods.py), uploaded as Model
-- assets. pieces: design-space centre of each MeshPart in studs (x right, y up from the ground, front = -z),
-- taken from the GLB bounds; the server uses them to place the meshes whatever pivot the importer gave them.
export type Piece = { c: Vector3, s: Vector3 }
export type Entry = { id: number, pieces: { [string]: Piece } }

local function p(cx: number, cy: number, cz: number, sx: number, sy: number, sz: number): Piece
	return { c = Vector3.new(cx, cy, cz), s = Vector3.new(sx, sy, sz) }
end

local M = {}

M.Stall = {
	id = 109235152093004,
	pieces = {
		root = p(-0.208, 9.375, -1.458, 19.583, 18.75, 13.75),
		root_glow2 = p(0, 10, -2.292, 14.167, 3.333, 5.417),
	},
} :: Entry

M.Goods = {
	water = { id = 109401122955362, pieces = { root = p(0, 0.99, 0, 1.875, 1.979, 1.25) } },
	feed = { id = 82426194375152, pieces = { root = p(-0.052, 0.833, -0.104, 1.979, 1.667, 1.667) } },
	rope = { id = 102226654122884, pieces = { root = p(0.156, 0.521, 0, 1.771, 1.042, 1.458) } },
	torch = {
		id = 104067161853156,
		pieces = { root = p(-0.104, 0.781, 0, 1.042, 1.562, 0.833), root_glow2 = p(0.208, 1.875, 0, 0.625, 0.625, 0.625) },
	},
	bandage = { id = 108227947249268, pieces = { root = p(0, 0.573, -0.052, 1.458, 1.146, 1.146) } },
	shovel = { id = 119707884631522, pieces = { root = p(0, 0.99, 0.573, 1.25, 1.979, 1.354) } },
	padlock = { id = 105306844594048, pieces = { root = p(0.365, 0.729, -0.156, 1.771, 1.458, 0.729) } },
	bell = { id = 99918004635138, pieces = { root = p(0, 0.99, 0, 1.458, 1.979, 1.458) } },
} :: { [string]: Entry }

return M
