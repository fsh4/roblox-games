-- Loads the class outfits for Yusuf's showroom once, in the lobby: each class's catalog accessories are put on a
-- plain R15 body through a HumanoidDescription and lifted off into ReplicatedStorage.ClassLook.<Class>; a class
-- gear (a Roblox Tool) is loaded with InsertService. Clients copy them onto their own avatar copy.
local Players = game:GetService("Players")
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local ClassLook = require(Shared.ClassLook)

local ClassLookService = {}

local function accessories(look)
	local d = Instance.new("HumanoidDescription")
	for _, slot in ClassLook.SLOTS do
		(d :: any)[slot] = ClassLook.slot(look, slot)
	end
	local ok, model = pcall(Players.CreateHumanoidModelFromDescriptionAsync, Players, d, Enum.HumanoidRigType.R15)
	if not ok then
		warn("[Kervan] class outfit failed: " .. tostring(model))
		return {}
	end
	local out = {}
	for _, a in model:GetChildren() do
		if a:IsA("Accessory") then
			a.Parent = nil
			table.insert(out, a)
		end
	end
	model:Destroy()
	return out
end

function ClassLookService.gear(id)
	local ok, asset = pcall(InsertService.LoadAsset, InsertService, id)
	if not ok then
		warn("[Kervan] class gear failed: " .. tostring(asset))
		return nil
	end
	local tool = asset:FindFirstChildWhichIsA("Tool", true)
	if tool then
		for _, d in tool:GetDescendants() do
			if d:IsA("BaseScript") then
				d:Destroy()
			end
		end
		tool.Parent = nil
	end
	asset:Destroy()
	return tool
end

-- build every class folder; returns the root folder
function ClassLookService.load()
	local root = ReplicatedStorage:FindFirstChild("ClassLook")
	if root then
		return root
	end
	local building = Instance.new("Folder")
	building.Name = "ClassLook"
	for id, look in ClassLook.CLASSES do
		local f = Instance.new("Folder")
		f.Name = id
		for _, a in accessories(look) do
			a.Parent = f
		end
		if look.gear then
			local t = ClassLookService.gear(look.gear)
			if t then
				t.Name = "Gear"
				t.Parent = f
			end
		end
		f.Parent = building
	end
	building.Parent = ReplicatedStorage
	return building
end

function ClassLookService.start()
	if Config.isJourney() then
		return
	end
	task.spawn(ClassLookService.load)
end

return ClassLookService
