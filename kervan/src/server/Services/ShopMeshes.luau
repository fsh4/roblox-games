--!strict
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopModels = require(ReplicatedStorage.Shared.ShopModels)

local ShopMeshes = {}

local GLOW = Color3.fromRGB(255, 184, 92)

local function pieceName(n: string): string
	return (string.gsub(n, "%.%d+$", ""))
end

local function load(id: number): { MeshPart }?
	local ok, asset = pcall(InsertService.LoadAsset, InsertService, id)
	if not ok or not asset then
		warn("[ShopMeshes] load failed", id, asset)
		return nil
	end
	local parts = {}
	for _, d in asset:GetDescendants() do
		if d:IsA("MeshPart") then
			table.insert(parts, d)
		end
	end
	for _, mp in parts do
		mp.Parent = nil
	end
	asset:Destroy()
	return parts
end

local function find(parts: { MeshPart }, name: string): MeshPart?
	for _, mp in parts do
		if pieceName(mp.Name) == name then
			return mp
		end
	end
	return nil
end

-- the importer may hand the mesh back turned half way round; the glow piece (lanterns, front) against the
-- body piece tells which way, and the stall's answer is used for the goods too (same pipeline)
function ShopMeshes.facing(parts: { MeshPart }, entry: ShopModels.Entry): number
	local body, glow = find(parts, "root"), find(parts, "root_glow2")
	if not body or not glow then
		return 0
	end
	local want = entry.pieces.root.c - entry.pieces.root_glow2.c
	local got = body.Position - glow.Position
	local best, bestErr = 0, math.huge
	for _, yaw in { 0, 180 } do
		local v = CFrame.Angles(0, math.rad(yaw), 0):VectorToWorldSpace(got)
		local err = (v - want).Magnitude
		if err < bestErr then
			best, bestErr = yaw, err
		end
	end
	return best
end

function ShopMeshes.place(parts: { MeshPart }, entry: ShopModels.Entry, base: CFrame, yaw: number, parent: Instance, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	local turn = CFrame.Angles(0, math.rad(yaw), 0)
	for _, mp in parts do
		local key = pieceName(mp.Name)
		local piece = entry.pieces[key]
		if piece then
			mp.Name = key
			mp.CFrame = base * CFrame.new(piece.c) * turn * mp.CFrame.Rotation
			mp.Anchored = true
			mp.CanCollide = false
			mp.CanTouch = false
			mp.CanQuery = false
			mp.CastShadow = not string.find(key, "glow")
			if string.find(key, "glow") then
				mp.Material = Enum.Material.Neon
				mp.Color = GLOW
				mp.TextureID = ""
			end
			mp.Parent = model
		else
			mp:Destroy()
		end
	end
	model.Parent = parent
	return model
end

function ShopMeshes.build(lobby: Instance): Model?
	local origin, items = nil, {}
	for _, d in lobby:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Name == "ShopModel" then
				origin = d
			elseif d.Name == "ShopItem" then
				table.insert(items, d)
			end
		end
	end
	if not origin then
		return nil
	end
	local parts = load(ShopModels.Stall.id)
	if not parts then
		return nil
	end
	local yaw = ShopMeshes.facing(parts, ShopModels.Stall)
	local stall = ShopMeshes.place(parts, ShopModels.Stall, origin.CFrame, yaw, origin.Parent :: Instance, "StallMesh")
	stall:SetAttribute("Yaw", yaw)
	for _, anchor in items do
		local id = anchor:GetAttribute("Item")
		local entry = type(id) == "string" and ShopModels.Goods[id] or nil
		if entry then
			local gp = load(entry.id)
			if gp then
				local m = ShopMeshes.place(gp, entry, anchor.CFrame, yaw, stall, "Good_" .. id)
				m:SetAttribute("Item", id)
				local glow = m:FindFirstChild("root_glow2")
				if glow then
					local light = Instance.new("PointLight")
					light.Color = GLOW
					light.Range = 6
					light.Brightness = 1.2
					light.Parent = glow
				end
			end
		end
	end
	local glow = stall:FindFirstChild("root_glow2")
	if glow then
		for _, off in { Vector3.new(-6.67, 9.6, -4.6), Vector3.new(6.25, 9.6, -4.6), Vector3.new(0, 11.3, -0.2) } do
			local a = Instance.new("Attachment")
			a.WorldCFrame = origin.CFrame * CFrame.new(off)
			a.Parent = glow
			local light = Instance.new("PointLight")
			light.Color = GLOW
			light.Range = 14
			light.Brightness = 1.1
			light.Shadows = false
			light.Parent = a
		end
	end
	return stall
end

return ShopMeshes
