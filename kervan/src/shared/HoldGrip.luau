-- v40 how a small thing sits in the right hand. The server puts the model on the character anchored and unwelded;
-- every client places it each frame after physics, upright (leaning forward only by the pitch below) and gripped
-- at the right place, at the real fist (Controllers/HeldController reads the attributes set by tag). The darbuka
-- is placed on the left hip instead.
local HoldGrip = {}

-- grip: where the hand is on the item, as a share of its height from the bottom; pitch: degrees the top leans
-- forward; hang: the item hangs from the hand like a lantern and swings; scale: the size in the hand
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
	lamp = { grip = 0.97, pitch = 0, hang = true, scale = 0.62 },
	darbuka = { grip = 0, pitch = 0, drum = true },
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
	model:SetAttribute("GripDrum", g.drum == true)
end

-- where the darbuka sits in the UpperTorso's frame: its foot on the left hip, the head turned ahead and to the
-- right, lying almost level so the head faces the right hand
HoldGrip.DRUM_AT = { x = -0.8, y = -0.89, z = -0.08, yaw = -30, pitch = -80 }

function HoldGrip.drum(): CFrame
	local d = HoldGrip.DRUM_AT
	return CFrame.new(d.x, d.y, d.z) * CFrame.Angles(0, math.rad(d.yaw), 0) * CFrame.Angles(math.rad(d.pitch), 0, 0)
end

return HoldGrip
