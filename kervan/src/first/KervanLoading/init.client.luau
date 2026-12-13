-- KERVAN loading screen (ReplicatedFirst, runs before anything else). Replaces Roblox's default screen with a
-- small desert scene (Stage): your own avatar walking ahead, leading one of the game's camels on a rope, under the
-- KERVAN title and a brass progress bar (Screen). It stays until the place is loaded, your character is in, the
-- client controllers have started and every camel's look is built, so nobody sees a camel pop in unanimated.
-- At least MIN_TIME, at most MAX_WAIT seconds.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

ReplicatedFirst:RemoveDefaultLoadingScreen()

local Screen = require(script:WaitForChild("Screen"))
local Stage = require(script:WaitForChild("Stage"))

local MIN_TIME = 4.5
local MAX_WAIT = 35

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "KervanLoading"
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local curtain = Screen.backdrop(gui)
local layer = Instance.new("Frame")
layer.Name = "Layer"
layer.BackgroundTransparency = 1
layer.Size = UDim2.fromScale(1, 1)
layer.ZIndex = 3
layer.Parent = gui
local uiScale = Instance.new("UIScale")
uiScale.Parent = layer
local refs = Screen.build(layer, Screen.TIPS[math.random(#Screen.TIPS)])
gui.Parent = playerGui

local function fit()
	local s = gui.AbsoluteSize
	if s.X < 1 then
		return
	end
	local k = math.clamp(math.min(s.X / 1280, s.Y / 720) * (if UserInputService.TouchEnabled then 1.2 else 1), 0.45, 1.3)
	uiScale.Scale = k
	layer.Size = UDim2.fromScale(1 / k, 1 / k)
end
fit()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

-- the game's own screens stay hidden while we load, and are given back as they were
local hidden = {}
local function hideOthers()
	for _, g in playerGui:GetChildren() do
		if g:IsA("ScreenGui") and g ~= gui and g.Enabled and not hidden[g] then
			hidden[g] = true
			g.Enabled = false
		end
	end
end

local steps = {
	{ text = "Loading the bazaar...", w = 0.35, done = function()
		return game:IsLoaded()
	end },
	{ text = "Finding your traveler...", w = 0.2, done = function()
		local c = player.Character
		return c ~= nil and c:FindFirstChild("HumanoidRootPart") ~= nil
	end },
	{ text = "Packing the saddlebags...", w = 0.2, done = function()
		return player:GetAttribute("KervanClientReady") == true
	end },
	{ text = "Waking the camels...", w = 0.25, done = function()
		return player:GetAttribute("KervanCamelsReady") == true
	end },
}

local t0 = os.clock()
local stage = nil
local shown = 0
local tipT = 0
local finished = false
local cam = Workspace.CurrentCamera

RunService:BindToRenderStep("KervanLoading", Enum.RenderPriority.Camera.Value + 1, function(dt)
	hideOthers()
	local elapsed = os.clock() - t0
	local target, text, allDone = 0, "Ready!", true
	for _, s in steps do
		if s.done() then
			target += s.w
		else
			allDone, text = false, s.text
			break
		end
	end
	if not allDone then
		target = math.min(target + 0.08 * math.min(elapsed / 10, 1), 0.97)
	end
	shown += (target - shown) * math.min(1, dt * 3)
	Screen.setProgress(refs, shown, text)
	tipT += dt
	if tipT > 6 then
		tipT = 0
		refs.tip.Text = Screen.TIPS[math.random(#Screen.TIPS)]
	end
	refs.title.Rotation = math.sin(elapsed * 0.8) * 1.2
	if stage then
		cam = Workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = Stage.FOV
		cam.CFrame = stage:Step(math.min(dt, 0.1))
	end
	if (allDone and elapsed > MIN_TIME and shown > 0.96) or elapsed > MAX_WAIT then
		finished = true
	end
end)

-- the scene goes up as soon as the shared modules arrive; your avatar joins once its look has loaded
task.spawn(function()
	local Shared = ReplicatedStorage:WaitForChild("Shared", 60)
	if finished then
		return
	end
	stage = Stage.new(Shared)
	TweenService:Create(curtain, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	local char = player.Character or player.CharacterAdded:Wait()
	local waited = os.clock()
	while not player:HasAppearanceLoaded() and os.clock() - waited < 4 do
		task.wait(0.1)
	end
	if not finished and stage then
		stage:AddAvatar(char)
	end
end)

-- your real character waits, frozen in place, while the screen is up
local frozen = nil
local function freeze(char)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if root and not finished then
		root.Anchored = true
		frozen = root
	end
end
if player.Character then
	task.spawn(freeze, player.Character)
end
local charConn = player.CharacterAdded:Connect(freeze)

repeat
	task.wait(0.1)
until finished

Screen.setProgress(refs, 1, "Ready!")
task.wait(0.4)
local cover = TweenService:Create(curtain, TweenInfo.new(0.35), { BackgroundTransparency = 0 })
cover:Play()
cover.Completed:Wait()

RunService:UnbindFromRenderStep("KervanLoading")
charConn:Disconnect()
if stage then
	stage:Destroy()
	stage = nil
end
if frozen and frozen.Parent then
	frozen.Anchored = false
end
cam = Workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Custom
cam.FieldOfView = 70
local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
if hum then
	cam.CameraSubject = hum
end
for g in hidden do
	if g.Parent then
		g.Enabled = true
	end
end
layer.Visible = false
for _, d in gui:GetChildren() do
	if d:IsA("GuiObject") and d ~= curtain then
		d.Visible = false
	end
end
local reveal = TweenService:Create(curtain, TweenInfo.new(0.6), { BackgroundTransparency = 1 })
reveal:Play()
reveal.Completed:Wait()
gui:Destroy()
