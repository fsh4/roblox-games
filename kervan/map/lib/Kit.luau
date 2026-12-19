local R = require("./rbx")
local ZFix = require("./ZFix")
local Instance, Vector3, CFrame, Enum = R.Instance, R.Vector3, R.CFrame, R.Enum

local rad = math.rad

local Kit = {}
Kit.__index = Kit

function Kit.prop(name)
	return setmetatable({ name = name, parts = {}, anchors = {} }, Kit)
end

local function yawCF(x, y, z, yaw, pitch, roll)
	return CFrame.new(x, y, z) * CFrame.Angles(0, rad(yaw or 0), 0) * CFrame.Angles(rad(pitch or 0), 0, rad(roll or 0))
end
Kit.cf = yawCF

function Kit:raw(shape, size, cf, color, o)
	o = o or {}
	table.insert(self.parts, {
		shape = shape,
		size = size,
		cf = cf,
		color = color,
		mat = o.mat,
		name = o.name,
		tr = o.tr,
		nc = o.nc,
		smooth = o.smooth,
		attrs = o.attrs,
		face = o.face,
		sign = o.sign,
	})
	return self
end

function Kit:block(col, sx, sy, sz, x, y, z, yaw, o)
	o = o or {}
	return self:raw("Block", Vector3.new(sx, sy, sz), yawCF(x, y, z, yaw, o.pitch, o.roll), col, o)
end

function Kit:box(col, x0, y0, z0, x1, y1, z1, o)
	return self:block(col, math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0), (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, 0, o)
end

function Kit:wedge(col, sx, sy, sz, x, y, z, yaw, o)
	o = o or {}
	return self:raw("Wedge", Vector3.new(sx, sy, sz), yawCF(x, y, z, yaw, o.pitch, o.roll), col, o)
end

function Kit:cylV(col, h, d, x, y0, z, o)
	return self:raw("Cylinder", Vector3.new(h, d, d), CFrame.new(x, y0 + h / 2, z) * CFrame.Angles(0, 0, rad(90)), col, o)
end

function Kit:cylX(col, len, d, x, y, z, yaw, o)
	return self:raw("Cylinder", Vector3.new(len, d, d), yawCF(x, y, z, yaw), col, o)
end

function Kit:ball(col, d, x, y, z, o)
	return self:raw("Ball", Vector3.new(d, d, d), CFrame.new(x, y, z), col, o)
end

function Kit:neon(col, sx, sy, sz, x, y, z, yaw, o)
	o = o or {}
	o.mat = "Neon"
	return self:block(col, sx, sy, sz, x, y, z, yaw, o)
end

function Kit:anchor(name, x, y, z, yaw, attrs)
	table.insert(self.anchors, { name = name, cf = yawCF(x, y, z, yaw), attrs = attrs or {} })
	return self
end

function Kit:bevelTop(col, sx, sz, x, yTop, z, bev, yaw)
	local f = CFrame.new(x, 0, z) * CFrame.Angles(0, rad(yaw or 0), 0)
	local function put(lx, ly, lz, s, ry)
		local c = f * CFrame.new(lx, ly, lz) * CFrame.Angles(0, rad(ry), 0)
		self:raw("Wedge", s, CFrame.new(c.Position.X, yTop + bev / 2, c.Position.Z) * (c - c.Position), col)
	end
	put(0, 0, -sz / 2 + bev / 2, Vector3.new(sx - 2 * bev, bev, bev), 0)
	put(0, 0, sz / 2 - bev / 2, Vector3.new(sx - 2 * bev, bev, bev), 180)
	put(-sx / 2 + bev / 2, 0, 0, Vector3.new(sz - 2 * bev, bev, bev), 90)
	put(sx / 2 - bev / 2, 0, 0, Vector3.new(sz - 2 * bev, bev, bev), -90)
	self:block(col, sx - 2 * bev, bev, sz - 2 * bev, x, yTop + bev / 2, z, yaw)
end

function Kit:chamfer(col, sx, sy, sz, x, y0, z, bev, yaw, topCol)
	bev = bev or math.min(0.6, sy * 0.3)
	self:block(col, sx, sy - bev, sz, x, y0 + (sy - bev) / 2, z, yaw)
	self:bevelTop(topCol or col, sx, sz, x, y0 + sy - bev, z, bev, yaw)
end

function Kit:octo(col, h, w, x, y0, z, yaw)
	local a = w * 0.4142
	local y = y0 + h / 2
	yaw = yaw or 0
	-- each piece inset top+bottom by 0.02 more than the previous so stud faces never coincide
	self:block(col, w, h, a, x, y, z, yaw)
	self:block(col, a, h - 0.04, w, x, y, z, yaw)
	self:block(col, w, h - 0.08, a, x, y, z, yaw + 45)
	self:block(col, a, h - 0.12, w, x, y, z, yaw + 45)
end

function Kit:gable(col, w, d, h, x, y0, z, yaw, ridgeCol)
	local f = CFrame.new(x, y0 + h / 2, z) * CFrame.Angles(0, rad(yaw or 0), 0)
	self:raw("Wedge", Vector3.new(w, h, d / 2), f * CFrame.new(0, 0, -d / 4), col)
	self:raw("Wedge", Vector3.new(w, h, d / 2), f * CFrame.new(0, 0, d / 4) * CFrame.Angles(0, rad(180), 0), col)
	if ridgeCol then
		self:raw("Block", Vector3.new(w + 0.4, 0.5, 0.9), f * CFrame.new(0, h / 2 + 0.1, 0), ridgeCol)
	end
end

function Kit:merge(other, x, y, z, yaw, s)
	s = s or 1
	local f = CFrame.new(x or 0, y or 0, z or 0) * CFrame.Angles(0, rad(yaw or 0), 0)
	for _, p in other.parts do
		local lp = p.cf.Position * s
		local q = table.clone(p)
		q.cf = f * (CFrame.new(lp) * (p.cf - p.cf.Position))
		q.size = p.size * s
		table.insert(self.parts, q)
	end
	for _, a in other.anchors do
		local lp = a.cf.Position * s
		table.insert(self.anchors, { name = a.name, cf = f * (CFrame.new(lp) * (a.cf - a.cf.Position)), attrs = a.attrs })
	end
	return self
end

local SIDES = { "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }

local function makePart(p)
	local cls = "Part"
	if p.shape == "Wedge" then
		cls = "WedgePart"
	elseif p.shape == "Truss" then
		cls = "TrussPart"
	end
	local part = Instance.new(cls)
	part.Name = p.name or (p.shape == "Wedge" and "Wedge" or "Part")
	part.Anchored = true
	if p.shape == "Cylinder" then
		part.Shape = Enum.PartType.Cylinder
	elseif p.shape == "Ball" then
		part.Shape = Enum.PartType.Ball
	end
	part.Size = p.size
	part.CFrame = p.cf
	part.Color = p.color
	if p.mat == "Neon" then
		part.Material = Enum.Material.Neon
	elseif p.mat == "Glass" then
		part.Material = Enum.Material.Glass
	else
		part.Material = Enum.Material.Plastic
	end
	local studs = p.mat == nil and not p.smooth and p.shape == "Block"
	for _, face in SIDES do
		part[face] = Enum.SurfaceType.Smooth
	end
	part.TopSurface = studs and Enum.SurfaceType.Studs or Enum.SurfaceType.Smooth
	part.BottomSurface = studs and Enum.SurfaceType.Inlet or Enum.SurfaceType.Smooth
	if p.tr then
		part.Transparency = p.tr
	end
	if p.nc then
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
	end
	if p.mat == "Neon" then
		part.CastShadow = false
	end
	if p.attrs then
		for k, v in p.attrs do
			part:SetAttribute(k, v)
		end
	end
	return part
end

function Kit.build(prop, parent, cf, s, name)
	s = s or 1
	cf = cf or CFrame.new()
	local model = Instance.new("Model")
	model.Name = name or prop.name
	local built = {}
	for _, p in prop.parts do
		local lp = p.cf.Position * s
		local q = table.clone(p)
		q.cf = cf * (CFrame.new(lp) * (p.cf - p.cf.Position))
		q.size = p.size * s
		local part = makePart(q)
		part.Parent = model
		table.insert(built, part)
		if p.sign then
			Kit.signGui(part, p.sign, p.face or "Front")
		end
	end
	ZFix.resolve(built)
	for _, a in prop.anchors do
		local lp = a.cf.Position * s
		local part = Instance.new("Part")
		part.Name = a.name
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.Transparency = 1
		part.Size = Vector3.new(2, 2, 2)
		part.CFrame = cf * (CFrame.new(lp) * (a.cf - a.cf.Position))
		for k, v in a.attrs do
			part:SetAttribute(k, v)
		end
		part.Parent = model
	end
	model.Parent = parent
	return model
end

Kit.SIGN_FONT = "rbxasset://fonts/families/Fondamento.json"
Kit.SIGN_CHAR_W = 0.48

-- explicit TextSize (TextScaled is unreliable on SurfaceGuis): text fills ~80% of board height,
-- shrinks to fit width; PixelsPerStud chosen so TextSize stays <= 100 (engine cap)
function Kit.signGui(part, sign, face)
	local w, h = part.Size.X, part.Size.Y
	if face == "Left" or face == "Right" then
		w = part.Size.Z
	end
	local text = string.upper(sign.text)
	local pps = math.clamp(math.floor(100 / (h * 0.8)), 16, 60)
	local size = math.min(h * pps * 0.8, w * pps * 0.9 / (#text * Kit.SIGN_CHAR_W))
	size = math.clamp(math.floor(size), 8, 100)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = Enum.NormalId[face]
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pps
	gui.LightInfluence = 0.3
	gui.MaxDistance = 400
	gui:SetAttribute("TextSize", size)
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = R.UDim2.fromScale(1, 1)
	label.FontFace = R.Font.new(Kit.SIGN_FONT, Enum.FontWeight.Regular)
	label.Text = text
	label.TextColor3 = R.Color3.fromRGB(255, 236, 196)
	label.TextScaled = false
	label.TextSize = size
	label.TextWrapped = false
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	local stroke = Instance.new("UIStroke")
	stroke.Color = R.Color3.fromRGB(34, 16, 6)
	stroke.Thickness = math.max(2, math.floor(size / 12))
	stroke.Parent = label
	label.Parent = gui
	gui.Parent = part
	return gui
end

function Kit.count(prop)
	return #prop.parts
end

return Kit
