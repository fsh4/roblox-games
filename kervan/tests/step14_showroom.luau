-- v20 cloud test: Yusuf's showroom. The stage builds anchored and out of everyone's way, the turntable turns, Yusuf
-- stands beside it (not on it), the camera fits each tab into the free part of the screen on PC and phone shapes,
-- every class outfit fits on a real R15 body, every piece of camel gear rides the camel, and Yusuf has a line for
-- every breed, piece of gear and class.
-- Run: python3 tools/cloud.py run tests/step14_showroom.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Shared = ReplicatedStorage.Shared
local Stage = require(Shared.ShowroomStage)
local Props = require(Shared.ShowroomProps)
local Progress = require(Shared.Progress)
local Shop = require(Shared.Shop)
local Camel = require(Shared.Creatures.Camel)
local RigAnimator = require(Shared.Creatures.RigAnimator)

-- stage -------------------------------------------------------------------------------------------------------------
local model, info = Stage.build(Stage.ORIGIN)
local parts, loose, low = 0, 0, math.huge
for _, d in model:GetDescendants() do
	if d:IsA("BasePart") then
		parts += 1
		if not d.Anchored or d.CanCollide or d.CanQuery then
			loose += 1
		end
		low = math.min(low, d.Position.Y - d.Size.Magnitude / 2)
	end
end
check("the stage builds a few hundred parts", parts > 150 and parts < 700, parts)
check("every stage part is anchored and never collides or blocks clicks", loose == 0, loose)
check("the stage floats far above the lobby", low > 1500, low)
local lights = 0
for _, d in model:GetDescendants() do
	if d:IsA("Light") then
		lights += 1
	end
end
check("the stage is lit by its own lamps", lights >= 4, lights)
check("the turntable has pieces that turn", #info.spin >= 10, #info.spin)

local s = info.spin[1].part
local p0 = s.CFrame
Stage.turn(info, 1.3)
local p1 = s.CFrame
local centre = info.origin * Vector3.new(0, Stage.TOP, 0)
check("turning the table rotates its top pieces about the centre", (p0.Position - p1.Position).Magnitude > 0.01 or p0.LookVector:Dot(p1.LookVector) < 0.99)
check("the top pieces stay on the table", math.abs((p1.Position - centre).Magnitude - (p0.Position - centre).Magnitude) < 0.01)
Stage.turn(info, 0)
check("turning back puts them home", (s.CFrame.Position - p0.Position).Magnitude < 0.01)

for _, kind in { "Camels", "Classes" } do
	local y = Stage.yusuf(info.origin, kind)
	local flat = (y.Position - centre) * Vector3.new(1, 0, 1)
	check(kind .. ": Yusuf stands beside the turntable, not on it", flat.Magnitude > 8.8, flat.Magnitude)
	check(kind .. ": Yusuf stands on the rug", math.abs(y.Position.Y - (info.origin.Y + Stage.RUG)) < 0.01)
	local toCam = info.origin:VectorToWorldSpace(Vector3.new(0, 0, 1))
	check(kind .. ": Yusuf faces the camera side", y.LookVector:Dot(toCam) > 0.5, y.LookVector:Dot(toCam))
end

-- camera fit: project the tab's box corners and Yusuf with a pinhole camera
local function project(cam: CFrame, fov: number, aspect: number, p: Vector3)
	local l = cam:PointToObjectSpace(p)
	local tanV = math.tan(math.rad(fov) / 2)
	local x = (l.X / -l.Z) / (tanV * aspect)
	local y = (l.Y / -l.Z) / tanV
	return (x + 1) / 2, (1 - y) / 2, -l.Z
end
for _, shape in { { "PC", 16 / 9, 0.62 }, { "phone", 2.16, 0.55 }, { "tablet", 4 / 3, 0.58 } } do
	for _, kind in { "Camels", "Classes" } do
		local f = Stage.FRAME[kind]
		local cam = Stage.camera(info.origin, kind, 24, shape[2], shape[3])
		local okAll, worst = true, ""
		for _, dx in { -1, 1 } do
			for _, dy in { -1, 1 } do
				local p = info.origin * (f.centre + Vector3.new(dx * f.halfW, dy * f.halfH, 0))
				local u, v, z = project(cam, 24, shape[2], p)
				if z <= 0 or u < -0.01 or u > shape[3] + 0.01 or v < -0.01 or v > 1.01 then
					okAll = false
					worst = string.format("%.2f,%.2f", u, v)
				end
			end
		end
		check(shape[1] .. " " .. kind .. ": the box fits left of the panel", okAll, worst)
		local yu = Stage.yusuf(info.origin, kind) * Vector3.new(0, 3, 0)
		local u, v = project(cam, 24, shape[2], yu)
		check(shape[1] .. " " .. kind .. ": Yusuf is on screen, left of the panel", u > 0.02 and u < shape[3] and v > 0 and v < 1, string.format("%.2f,%.2f", u, v))
		local local_ = info.origin:PointToObjectSpace(cam.Position)
		check(shape[1] .. " " .. kind .. ": the camera stays inside the stage (front, between the curtains)", local_.Z > 5 and local_.Z < 60 and math.abs(local_.X) < 20 and local_.Y > 1, tostring(local_))
	end
end

-- camel gear --------------------------------------------------------------------------------------------------------
for _, g in Progress.GEAR do
	local list = Props.gear(g.id)
	check("gear " .. g.id .. " has a model", #list >= 3, #list)
end
local look = Camel.visual("Ride", nil)
look.Model.Parent = model
local attached = {}
for _, g in Progress.GEAR do
	for _, p in Props.gear(g.id) do
		p.part.Parent = look.Model
		look:Attach(p.bone, p.part, p.cf)
		table.insert(attached, p.part)
	end
end
local anim = RigAnimator.new(Camel.CLIPS)
anim:Play("Roar", false, 0)
local base = Stage.subject(info.origin, 0.8) * CFrame.new(0, look.Lift, 0)
local far = 0
for _ = 1, 20 do
	look:Update(base, anim:Step(1 / 20))
end
for _, p in attached do
	far = math.max(far, (p.Position - base.Position).Magnitude)
end
check("gear rides the camel while it roars", far < 9, far)
check("the camel has every clip the showroom plays", anim:Has("Idle") and anim:Has("Roar") and anim:Has("Look"))

-- class outfits on a real R15 body ----------------------------------------------------------------------------------
local okRig, rig = pcall(function()
	local d = Instance.new("HumanoidDescription")
	return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
end)
check("an R15 body builds for the outfit test", okRig, rig)
if okRig then
	rig:PivotTo(info.origin * CFrame.new(0, 5, 0))
	rig.HumanoidRootPart.Anchored = true
	rig.Parent = model
	local head = rig.Head
	for _, c in Progress.CLASSES do
		local list = Props.class(c.id, head.Size.Y / 1.2)
		local missing = 0
		local placed = {}
		for _, p in list do
			local on = rig:FindFirstChild(p.on)
			if not on then
				missing += 1
			else
				p.part.CFrame = on.CFrame * p.cf
				p.part.Parent = model
				table.insert(placed, { part = p.part, on = on })
			end
		end
		-- every piece touches its body part or a piece that does (a staff's knob sits on the staff)
		local function touch(a: BasePart, b: BasePart)
			return (a.Position - b.Position).Magnitude <= (a.Size.Magnitude + b.Size.Magnitude) / 2 + 0.05
		end
		local held = {}
		local grew = true
		while grew do
			grew = false
			for i, e in placed do
				if not held[i] then
					local ok = touch(e.part, e.on)
					for j, f in placed do
						if held[j] and touch(e.part, f.part) then
							ok = true
						end
					end
					if ok then
						held[i] = true
						grew = true
					end
				end
			end
		end
		local floating = 0
		for i in placed do
			if not held[i] then
				floating += 1
			end
		end
		check("class " .. c.id .. " has an outfit", #list >= 3, #list)
		check("class " .. c.id .. ": every piece has an R15 part to sit on", missing == 0, missing)
		check("class " .. c.id .. ": every piece is held by the body, none floats", floating == 0, floating)
		check("class " .. c.id .. " has a pose", Props.POSE[c.id] ~= nil)
	end
end

-- catalog class outfits ---------------------------------------------------------------------------------------------
local ClassLook = require(Shared.ClassLook)
local Outfit = require(Shared.Outfit)
local CLS = require(game:GetService("ServerScriptService").Server.Services.ClassLookService)
local okLoad, folder = pcall(CLS.load)
check("the class outfits load from the avatar shop", okLoad and folder ~= nil, folder)
if okLoad and folder then
	for _, c in Progress.CLASSES do
		local f = folder:FindFirstChild(c.id)
		local want, got = 0, 0
		for _, slot in ClassLook.SLOTS do
			want += #(ClassLook.CLASSES[c.id][slot] or {})
		end
		for _, a in (f and f:GetChildren() or {}) do
			if a:IsA("Accessory") then
				got += 1
			end
		end
		check("class " .. c.id .. ": every catalog accessory loaded", got == want, got .. "/" .. want)
		if okRig and f then
			local body = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
			body:PivotTo(info.origin * CFrame.new(0, 5, 0))
			body.HumanoidRootPart.Anchored = true
			body.Parent = model
			local on, far = 0, 0
			for _, a in f:GetChildren() do
				if a:IsA("Accessory") then
					local w = Outfit.wear(body, a)
					if w then
						on += 1
						far = math.max(far, (w.Handle.Position - body.HumanoidRootPart.Position).Magnitude)
					end
				end
			end
			check("class " .. c.id .. ": the accessories sit on the body", on == got and far < 5, on .. " " .. far)
			local tool = f:FindFirstChild("Gear")
			if ClassLook.CLASSES[c.id].gear then
				check("class " .. c.id .. ": its gear loaded", tool ~= nil)
				local held = tool and Outfit.hold(body, tool)
				check("class " .. c.id .. ": the gear sits in the right hand", held ~= nil and (held.Handle.Position - body.RightHand.Position).Magnitude < 3)
			end
		end
	end
end

-- Yusuf's lines -----------------------------------------------------------------------------------------------------
for kind, list in Progress.KINDS do
	for _, it in list do
		local line = Shop.ITEM_LINES[it.id]
		check(kind .. " " .. it.id .. ": Yusuf has a line for it", type(line) == "string" and #line > 20)
		check(kind .. " " .. it.id .. ": the line is plain English text", line ~= nil and not string.find(line, "[^\32-\126]"))
	end
end

model:Destroy()
for _, line in results do
	print(line)
end
print(string.format("STEP14 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
