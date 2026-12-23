local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
for _, file in fs.readDir("assets/models") do
	if string.match(file, "%.rbxm$") then
		for _, root in roblox.deserializeModel(fs.readFile("assets/models/" .. file)) do
			for _, part in root:GetDescendants() do
				if part:IsA("MeshPart") then
					print(string.match(part.MeshId, "%d+"), "mesh", file)
					if part.TextureID ~= "" then print(string.match(part.TextureID, "%d+"), "texture", file) end
				end
				if part:IsA("SurfaceAppearance") then print(string.match(part.ColorMap, "%d+"), "texture", file) end
			end
		end
	end
end
