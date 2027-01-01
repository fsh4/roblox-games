--!nonstrict
-- local stand-ins for models that are not uploaded yet: lune run tools/stub.luau <glb folder> <names...>
local fs, process, serde, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/roblox")
local Instance, CFrame, Vector3 = roblox.Instance, roblox.CFrame, roblox.Vector3

local folder = process.args[1]
for index = 2, #process.args do
	local name = process.args[index]
	local file = fs.readFile(folder .. "/" .. name .. ".glb")
	local long = string.unpack("<I4", file, 13)
	local doc = serde.decode("json", string.sub(file, 21, 20 + long))
	local root = Instance.new("Folder")
	root.Name = name
	for _, node in doc.nodes do
		if node.mesh then
			local view = doc.accessors[doc.meshes[node.mesh + 1].primitives[1].attributes.POSITION + 1]
			local lo, hi = Vector3.new(table.unpack(view.min)), Vector3.new(table.unpack(view.max))
			local part = Instance.new("MeshPart")
			part.Name = node.name
			part.MeshId = "rbxassetid://0?" .. name .. "/" .. node.name
			part.Size = hi - lo
			part.CFrame = CFrame.new((hi + lo) / 2 + Vector3.new(table.unpack(node.translation or { 0, 0, 0 })))
			part.Anchored = true
			part.Parent = root
		end
	end
	fs.writeFile("assets/models/" .. name .. ".rbxm", roblox.serializeModel({ root }))
	print(name, #root:GetChildren())
end
