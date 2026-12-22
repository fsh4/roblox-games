local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Engine = require("./engine")
local Pure = {}

function Pure.load()
	local game = roblox.Instance.new("DataModel")
	local folder = roblox.Instance.new("Folder")
	folder.Name = "Shared"
	local function read(path, parent)
		for _, name in fs.readDir(path) do
			local full = path .. "/" .. name
			if fs.isDir(full) then
				local sub = roblox.Instance.new("Folder")
				sub.Name = name
				sub.Parent = parent
				read(full, sub)
			elseif string.match(name, "%.luau$") then
				local module = roblox.Instance.new("ModuleScript")
				module.Name = string.gsub(name, "%.luau$", "")
				module.Source = fs.readFile(full)
				module.Parent = parent
			end
		end
	end
	read("src/shared", folder)
	folder.Parent = game:GetService("ReplicatedStorage")
	Engine.game = game
	Engine.Context = { side = "server", key = "server" }
	return function(name)
		return Engine.require(folder:FindFirstChild(name))
	end
end

return Pure
