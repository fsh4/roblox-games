-- Step 7 cloud test: the loading screen (ReplicatedFirst.KervanLoading). Builds its UI and its 3D stage on the
-- server (same modules the client runs), steps the scene, adds a stand-in avatar and checks the lead rope.
-- Second result: the stage as preview JSON (tools/preview) for a render.
-- Run: python3 tools/cloud.py run tests/step7_loading.luau <version>
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local loader = ReplicatedFirst:FindFirstChild("KervanLoading")
check("loading script in ReplicatedFirst", loader ~= nil and loader:IsA("LocalScript"), loader and loader.ClassName)
check("Screen and Stage modules", loader and loader:FindFirstChild("Screen") and loader:FindFirstChild("Stage"))

local Screen = require(loader.Screen)
local Stage = require(loader.Stage)

-- UI
local gui = Instance.new("ScreenGui")
Screen.backdrop(gui)
local layer = Instance.new("Frame")
layer.Parent = gui
local refs = Screen.build(layer, Screen.TIPS[2])
check("title reads KERVAN", refs.title.Text == "KERVAN")
Screen.setProgress(refs, 0.5, "Waking the camels...")
check("progress half", math.abs(refs.fill.Size.X.Scale - 0.5) < 1e-3 and refs.percent.Text == "50%", refs.percent.Text)
check("status text", refs.status.Text == "Waking the camels...")
local english = true
for _, t in Screen.TIPS do
	if string.find(t, "[\128-\255]") then
		english = false
	end
end
check("tips plain English", english)

-- stage
local ok, stage = pcall(Stage.new, ReplicatedStorage.Shared)
check("stage builds", ok, not ok and stage or nil)
local camel = stage.folder:FindFirstChild("LoadingCamel")
check("camel look present", camel ~= nil and #camel:GetDescendants() > 20, camel and #camel:GetDescendants())
local legParts, leg0 = {}, {}
for _, d in camel:GetDescendants() do
	if d:IsA("BasePart") then
		table.insert(legParts, d)
		leg0[d] = stage.camel.cf:ToObjectSpace(d.CFrame)
	end
end
local stone = stage.layers[1].parts[3]
local stone0 = stone.Position
local cf
for _ = 1, 20 do
	cf = stage:Step(1 / 30)
end
check("ground slides back", stone.Position.X < stone0.X - 3, stone.Position.X - stone0.X)
local moved = 0
for _, d in legParts do
	if (stage.camel.cf:ToObjectSpace(d.CFrame).Position - leg0[d].Position).Magnitude > 0.05 then
		moved += 1
	end
end
check("camel parts animate (walk cycle)", moved > 10, moved)
check("camera looks at the camel", cf and (cf.Position - stage.camel.cf.Position).Magnitude < 45)
for _ = 1, 300 do
	stage:Step(1 / 10)
end
local minX, maxX = math.huge, -math.huge
for _, p in stage.layers[1].parts do
	local x = stage.origin:PointToObjectSpace(p.Position).X
	minX, maxX = math.min(minX, x), math.max(maxX, x)
end
check("ground still covers the view after 30 s", minX < -40 and maxX > 40, string.format("%.0f..%.0f", minX, maxX))

-- avatar stand-in
local okR, rig = pcall(function()
	return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
end)
check("stand-in rig", okR and rig ~= nil, not okR and rig or nil)
if okR and rig then
	rig.Parent = workspace
	check("avatar added", stage:AddAvatar(rig))
	rig:Destroy()
	local av = stage.folder:FindFirstChild("LoadingAvatar")
	local beam = av and av:FindFirstChild("Lead", true)
	check("lead rope from hand to nose ring", beam and beam.Attachment0 and beam.Attachment1 == stage.camel.look.Ring)
	check("avatar has no scripts", av and #(function()
		local s = {}
		for _, d in av:GetDescendants() do
			if d:IsA("BaseScript") then
				table.insert(s, d)
			end
		end
		return s
	end)() == 0)
	local root = av and av:FindFirstChild("HumanoidRootPart")
	local rel = root and stage.origin:PointToObjectSpace(root.Position)
	check("avatar ahead of camel", rel and rel.X > 4, rel)
end
stage:Step(1 / 30)

-- preview dump in origin space
local function c3(c)
	return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
end
local parts = {}
for _, p in stage.folder:GetDescendants() do
	if p:IsA("BasePart") and p.Transparency < 1 then
		local l = stage.origin:ToObjectSpace(p.CFrame)
		local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = l:GetComponents()
		local sh = 0
		if p:IsA("WedgePart") or (p:IsA("Part") and p.Shape == Enum.PartType.Wedge) then
			sh = 1
		elseif p:IsA("Part") and p.Shape == Enum.PartType.Cylinder then
			sh = 2
		elseif p:IsA("Part") and p.Shape == Enum.PartType.Ball then
			sh = 3
		end
		local col = p.Color
		if p.Name == "Head" and p:IsA("BasePart") and p.Parent.Name == "LoadingAvatar" then
			col = Color3.fromRGB(234, 184, 146)
		end
		table.insert(parts, {
			p = { l.X, l.Y, l.Z },
			r = { r00, r01, r02, r10, r11, r12, r20, r21, r22 },
			s = { p.Size.X, p.Size.Y, p.Size.Z },
			c = c3(col),
			sh = sh,
			st = if p.TopSurface == Enum.SurfaceType.Studs then 1 else 0,
			m = 0,
			t = p.Transparency,
		})
	end
end
local cam = stage.origin:ToObjectSpace(stage:CameraCFrame())
stage:Destroy()
check("stage cleans up", stage.folder.Parent == nil)

table.insert(results, 1, string.format("%d checks, %d failed", #results, failed))
return table.concat(results, "\n"), HttpService:JSONEncode({ kit = parts, cam = { cam.X, cam.Y, cam.Z, cam.LookVector.X, cam.LookVector.Y, cam.LookVector.Z } })
