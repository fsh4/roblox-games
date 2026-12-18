local R = require("./rbx")
local Vector3 = R.Vector3

local ZFix = {}
ZFix.STEP = 0.034

local function q(v)
	return math.floor(v * 50 + 0.5)
end

local function faceList(part, index)
	local cf, size = part.CFrame, part.Size
	local axes = { cf.RightVector, cf.UpVector, -cf.LookVector }
	local half = { size.X / 2, size.Y / 2, size.Z / 2 }
	local out = {}
	for i = 1, 3 do
		for _, sgn in { -1, 1 } do
			local n = axes[i] * sgn
			local c = cf.Position + n * half[i]
			table.insert(out, {
				part = part,
				index = index,
				axis = i,
				sgn = sgn,
				n = n,
				tex = i == 2 and (sgn > 0 and part.TopSurface ~= R.Enum.SurfaceType.Smooth or sgn < 0 and part.BottomSurface ~= R.Enum.SurfaceType.Smooth),
				c = c,
				t1 = axes[i % 3 + 1],
				t2 = axes[(i + 1) % 3 + 1],
				h1 = half[i % 3 + 1],
				h2 = half[(i + 1) % 3 + 1],
				key = string.format("%d,%d,%d|%d", q(n.X), q(n.Y), q(n.Z), q(n:Dot(c))),
			})
		end
	end
	return out
end

local function overlap(a, b)
	for _, ax in { a.t1, a.t2, b.t1, b.t2 } do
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

function ZFix.resolve(parts)
	for _ = 1, 40 do
		local groups = {}
		for i, part in parts do
			if part.ClassName == "Part" and part.Shape == R.Enum.PartType.Block and part.Transparency < 1 then
				for _, f in faceList(part, i) do
					groups[f.key] = groups[f.key] or {}
					table.insert(groups[f.key], f)
				end
			end
		end
		local grow = {}
		for _, list in groups do
			if #list > 1 and #list < 4000 then
				for i = 1, #list do
					for j = i + 1, #list do
						local a, b = list[i], list[j]
						if a.part ~= b.part and (a.part.Color ~= b.part.Color or (a.tex and b.tex)) and overlap(a, b) then
							local later = a.index > b.index and a or b
							grow[later.part] = grow[later.part] or {}
							grow[later.part][later.axis * 2 + (later.sgn > 0 and 1 or 0)] = later.n
						end
					end
				end
			end
		end
		local n = 0
		for part, faces in grow do
			-- push only the conflicting face outward by STEP (off the 0.05 grid the kits are built on) (keeps the opposite face where it was)
			local s = part.Size
			local add = { 0, 0, 0 }
			local shift = Vector3.new(0, 0, 0)
			for key, normal in faces do
				local ax = key // 2
				add[ax] += ZFix.STEP
				shift += normal * (ZFix.STEP / 2)
			end
			part.Size = Vector3.new(s.X + add[1], s.Y + add[2], s.Z + add[3])
			part.CFrame = part.CFrame + shift
			n += 1
		end
		if n == 0 then
			break
		end
	end
end

return ZFix
