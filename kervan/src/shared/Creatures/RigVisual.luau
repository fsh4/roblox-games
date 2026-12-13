-- Client-side look of a creature: anchored, non-colliding parts that follow an invisible server collider.
-- Every frame Update(rootCF, pose) runs forward kinematics over the bones and moves all parts in one BulkMoveTo.
-- Nothing here is physical or replicated, so animation never fights the physics (no glitching, tiny network cost).
local Workspace = game:GetService("Workspace")
local Rig = require(script.Parent.Rig)

local RigVisual = {}
RigVisual.__index = RigVisual

-- lift = height of the collider centre above the feet (the server Root's CFrame is the collider centre)
function RigVisual.new(data, lift: number, name: string?)
	local self = setmetatable({}, RigVisual)
	local model, bones = Rig.build(data, { collider = Vector3.new(1, lift * 2, 1), name = name })
	self.Order, self.Parent, self.Heads = {}, {}, {}
	for _, b in data.Bones do
		table.insert(self.Order, b[1])
		self.Parent[b[1]] = b[2]
		self.Heads[b[1]] = b[3]
	end
	self.Lift = lift
	self.Parts, self.Offsets, self.BoneOf, self.CFs = {}, {}, {}, {}
	for _, p in model:GetChildren() do
		local w = p:IsA("BasePart") and p:FindFirstChildOfClass("Weld")
		if w then
			table.insert(self.Parts, p)
			table.insert(self.Offsets, w.C0)
			table.insert(self.BoneOf, string.sub(w.Part0.Name, 3))
			w:Destroy()
			p.Anchored = true
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		end
	end
	for _, b in bones do
		b:Destroy()
	end
	model.Root:Destroy()
	model.Joints:Destroy()
	self.Model = model
	self.World = {}
	return self
end

-- an anchored, invisible part that follows a point on a bone (rope ends, effects)
function RigVisual:Socket(bone: string, pos: Vector3, name: string)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.one * 0.2
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Parent = self.Model
	table.insert(self.Parts, p)
	table.insert(self.Offsets, CFrame.new(pos - self.Heads[bone]))
	table.insert(self.BoneOf, bone)
	local a = Instance.new("Attachment")
	a.Name = "A"
	a.Parent = p
	return p, a
end

-- carry extra parts on a bone (cargo on the back); cf = each part's place in the rest pose, model space
function RigVisual:Attach(bone: string, part: BasePart, cf: CFrame)
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	table.insert(self.Parts, part)
	table.insert(self.Offsets, CFrame.new(-self.Heads[bone]) * cf)
	table.insert(self.BoneOf, bone)
	if self.World[bone] then
		part.CFrame = self.World[bone] * self.Offsets[#self.Offsets]
	end
end

function RigVisual:Detach(part: BasePart)
	local i = table.find(self.Parts, part)
	if i then
		table.remove(self.Parts, i)
		table.remove(self.Offsets, i)
		table.remove(self.BoneOf, i)
		table.remove(self.CFs, #self.CFs)
	end
end

function RigVisual:Update(rootCF: CFrame, pose)
	local origin = rootCF * CFrame.new(0, -self.Lift, 0)
	self.Origin = origin
	local W, H = self.World, self.Heads
	for _, name in self.Order do
		local par = self.Parent[name]
		local base = if par then W[par] * CFrame.new(H[name] - H[par]) else origin * CFrame.new(H[name])
		W[name] = base * (pose[name] or CFrame.identity)
	end
	local cfs = self.CFs
	for i, off in self.Offsets do
		cfs[i] = W[self.BoneOf[i]] * off
	end
	if self.Direct then
		-- parts in a ViewportFrame's WorldModel: moved one by one
		for i, p in self.Parts do
			p.CFrame = cfs[i]
		end
	else
		Workspace:BulkMoveTo(self.Parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- how a point carried by a bone has moved from its rest place, in the rest frame at that point
-- (rest = every joint at identity). Riders use it to move with the body under them.
function RigVisual:Delta(bone: string, point: Vector3): CFrame
	local w = self.World[bone]
	if not w then
		return CFrame.identity
	end
	return CFrame.new(-point) * self.Origin:ToObjectSpace(w * CFrame.new(point - self.Heads[bone]))
end

function RigVisual:Destroy()
	self.Model:Destroy()
end

return RigVisual
