-- KERVAN loading screen (ReplicatedFirst, runs before anything else). Replaces Roblox's default screen with a
-- flat desert poster (Screen) and a small window in its middle where your avatar leads a camel (Stage). It stays
-- until the place is loaded, your character is in, the client controllers have started and every camel's look
-- is built, so nobody sees a camel pop in unanimated. v25: it also preloads every mesh, texture, sound and icon the
-- game uses (ContentProvider), so nothing shows up invisible or silent the first time. At least MIN_TIME, at most
-- MAX_WAIT seconds.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

ReplicatedFirst:RemoveDefaultLoadingScreen()

local Screen = require(script:WaitForChild("Screen"))
local Stage = require(script:WaitForChild("Stage"))

local MIN_TIME = 10
local MAX_WAIT = 40

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "KervanLoading"
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Screen.sky(gui)
local layer = Instance.new("Frame")
layer.Name = "Layer"
layer.BackgroundTransparency = 1
layer.Size = UDim2.fromScale(1, 1)
layer.ZIndex = 2
layer.Parent = gui
local uiScale = Instance.new("UIScale")
uiScale.Parent = layer
local refs = Screen.build(layer, Screen.TIPS[math.random(#Screen.TIPS)])
local curtain = Screen.curtain(gui)
gui.Parent = playerGui

local function fit()
	local s = gui.AbsoluteSize
	if s.X < 1 then
		return
	end
	local k = math.clamp(math.min(s.X / 1280, s.Y / 720), 0.4, 1.4)
	uiScale.Scale = k
	layer.Size = UDim2.fromScale(1 / k, 1 / k)
	Screen.place(refs, s.X / k)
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

-- every asset id the game names: meshes and textures under the world and the shared folders, plus the sounds and
-- icons the scripts make on the fly
local preloaded = false
local preloadShare = 0
local function idsIn(t: any, out: { string }, seen: { [any]: boolean })
	if seen[t] then
		return
	end
	seen[t] = true
	for _, v in t do
		if type(v) == "number" and v > 100000 then
			table.insert(out, "rbxassetid://" .. tostring(v))
		elseif type(v) == "string" and string.sub(v, 1, 13) == "rbxassetid://" then
			table.insert(out, v)
		elseif type(v) == "table" then
			idsIn(v, out, seen)
		end
	end
end
task.spawn(function()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	local list: { any } = { workspace }
	local shared = ReplicatedStorage:WaitForChild("Shared", 10)
	for _, d in ReplicatedStorage:GetChildren() do
		if d ~= shared then
			table.insert(list, d)
		end
	end
	if shared then
		local seen = {}
		for name, key in { Sounds = "", Enemies = "ANIMS" } do
			local m = shared:FindFirstChild(name)
			local ok, t = pcall(require, m)
			if ok and type(t) == "table" then
				local sub = if key == "" then t else t[key]
				if type(sub) == "table" then
					idsIn(sub, list, seen)
				end
			end
		end
		local ui = shared:FindFirstChild("Ui")
		local theme = ui and ui:FindFirstChild("Theme")
		local ok, t = pcall(require, theme)
		if ok and type(t) == "table" and type(t.IMG) == "table" then
			idsIn(t.IMG, list, seen)
		end
	end
	local total, done = #list, 0
	local batch = 40
	for i = 1, total, batch do
		local part = {}
		for j = i, math.min(i + batch - 1, total) do
			table.insert(part, list[j])
		end
		pcall(ContentProvider.PreloadAsync, ContentProvider, part)
		done += #part
		preloadShare = done / math.max(1, total)
	end
	preloaded = true
end)

local steps = {
	{ text = "Loading the bazaar...", w = 0.2, done = function()
		return game:IsLoaded()
	end },
	{ text = "Loading the desert...", w = 0.15, share = function()
		return preloadShare
	end, done = function()
		return preloaded
	end },
	{ text = "Finding your traveller...", w = 0.15, done = function()
		local c = player.Character
		return c ~= nil and c:FindFirstChild("HumanoidRootPart") ~= nil
	end },
	{ text = "Packing the saddlebags...", w = 0.2, done = function()
		return player:GetAttribute("KervanClientReady") == true
	end },
	{ text = "Waking the camels...", w = 0.3, done = function()
		return player:GetAttribute("KervanCamelsReady") == true
	end },
}

local t0 = os.clock()
local stage = nil
local shown = 0
local tipT = 0
local finished = false

local conn = RunService.RenderStepped:Connect(function(dt)
	hideOthers()
	dt = math.min(dt, 0.1)
	local elapsed = os.clock() - t0
	local target, text, allDone = 0, "Ready!", true
	for _, s in steps do
		if s.done() then
			target += s.w
		else
			allDone, text = false, s.text
			if s.share then
				text = string.format("%s %d%%", s.text, math.floor(s.share() * 100))
			end
			break
		end
	end
	-- the bar never runs ahead of the clock: the full bar takes at least MIN_TIME
	target = math.min(target, elapsed / MIN_TIME)
	if not allDone then
		target = math.min(target, 0.96)
	end
	shown += (target - shown) * math.min(1, dt * 4)
	Screen.setProgress(refs, shown, if allDone and shown < 0.99 then "Almost there..." else text)
	Screen.step(refs, dt)
	tipT += dt
	if tipT > 6 then
		tipT = 0
		refs.tip.Text = Screen.TIPS[math.random(#Screen.TIPS)]
	end
	refs.title.Rotation = math.sin(elapsed * 0.8) * 1.2
	if stage then
		stage:Step(dt)
	end
	if (allDone and elapsed >= MIN_TIME and shown > 0.985) or elapsed > MAX_WAIT then
		finished = true
	end
end)

-- the little scene goes up as soon as the shared modules arrive (the camel comes from them); the stand-in
-- traveller is replaced by your avatar once your character and its look have loaded
task.spawn(function()
	local Shared = ReplicatedStorage:WaitForChild("Shared", 30)
	stage = Stage.new(refs.viewport, Screen.VIEW, Shared)
	local char = player.Character or player.CharacterAdded:Wait()
	local waited = os.clock()
	while not player:HasAppearanceLoaded() and os.clock() - waited < 6 do
		task.wait(0.1)
	end
	char:WaitForChild("HumanoidRootPart", 5)
	task.wait(0.2)
	if not finished and stage then
		stage:SetAvatar(player.Character or char)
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
task.wait(0.5)
local cover = TweenService:Create(curtain, TweenInfo.new(0.35), { BackgroundTransparency = 0 })
cover:Play()
cover.Completed:Wait()

conn:Disconnect()
charConn:Disconnect()
if stage then
	stage:Destroy()
	stage = nil
end
if frozen and frozen.Parent then
	frozen.Anchored = false
end
for g in hidden do
	if g.Parent then
		g.Enabled = true
	end
end
for _, d in gui:GetChildren() do
	if d:IsA("GuiObject") and d ~= curtain then
		d.Visible = false
	end
end
local reveal = TweenService:Create(curtain, TweenInfo.new(0.6), { BackgroundTransparency = 1 })
reveal:Play()
reveal.Completed:Wait()
gui:Destroy()
