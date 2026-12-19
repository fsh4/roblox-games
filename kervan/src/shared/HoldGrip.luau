-- v40 how a small thing sits in the right hand. The server welds it to the hand roughly; every client then keeps
-- it upright (tilted only forward by the pitch below) and gripped at the right place on the shaft, whatever the
-- arm is doing (Controllers/HeldController reads the attributes set by tag).
local HoldGrip = {}

-- grip: where the hand is on the item, as a share of its height from the bottom; pitch: degrees the top leans
-- forward; hang: the item hangs from the hand like a lantern and swings
HoldGrip.SHAPES = {
	default = { grip = 0.4, pitch = 0 },
	skin = { grip = 0.5, pitch = 0 },
	flask = { grip = 0.45, pitch = 0 },
	goldskin = { grip = 0.5, pitch = 0 },
	hourglass = { grip = 0.5, pitch = 0 },
	torch = { grip = 0.22, pitch = 14 },
	shovel = { grip = 0.3, pitch = 30 },
	whip = { grip = 0.25, pitch = 38 },
	sword = { grip = 0.2, pitch = 28 },
	lamp = { grip = 0.97, pitch = 0, hang = true },
	goggles = { grip = 0.5, pitch = 90 },
	plate = { grip = 0.5, pitch = 0 },
}

function HoldGrip.of(shape: string?)
	return HoldGrip.SHAPES[shape or ""] or HoldGrip.SHAPES.default
end

-- the attributes the client reads off a held model: the grip height in studs, the pitch and whether it hangs
function HoldGrip.tag(model: Model, shape: string?, height: number)
	local g = HoldGrip.of(shape)
	model:SetAttribute("GripY", g.grip * height)
	model:SetAttribute("GripPitch", g.pitch)
	model:SetAttribute("GripHang", g.hang == true)
end

return HoldGrip
