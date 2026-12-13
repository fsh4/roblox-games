local roblox = require("@lune/roblox")
local Enum = roblox.Enum

local Scene = {}

function Scene.of(root)
	local parts = {}
	for _, inst in root:GetDescendants() do
		if inst:IsA("BasePart") and inst.Transparency < 1 then
			local cf = inst.CFrame
			local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
			local c = inst.Color
			local sh = 0
			if inst.ClassName == "WedgePart" then
				sh = 1
			elseif inst.ClassName == "Part" and inst.Shape == Enum.PartType.Cylinder then
				sh = 2
			elseif inst.ClassName == "Part" and inst.Shape == Enum.PartType.Ball then
				sh = 3
			end
			local sign = inst:FindFirstChild("Sign")
			table.insert(parts, {
				p = { cf.Position.X, cf.Position.Y, cf.Position.Z },
				s = { inst.Size.X, inst.Size.Y, inst.Size.Z },
				r = { r00, r01, r02, r10, r11, r12, r20, r21, r22 },
				c = { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) },
				t = inst.Transparency,
				sh = sh,
				m = inst.Material == Enum.Material.Neon and 1 or 0,
				st = inst.TopSurface == Enum.SurfaceType.Studs and 1 or 0,
				l = inst:GetAttribute("Label"),
				g = sign and sign.Text.Text or nil,
				gf = sign and sign.Face.Name or nil,
				gs = sign and (sign:GetAttribute("TextSize") / sign.PixelsPerStud) or nil,
			})
		end
	end
	return parts
end

function Scene.count(root)
	local n = 0
	for _, inst in root:GetDescendants() do
		if inst:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

return Scene
