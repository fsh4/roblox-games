local R = require("./rbx")
local rgb = R.Color3.fromRGB

local function mix(a, b, t)
	return rgb(math.floor(a[1] + (b[1] - a[1]) * t), math.floor(a[2] + (b[2] - a[2]) * t), math.floor(a[3] + (b[3] - a[3]) * t))
end

local function ramp(d, m, l)
	return { d = rgb(d[1], d[2], d[3]), m = rgb(m[1], m[2], m[3]), l = rgb(l[1], l[2], l[3]), ml = mix(m, l, 0.3), md = mix(m, d, 0.25) }
end

local Pal = {
	sand = ramp({ 200, 156, 104 }, { 226, 190, 134 }, { 242, 216, 168 }),
	stone = ramp({ 178, 132, 94 }, { 222, 178, 130 }, { 240, 212, 170 }),
	adobe = ramp({ 168, 106, 82 }, { 204, 142, 108 }, { 228, 176, 138 }),
	wood = ramp({ 92, 58, 38 }, { 134, 88, 56 }, { 176, 122, 80 }),
	teal = ramp({ 18, 112, 128 }, { 34, 166, 176 }, { 120, 214, 208 }),
	cobalt = ramp({ 30, 58, 130 }, { 52, 94, 180 }, { 120, 150, 220 }),
	madder = ramp({ 124, 34, 32 }, { 182, 56, 44 }, { 224, 108, 80 }),
	saffron = ramp({ 178, 108, 22 }, { 230, 164, 42 }, { 248, 208, 110 }),
	brass = ramp({ 138, 92, 32 }, { 210, 158, 62 }, { 248, 212, 122 }),
	palm = ramp({ 66, 104, 40 }, { 100, 146, 52 }, { 146, 186, 78 }),
	plum = ramp({ 74, 30, 74 }, { 120, 50, 110 }, { 176, 102, 160 }),
	camel = ramp({ 150, 104, 66 }, { 196, 146, 96 }, { 226, 186, 136 }),
	cream = rgb(242, 230, 204),
	ink = rgb(40, 30, 28),
	white = rgb(248, 244, 234),
	water = rgb(70, 196, 206),
	lamp = rgb(255, 178, 92),
	flame = rgb(255, 120, 40),
	flameHot = rgb(255, 214, 110),
	silver = rgb(196, 200, 206),
	bronze = rgb(176, 110, 60),
	gold = rgb(240, 186, 52),
}

return Pal
