--!nonstrict
local Clip = require(script.Parent.JarClip)
local Art = {}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
Art.Site = V(0, 0.06, 72)
function Art.sample(f)
	f = math.clamp(f, 0, 179.99)
	local i = math.floor(f) + 1
	local a, b = Clip.Keys[i], Clip.Keys[i + 1]
	local out = {}
	for j, x in a do
		out[j] = x + (b[j] - x) * (f % 1)
	end
	return out
end
local function part(parent, name, color)
	local o = Instance.new("Part")
	o.Name = name
	o.Anchored = true
	o.CanCollide = false
	o.CanQuery = false
	o.CanTouch = false
	o.CastShadow = false
	o.Color = Color3.fromHex(color)
	o.Material = Enum.Material.SmoothPlastic
	o.Parent = parent
	return o
end
function Art.coin(parent)
	local o = part(parent, "Gold", "ffba1c")
	o.Shape = Enum.PartType.Cylinder
	o.Size = V(0.25, 1.35, 1.35)
	o.Material = Enum.Material.Metal
	local glint = part(parent, "Mint", "fff47a")
	glint.Shape = Enum.PartType.Cylinder
	glint.Size = V(0.29, 1, 1)
	local gem = part(parent, "Stamp", "ff9521")
	gem.Size = V(0.32, 0.54, 0.54)
	return { o, glint, gem }
end
function Art.place(coin, cf)
	coin[1].CFrame = cf
	coin[2].CFrame = cf
	coin[3].CFrame = cf * CFrame.Angles(math.pi / 4, 0, 0)
end
function Art.create(parent)
	local model = Instance.new("Model")
	model.Name = "Paw Jar"
	local pile = Instance.new("Model")
	pile.Name = "Treasure"
	local pieces = {}
	for i, row in Clip.Pieces do
		local item = part(if row[11] == 1 then pile else model, row[1], row[8])
		item.Transparency = row[10]
		if row[1] == "Gleam" or row[1] == "Paw" then
			item.Material = Enum.Material.Neon
		end
		pieces[i] = item
	end
	model.WorldPivot = C()
	pile.WorldPivot = C()
	model.Parent = parent
	pile.Parent = parent
	return { shell = model, pile = pile, parts = pieces }
end
function Art.show(j, fraction, hop, stretch, tilt)
	local scale = 1 + 0.25 * fraction
	local pose = C(Art.Site + V(0, hop, 0)) * A(0, 0, tilt)
	local key = math.floor(fraction * 1000 + 0.5) + math.floor(stretch * 1000 + 0.5) * 1001
	if j.last ~= key then
		j.last = key
		for i, r in Clip.Pieces do
			local o = j.parts[i]
			local fill = r[11] == 1
			local z = if fill then 0.93 + r[4] * fraction else r[4]
			local high = if fill then math.max(0.02, r[7] * fraction) else r[7]
			o.Size = V(r[5], high * stretch, r[6]) * scale
			o.CFrame = pose * C(V(r[2], z * stretch, -r[3]) * scale) * A(0, r[9], 0)
			if fill then
				o.Transparency = if fraction == 0 then 1 else 0
			end
		end
		j.shell.WorldPivot = pose
		j.pile.WorldPivot = pose
	elseif j.pose ~= pose then
		j.shell:PivotTo(pose)
		j.pile:PivotTo(pose)
	end
	j.pose = pose
end
return Art
