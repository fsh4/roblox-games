--!strict
-- Puts the brick meshes of the oasis set pieces on their "MeshProp" anchors as the journey sites load. Each asset
-- is fetched once and cloned after that; the bricks' middle lands on the anchor's frame + the entry's centre, so the
-- importer's own pivot does not matter. The map keeps invisible colliders; the meshes never collide.
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local PropModels = require(ReplicatedStorage.Shared.PropModels)

local PropMeshService = {}

type Template = { parts: { MeshPart }, centre: Vector3 }

local templates: { [string]: Template | false } = {}
local waiting: { [string]: { thread } } = {}

local function bounds(parts: { MeshPart }): Vector3
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = -lo
	for _, p in parts do
		local h = p.Size / 2
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local c = p.CFrame * Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)
					lo = lo:Min(c)
					hi = hi:Max(c)
				end
			end
		end
	end
	return (lo + hi) / 2
end

function PropMeshService.template(name: string): Template?
	local t = templates[name]
	if t ~= nil then
		return t or nil
	end
	if waiting[name] then
		table.insert(waiting[name], coroutine.running())
		coroutine.yield()
		return templates[name] or nil
	end
	waiting[name] = {}
	local entry = PropModels[name]
	local result: Template | false = false
	if entry then
		local ok, asset = pcall(InsertService.LoadAsset, InsertService, entry.id)
		if ok and asset then
			local parts = {}
			for _, d in asset:GetDescendants() do
				if d:IsA("MeshPart") then
					table.insert(parts, d)
				end
			end
			if #parts > 0 then
				for _, p in parts do
					p.Parent = nil
				end
				result = { parts = parts, centre = bounds(parts) }
			end
			asset:Destroy()
		else
			warn("[PropMeshService] load failed", name, asset)
		end
	end
	templates[name] = result
	local list = waiting[name]
	waiting[name] = nil
	for _, th in list do
		task.spawn(th)
	end
	return result or nil
end

function PropMeshService.place(anchor: BasePart): Model?
	local name = anchor:GetAttribute("Prop")
	local entry = type(name) == "string" and PropModels[name] or nil
	if not entry or anchor:FindFirstChild("Mesh") then
		return nil
	end
	local t = PropMeshService.template(name :: string)
	if not t or not anchor.Parent then
		return nil
	end
	local k = tonumber(anchor:GetAttribute("Scale")) or 1
	local model = Instance.new("Model")
	model.Name = "Mesh"
	local target = anchor.CFrame * CFrame.new(entry.centre * k)
	for _, src in t.parts do
		local p = src:Clone()
		local rel = CFrame.new(t.centre):ToObjectSpace(p.CFrame)
		p.Size *= k
		p.CFrame = target * (rel - rel.Position) + target:VectorToWorldSpace(rel.Position * k)
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = true
		p.Parent = model
	end
	model.Parent = anchor
	return model
end

local function watch(root: Instance)
	for _, d in root:GetDescendants() do
		if d.Name == "MeshProp" and d:IsA("BasePart") then
			task.spawn(PropMeshService.place, d)
		end
	end
	root.DescendantAdded:Connect(function(d)
		if d.Name == "MeshProp" and d:IsA("BasePart") then
			task.defer(PropMeshService.place, d)
		end
	end)
end

function PropMeshService.start()
	if not Config.isJourney() then
		return
	end
	task.spawn(function()
		local journey = Workspace:WaitForChild("Journey", 60)
		local sites = journey and journey:WaitForChild("Sites", 60)
		if sites then
			watch(sites)
		end
	end)
end

return PropMeshService
