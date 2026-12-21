-- Preview of the class outfits on a block R15 stand-in (default proportions): lune run tools/showroom/outfits.luau
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Scene = require("../../map/lib/Scene")
local env = { Instance = roblox.Instance, CFrame = roblox.CFrame, Vector3 = roblox.Vector3, Color3 = roblox.Color3, Enum = roblox.Enum, math = math, table = table, string = string }
local Props = luau.load(fs.readFile("src/shared/ShowroomProps.luau"), { environment = env })()
local V, CF = roblox.Vector3.new, roblox.CFrame.new
local BODY = {
	Head = { V(1.2, 1.2, 1.2), V(0, 4.55, 0) }, UpperTorso = { V(2, 1.6, 1), V(0, 3.15, 0) }, LowerTorso = { V(2, 0.4, 1), V(0, 2.15, 0) },
	LeftUpperArm = { V(1, 1.2, 1), V(-1.5, 3.3, 0) }, LeftLowerArm = { V(1, 1.1, 1), V(-1.5, 2.25, 0) }, LeftHand = { V(1, 0.4, 1), V(-1.5, 1.5, 0) },
	RightUpperArm = { V(1, 1.2, 1), V(1.5, 3.3, 0) }, RightLowerArm = { V(1, 1.1, 1), V(1.5, 2.25, 0) }, RightHand = { V(1, 0.4, 1), V(1.5, 1.5, 0) },
	LeftUpperLeg = { V(1, 1.1, 1), V(-0.5, 1.4, 0) }, LeftLowerLeg = { V(1, 0.9, 1), V(-0.5, 0.55, 0) }, RightUpperLeg = { V(1, 1.1, 1), V(0.5, 1.4, 0) }, RightLowerLeg = { V(1, 0.9, 1), V(0.5, 0.55, 0) },
}
local f = roblox.Instance.new("Folder")
local x = 0
for _, id in { "Traveler", "Cameleer", "Scout", "Guard", "Healer", "Merchant", "Marksman" } do
	local base = CF(x, 0, 0) * roblox.CFrame.Angles(0, math.pi, 0)
	local parts = {}
	for name, b in BODY do
		local p = roblox.Instance.new("Part")
		p.Size = b[1]
		p.CFrame = base * CF(b[2])
		p.Color = name == "Head" and roblox.Color3.fromRGB(234, 184, 146) or roblox.Color3.fromRGB(110, 120, 140)
		p.Parent = f
		parts[name] = p
	end
	for _, e in Props.class(id, 1) do
		e.part.CFrame = parts[e.on].CFrame * e.cf
		e.part.Parent = f
	end
	x += 6
end
fs.writeFile("build/scene_outfits.json", serde.encode("json", { o = Scene.of(f) }))
