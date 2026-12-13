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
Screen.sky(gui)
local layer = Instance.new("Frame")
layer.Parent = gui
local refs = Screen.build(layer, Screen.TIPS[2])
check("title reads KERVAN", refs.title.Text == "KERVAN")
Screen.setProgress(refs, 0.5, "Waking the camels...")
check("progress half", math.abs(refs.fill.Size.X.Scale - 0.5) < 1e-3 and refs.percent.Text == "50%", refs.percent.Text)
check("status text", refs.status.Text == "Waking the camels...")
check("small window, not full screen", refs.viewport:IsA("ViewportFrame") and refs.viewport.Size.X.Scale == 0 and refs.viewport.Size.X.Offset <= 600, refs.viewport.Size)
local fv = Screen.feetV()
check("feet line inside the window", fv > 0.55 and fv < 0.9, fv)
local english = true
for _, t in Screen.TIPS do
	if string.find(t, "[\128-\255]") then
		english = false
	end
end
check("tips plain English", english)
local x0 = refs.rows[1].humps[1].f.Position.X.Offset
Screen.step(refs, 1)
check("dunes drift", refs.rows[1].humps[1].f.Position.X.Offset ~= x0)

-- stage in the window
local ok, stage = pcall(Stage.new, refs.viewport, Screen.VIEW, ReplicatedStorage.Shared)
check("stage builds", ok, not ok and stage or nil)
check("window has a camera", refs.viewport.CurrentCamera ~= nil)
local camel = stage.world:FindFirstChild("LoadingCamel")
check("camel look present", camel ~= nil and #camel:GetDescendants() > 20, camel and #camel:GetDescendants())
check("stand-in traveller shown before the avatar", stage.world:FindFirstChild("StandIn") ~= nil)
local before = {}
for _, d in camel:GetDescendants() do
	if d:IsA("BasePart") then
		before[d] = d.CFrame
	end
end
stage:Step(0)
local stone = stage.props[2].p
local stone0 = stone.Position
for _ = 1, 10 do
	stage:Step(1 / 30)
end
local moved = 0
for d, cf in before do
	if (d.CFrame.Position - cf.Position).Magnitude > 0.05 then
		moved += 1
	end
end
check("camel parts animate (walk cycle)", moved > 10, moved)
check("stones slide back", stone.Position.X < stone0.X - 1 or stone.Position.X > stone0.X + 20, stone.Position.X - stone0.X)
local ring = stage.camel.look.Ring.WorldPosition
local last = stage.rope[#stage.rope]
local lastEnd = (last.CFrame * CFrame.new(0, 0, -last.Size.Z / 2)).Position
check("rope reaches the nose ring", (lastEnd - ring).Magnitude < 0.3, (lastEnd - ring).Magnitude)

-- your avatar replaces the stand-in
local okR, rig = pcall(function()
	return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
end)
check("stand-in rig", okR and rig ~= nil, not okR and rig or nil)
if okR and rig then
	rig.Parent = workspace
	check("avatar set", stage:SetAvatar(rig))
	rig:Destroy()
	local av = stage.world:FindFirstChild("LoadingAvatar")
	check("avatar in the window", av ~= nil and av:IsDescendantOf(refs.viewport))
	check("stand-in removed", stage.world:FindFirstChild("StandIn") == nil)
	local nScripts = 0
	for _, d in av:GetDescendants() do
		if d:IsA("BaseScript") then
			nScripts += 1
		end
	end
	check("avatar has no scripts", nScripts == 0)
	stage:Step(1 / 30)
	local first = stage.rope[1]
	local startP = (first.CFrame * CFrame.new(0, 0, first.Size.Z / 2)).Position
	local hand = av:FindFirstChild("RightHand")
	check("rope starts at the hand", hand and (startP - hand.Position).Magnitude < 1.2, hand and (startP - hand.Position).Magnitude)
	local root = av:FindFirstChild("HumanoidRootPart")
	check("avatar ahead of camel", root and root.Position.X > ring.X, root and root.Position)
end
stage:Step(1 / 30)

-- preview dump (window space)
local function c3(c)
	return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
end
local parts = {}
for _, p in stage.world:GetDescendants() do
	if p:IsA("BasePart") and p.Transparency < 1 then
		local l = p.CFrame
		local _, _, _, r00, r01, r02, r10, r11, r12, r20, r21, r22 = l:GetComponents()
		local sh = 0
		if p:IsA("WedgePart") or (p:IsA("Part") and p.Shape == Enum.PartType.Wedge) then
			sh = 1
		elseif p:IsA("Part") and p.Shape == Enum.PartType.Cylinder then
			sh = 2
		elseif p:IsA("Part") and p.Shape == Enum.PartType.Ball then
			sh = 3
		end
		table.insert(parts, { p = { l.X, l.Y, l.Z }, r = { r00, r01, r02, r10, r11, r12, r20, r21, r22 }, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = c3(p.Color), sh = sh, st = 0, m = 0, t = p.Transparency })
	end
end
stage:Destroy()
check("stage cleans up", stage.world.Parent == nil)

table.insert(results, 1, string.format("%d checks, %d failed", #results, failed))
return table.concat(results, "\n"), HttpService:JSONEncode({ kit = parts })
