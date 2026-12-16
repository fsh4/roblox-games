-- Puts catalog accessories and Roblox gear on an R15 body by hand (welds to the matching body attachment), so
-- it works on local copies and NPCs alike, with no Humanoid equip logic involved.
local Outfit = {}

local function bodyAttachment(model: Model, name: string): Attachment?
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			local a = p:FindFirstChild(name)
			if a and a:IsA("Attachment") then
				return a
			end
		end
	end
	return nil
end

local function loose(part: BasePart)
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

-- a copy of the accessory, welded where its handle's attachment says (HatAttachment, BodyBackAttachment...)
function Outfit.wear(model: Model, accessory: Accessory): Accessory?
	local a = accessory:Clone()
	local handle = a:FindFirstChild("Handle") :: BasePart?
	if not handle then
		a:Destroy()
		return nil
	end
	for _, w in handle:GetChildren() do
		if w:IsA("JointInstance") or w:IsA("WeldConstraint") then
			w:Destroy()
		end
	end
	local att = handle:FindFirstChildOfClass("Attachment")
	local target = att and bodyAttachment(model, att.Name)
	if not att or not target then
		a:Destroy()
		return nil
	end
	loose(handle)
	handle.CFrame = target.WorldCFrame * att.CFrame:Inverse()
	local w = Instance.new("Weld")
	w.Name = "AccessoryWeld"
	w.Part0 = target.Parent :: BasePart
	w.Part1 = handle
	w.C0 = target.CFrame
	w.C1 = att.CFrame
	w.Parent = handle
	a.Parent = model
	return a
end

-- a gear's parts in the right hand, held the way the tool's Grip says
function Outfit.hold(model: Model, tool: Tool): Model?
	local hand = model:FindFirstChild("RightHand") :: BasePart?
	local grip = hand and hand:FindFirstChild("RightGripAttachment") :: Attachment?
	local handle = tool:FindFirstChild("Handle") :: BasePart?
	if not hand or not grip or not handle then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = "Held"
	local copy = tool:Clone()
	for _, d in copy:GetChildren() do
		d.Parent = m
	end
	copy:Destroy()
	local h = m:FindFirstChild("Handle") :: BasePart
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			loose(d)
		end
	end
	h.CFrame = grip.WorldCFrame * tool.Grip:Inverse()
	local w = Instance.new("Weld")
	w.Name = "RightGrip"
	w.Part0 = hand
	w.Part1 = h
	w.C0 = grip.CFrame
	w.C1 = tool.Grip
	w.Parent = h
	m.Parent = model
	return m
end

-- take off the avatar's own hats and hair (before a class puts something on the head)
function Outfit.bareHead(model: Model)
	for _, d in model:GetChildren() do
		if d:IsA("Accessory") and (d.AccessoryType == Enum.AccessoryType.Hat or d.AccessoryType == Enum.AccessoryType.Hair) then
			d:Destroy()
		end
	end
end

return Outfit
