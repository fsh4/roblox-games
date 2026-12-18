local process = require("@lune/process")
local roblox = require("@lune/roblox")

local which = process.args[1] or "lobby"
local root
if which == "lobby" then
	root = require("./lobby").build(nil)
elseif which == "journey" then
	local Region = require("./journey/Region")
	local Kit = require("./lib/Kit")
	root = roblox.Instance.new("Folder")
	local x = 0
	for _, e in Region.props() do
		if not process.args[2] or e.name == process.args[2] then
			Kit.build(e.k, root, roblox.CFrame.new(x, 0, 0), 1, e.name)
			x += 600
		end
	end
else
	local list = require("./props/sheet_" .. which)
	local Kit = require("./lib/Kit")
	root = roblox.Instance.new("Folder")
	local x = 0
	for _, item in list do
		Kit.build(item.prop, root, roblox.CFrame.new(x, 0, 0), 1, item.name)
		x += 200
	end
end

local function q(v)
	return math.floor(v * 50 + 0.5)
end

local groups = {}
local faces = 0
for _, part in root:GetDescendants() do
	if part:IsA("BasePart") and part.Transparency < 1 and part.ClassName == "Part" and part.Shape == roblox.Enum.PartType.Block then
		local cf, size = part.CFrame, part.Size
		local axes = { cf.RightVector, cf.UpVector, -cf.LookVector }
		local half = { size.X / 2, size.Y / 2, size.Z / 2 }
		for i = 1, 3 do
			for _, sgn in { -1, 1 } do
				local n = axes[i] * sgn
				local c = cf.Position + n * half[i]
				local t1, t2 = axes[i % 3 + 1], axes[(i + 1) % 3 + 1]
				local h1, h2 = half[i % 3 + 1], half[(i + 1) % 3 + 1]
				local key = string.format("%d,%d,%d|%d", q(n.X), q(n.Y), q(n.Z), q(n:Dot(c)))
				groups[key] = groups[key] or {}
				table.insert(groups[key], { part = part, c = c, t1 = t1, t2 = t2, h1 = h1, h2 = h2, tex = i == 2 and (sgn > 0 and part.TopSurface ~= roblox.Enum.SurfaceType.Smooth or sgn < 0 and part.BottomSurface ~= roblox.Enum.SurfaceType.Smooth) })
				faces += 1
			end
		end
	end
end

local function overlap(a, b)
	local axesList = { a.t1, a.t2, b.t1, b.t2 }
	for _, ax in axesList do
		local function extent(f)
			local c = f.c:Dot(ax)
			local r = math.abs(f.t1:Dot(ax)) * f.h1 + math.abs(f.t2:Dot(ax)) * f.h2
			return c - r, c + r
		end
		local a0, a1 = extent(a)
		local b0, b1 = extent(b)
		if math.min(a1, b1) - math.max(a0, b0) < 0.05 then
			return false
		end
	end
	return true
end

local hits = {}
local count = 0
for _, list in groups do
	if #list > 1 and #list < 400 then
		for i = 1, #list do
			for j = i + 1, #list do
				local a, b = list[i], list[j]
				if a.part ~= b.part and (a.part.Color ~= b.part.Color or (a.tex and b.tex)) and overlap(a, b) then
					count += 1
					local key = a.part.Parent.Name .. " / " .. b.part.Parent.Name
					hits[key] = (hits[key] or 0) + 1
					if process.env.ZDEBUG then
						print(key, a.part.Name, b.part.Name, string.format("%.2f %.2f %.2f", a.c.X, a.c.Y, a.c.Z), a.part.Size, b.part.Size)
					end
				end
			end
		end
	end
end
print("faces", faces, "coplanar z-fight overlaps (colour or stud texture)", count)
local sorted = {}
for k, v in hits do
	table.insert(sorted, { k, v })
end
table.sort(sorted, function(a, b)
	return a[2] > b[2]
end)
for i = 1, math.min(40, #sorted) do
	print(sorted[i][2], sorted[i][1])
end
