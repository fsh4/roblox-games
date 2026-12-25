local process = require("@lune/process")
local World = require("./world")
local Engine = World.Engine
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else nil, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.4)
World.client(p)
local first
for _ = 1, 400 do
	World.run(0.05)
	if p:GetAttribute("Loaded") == 1 then
		first = {}
		for _, item in Engine.Preloads do
			if type(item) == "string" or item.ClassName ~= "Folder" then
				table.insert(first, item)
			end
		end
		break
	end
end
assert(first, "the lobby never opened")
local function count(list)
	local ids, meshes, art = {}, 0, 0
	local function add(id, mesh)
		if id and id ~= "" and not ids[id] then
			ids[id] = true
			if mesh then
				meshes += 1
			else
				art += 1
			end
		end
	end
	for _, item in list do
		if type(item) == "string" then
			add(item, false)
		else
			local all = item:GetDescendants()
			table.insert(all, item)
			for _, part in all do
				if part.ClassName == "MeshPart" then
					add(tostring(part.MeshId), true)
				elseif part.ClassName == "Sound" then
					add(tostring(part.SoundId), false)
				end
			end
		end
	end
	return meshes, art, ids
end
local meshes, art, ids = count(first)
local gone = 0
for _, item in World.game:GetService("Workspace"):GetDescendants() do
	if item.ClassName == "MeshPart" and tostring(item.MeshId) ~= "" and not ids[tostring(item.MeshId)] then
		gone += 1
	end
end
World.run(40)
local all = count(Engine.Preloads)
print("meshes before the lobby", meshes, "pictures and sounds", art, "in the lobby but not asked", gone, "meshes after 40 s", all, "problems", World.problems())
assert(meshes < 260 and all > meshes)
