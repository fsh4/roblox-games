--!strict
-- Brick meshes of the oasis set pieces (tools/models/oasis_props.py), uploaded as Model assets. centre: the middle
-- of the bricks in studs in the prop's own space (x right, y up from the ground, front = -z); size: their extent.
-- The map marks where each goes with a "MeshProp" anchor (attribute Prop, optional Scale).
export type Entry = { id: number, centre: Vector3, size: Vector3 }

local function e(id: number, c: { number }, s: { number }): Entry
	return { id = id, centre = Vector3.new(c[1], c[2], c[3]), size = Vector3.new(s[1], s[2], s[3]) }
end

local M: { [string]: Entry } = {
	Well = e(77758661881635, { 1.667, 9.792, -0.208 }, { 18.333, 19.583, 15.417 }),
	Fountain = e(130359689291965, { 0, 6.458, 0 }, { 27.5, 12.917, 27.5 }),
	Stall_Spice = e(74719574040335, { -0.208, 4.583, -0.833 }, { 15.417, 9.167, 8.333 }),
	Stall_Pots = e(85321862462281, { -0.208, 4.583, -0.833 }, { 15.417, 9.167, 8.333 }),
	Stall_Cloth = e(116337419280948, { 0, 4.583, -0.833 }, { 15, 9.167, 8.333 }),
	Stall_Fruit = e(73105886944943, { 0, 4.583, -0.833 }, { 15.833, 9.167, 8.333 }),
}

return M
