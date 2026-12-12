local R = require("./rbx")
local Brick = require("./Brick")
local Rng = require("./Rng")

local Blockout = {}

function Blockout.zone(parent, name, label, color, x0, y0, z0, x1, y1, z1, extra)
	local model = Brick.model(parent, "BLOCKOUT_" .. name)
	local part = Brick.box(model, name, color, x0, y0, z0, x1, y1, z1, "Flat", extra)
	if label then
		Brick.label(part, label)
	end
	return model, part
end

function Blockout.add(model, name, color, x0, y0, z0, x1, y1, z1, extra)
	return Brick.box(model, name, color, x0, y0, z0, x1, y1, z1, "Flat", extra)
end

function Blockout.ring(model, name, color, cx, cz, inner, outer, y0, y1, segments, seed, skip)
	local rng = Rng.new(seed or 1)
	local parts = {}
	for i = 0, segments - 1 do
		local angle = (i / segments) * math.pi * 2
		if skip and skip(angle) then
			continue
		end
		local radius = (inner + outer) / 2 + rng:range(-8, 8)
		local length = 2 * math.pi * radius / segments * 1.35
		local depth = outer - inner + rng:range(-10, 10)
		local height = y1 - y0 + rng:range(-6, 8)
		local cf = R.CFrame.new(cx + math.cos(angle) * radius, y0 + height / 2, cz + math.sin(angle) * radius)
			* R.CFrame.Angles(0, -angle + math.pi / 2, 0)
		local part = Brick.part(model, {
			name = name .. i,
			size = R.Vector3.new(length, height, depth),
			cf = cf,
			color = color,
			pattern = "Flat",
		})
		table.insert(parts, part)
	end
	return parts
end

return Blockout
