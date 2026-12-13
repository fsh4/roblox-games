-- Builds a stud-voxel creature from its generated <Name>Data module.
-- Physics: one invisible collider box ("Root", the assembly root). Every visual part is massless, CanCollide off,
-- welded to an invisible bone part; bones hang off Root through Motor6Ds named after the bone (folder "Joints").
-- Animation writes Motor6D.Transform on clients (RigAnimator); nothing here depends on the animation.
local Rig = {}

local STUD_FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }
local PLAIN = { EY = true, WH = true } -- eyes and shines stay smooth

-- opts: collider = Vector3 size (feet at the bottom face), name
function Rig.build(data, opts)
	opts = opts or {}
	local size = opts.collider or Vector3.new(4, 4, 4)
	local lift = size.Y / 2 -- model origin (between the feet) is this far below Root's centre
	local model = Instance.new("Model")
	model.Name = opts.name or "Creature"

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = size
	root.Transparency = 1
	root.CanCollide = true
	root.CanQuery = true
	root.CanTouch = false
	root.CustomPhysicalProperties = PhysicalProperties.new(0.6, 0, 0, 100, 1) -- frictionless: constraints steer it
	root.CFrame = CFrame.new(0, lift, 0)
	root.Parent = model
	model.PrimaryPart = root

	local joints = Instance.new("Folder")
	joints.Name = "Joints"
	joints.Parent = model

	local origin = CFrame.new(0, 0, 0)
	local bones, heads = {}, {}
	for _, b in data.Bones do -- parents come first
		local name, parent, pos = b[1], b[2], b[3]
		heads[name] = pos
		local p = Instance.new("Part")
		p.Name = "B_" .. name
		p.Size = Vector3.one * 0.2
		p.Transparency = 1
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Massless = true
		p.CFrame = origin * CFrame.new(pos)
		p.Parent = model
		bones[name] = p
		local m = Instance.new("Motor6D")
		m.Name = name
		m.Part0 = parent and bones[parent] or root
		m.Part1 = p
		m.C0 = if parent then CFrame.new(pos - heads[parent]) else CFrame.new(pos - Vector3.new(0, lift, 0))
		m:SetAttribute("Parent", parent or "")
		m.Parent = joints
	end

	for _, bx in data.Boxes do
		local bone, key, bsize, pos, xv, yv, zv, shape = bx[1], bx[2], bx[3], bx[4], bx[5], bx[6], bx[7], bx[8]
		local cf = CFrame.fromMatrix(pos, xv, yv, zv)
		local p = Instance.new(shape == "Wedge" and "WedgePart" or "Part")
		if shape == "Cyl" then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Name = key
		p.Size = bsize
		p.CFrame = origin * cf
		p.Color = Color3.fromHex(data.Colors[key])
		if PLAIN[key] then
			p.Material = Enum.Material.SmoothPlastic
		else
			p.Material = Enum.Material.Plastic
			for _, f in STUD_FACES do
				p[f] = Enum.SurfaceType.Studs
			end
		end
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Massless = true
		p.CastShadow = true
		local w = Instance.new("Weld")
		w.Part0 = bones[bone]
		w.Part1 = p
		w.C0 = CFrame.new(heads[bone]):Inverse() * cf -- bone parts are world-aligned in the bind pose
		w.Parent = p
		p.Parent = model
	end
	return model, bones
end

-- attachment on a bone at a model-space position (studs, origin between the feet)
function Rig.attach(bones, data, bone, name, pos)
	local head
	for _, b in data.Bones do
		if b[1] == bone then
			head = b[3]
		end
	end
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = pos - head
	a.Parent = bones[bone]
	return a
end

return Rig
