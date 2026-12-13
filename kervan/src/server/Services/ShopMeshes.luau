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

function ShopMeshes.place(parts: { MeshPart }, entry: ShopModels.Entry, base: CFrame, yaw: number, parent: Instance, name: string, scale: number?): Model
	local model = Instance.new("Model")
	model.Name = name
	local turn = CFrame.Angles(0, math.rad(yaw), 0)
	local k = scale or 1
	for _, mp in parts do
		local key = pieceName(mp.Name)
		local piece = entry.pieces[key]
		if piece then
			mp.Name = key
			mp.Size *= k
			mp.CFrame = base * CFrame.new(piece.c * k) * turn * mp.CFrame.Rotation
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

-- the goods: brick meshes on the shelves' "ShopItem" anchors behind the merchant; the client moves the chosen one
-- to the counter tray (scaled up there) and shows their outline only while its shop window is open
ShopMeshes.SCALE = 0.85 -- shelf size; the client scales the one on the counter up

function ShopMeshes.build(lobby: Instance): Folder?
	local items = {}
	for _, d in lobby:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "ShopItem" then
			table.insert(items, d)
		end
	end
	if #items == 0 then
		return nil
	end
	local folder = Instance.new("Folder")
	folder.Name = "ShopGoods"
	folder.Parent = items[1].Parent
	for _, anchor in items do
		local id = anchor:GetAttribute("Item")
		local entry = type(id) == "string" and ShopModels.Goods[id] or nil
		if entry then
			local gp = load(entry.id)
			if gp then
				local m = ShopMeshes.place(gp, entry, anchor.CFrame, 0, folder, "Good_" .. id, ShopMeshes.SCALE)
				m:SetAttribute("Item", id)
				m.WorldPivot = anchor.CFrame
				local hl = Instance.new("Highlight")
				hl.FillTransparency = 1
				hl.OutlineColor = Color3.fromRGB(255, 243, 214)
				hl.OutlineTransparency = 0.15
				hl.DepthMode = Enum.HighlightDepthMode.Occluded
				hl.Enabled = false
				hl.Parent = m
				local glow = m:FindFirstChild("root_glow2")
				if glow then
					local light = Instance.new("PointLight")
					light.Color = GLOW
					light.Range = 5
					light.Brightness = 1
					light.Parent = glow
				end
			end
		end
	end
	return folder
end

return ShopMeshes
