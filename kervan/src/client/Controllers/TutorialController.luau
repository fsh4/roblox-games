-- tutorial for a first journey (v26). Roblox's onboarding guide: teach only the essentials, reach the fun fast,
-- teach the rest when it comes up, end on a moment of joy with the next goals. Four steps (water, drink, ride,
-- gallop the first km); loading heavy things and the camel bags are taught as one-time tips the first time they
-- matter. A small quest tracker at the top left says what and how; the world shows where (chevron trail, gold
-- outline, tag with a bouncing arrow); the HUD button the step is about breathes gold. SKIP ends it; the profile
-- remembers. Finishing pays the Apprentice achievement.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Cargo = require(Shared.Cargo)
local Items = require(Shared.Items)
local TopBar = require(Shared.Ui.TopBar)
local Hud = require(Shared.Ui.Hud)
local T = require(Shared.Ui.Theme)

local HudController = require(script.Parent.HudController)
local NotifyController = require(script.Parent.NotifyController)
local SoundController = require(script.Parent.SoundController)

local TutorialController = {}

local player = Players.LocalPlayer
local remotes
local card
local step = 0
local finished = false
local busy = false -- showing the tick between two steps
local base = {} -- what was true when the step started
local guide = {} -- world guide: tag, glow, beam, a0, a1, target
local pulsing = nil

local function touch()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function k(s)
	return '<font color="' .. TopBar.GOLD .. '">' .. s .. "</font>"
end

local function bag()
	return Cargo.decode(player:GetAttribute("Bag"))
end

local function carry()
	return Cargo.decode(player:GetAttribute("Carry"))
end

local function riding()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	return seat ~= nil and seat.Name == "Saddle"
end

local function slotOf(id)
	return table.find(bag(), id) or 1
end

-- title: what to do; how: the key or button; target: an item id or "camel" (trail + tag); ui: the HUD button
TutorialController.STEPS = {
	{
		title = "Pick up the Waterskin",
		how = function()
			return if touch() then "Walk up to it and tap its button" else "Walk up to it and press " .. k("E")
		end,
		target = "Waterskin",
		done = function()
			return table.find(bag(), "Waterskin") ~= nil
		end,
	},
	{
		title = "Drink some water",
		how = function()
			if (player:GetAttribute("Held") or 0) == 0 then
				return if touch() then "Tap the Waterskin in your " .. k("hotbar") else "Press " .. k(tostring(slotOf("Waterskin"))) .. " to hold it"
			end
			return if touch() then "Hold the " .. k("DRINK") .. " button" else "Hold " .. k("F")
		end,
		ui = function()
			return if (player:GetAttribute("Held") or 0) == 0 then "slot" .. slotOf("Waterskin") else "use"
		end,
		done = function()
			return (player:GetAttribute("Thirst") or 0) > (base.thirst or 100)
		end,
	},
	{
		title = "Ride your camel",
		how = function()
			return if touch() then "Walk up and tap " .. k("RIDE") else "Walk up and press " .. k("E")
		end,
		target = "camel",
		done = function()
			return riding()
		end,
	},
	{
		title = "Gallop down the Sand Road",
		how = function()
			return if touch() then "Hold " .. k("RUN") .. " to gallop" else "Hold " .. k("SHIFT") .. " to gallop"
		end,
		ui = function()
			return if touch() then "run" else nil
		end,
		done = function()
			return (Workspace:GetAttribute("JourneyKm") or 0) >= 1
		end,
	},
}

-- one-time tips on a first journey, the first time each thing matters
TutorialController.TIPS = {
	{
		id = "carry",
		when = function()
			return #carry() > 0
		end,
		text = function()
			return "Heavy things ride on your camel: walk into its gold ring to load them"
		end,
	},
	{
		id = "bags",
		when = function(st)
			return st.hadCarry and #carry() == 0
		end,
		text = function()
			return if touch() then "Loaded! Tap CAMEL in your hotbar to see its bags" else "Loaded! Press B to see your camel's bags"
		end,
	},
	{
		id = "thirst",
		when = function()
			return (player:GetAttribute("Thirst") or 100) < 30
		end,
		text = function()
			return if touch() then "Thirsty: hold your Waterskin and DRINK, refill at wells" else "Thirsty: hold your Waterskin and press F, refill at wells"
		end,
	},
}
local tipState = { shown = {}, hadCarry = false }

local function tips()
	if #carry() > 0 then
		tipState.hadCarry = true
	end
	for _, t in TutorialController.TIPS do
		if not tipState.shown[t.id] and t.when(tipState) then
			tipState.shown[t.id] = true
			HudController.showHint(t.text(), 6)
			return
		end
	end
end

-- world guide ----------------------------------------------------------------------------------------------

local function clearGuide()
	if guide.tag then
		guide.tag:Destroy()
	end
	if guide.glow then
		guide.glow:Destroy()
	end
	if guide.beam then
		guide.beam.Enabled = false
	end
	guide.tag, guide.glow, guide.target = nil, nil, nil
end

local function nearestItem(id)
	local folder = Workspace:FindFirstChild("Loose")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not folder or not root then
		return nil
	end
	local best, bd = nil, math.huge
	for _, m in folder:GetChildren() do
		if m:GetAttribute("Item") == id and m.PrimaryPart then
			local d = (m.PrimaryPart.Position - root.Position).Magnitude
			if d < bd then
				best, bd = m, d
			end
		end
	end
	return best
end

local function ownCamel()
	local folder = Workspace:FindFirstChild("Camels")
	if not folder then
		return nil
	end
	for _, m in folder:GetChildren() do
		if m:GetAttribute("OwnerId") == player.UserId and m:FindFirstChild("Root") then
			return m
		end
	end
	return nil
end

local function tag(adornee, text)
	local b = Instance.new("BillboardGui")
	b.Name = "TutorialTag"
	b.Size = UDim2.fromOffset(160, 70)
	b.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	b.AlwaysOnTop = true
	b.LightInfluence = 0
	b.MaxDistance = 400
	b.Adornee = adornee
	local name = Instance.new("TextLabel")
	name.Name = "Name"
	name.BackgroundColor3 = T.glass
	name.BackgroundTransparency = 0.3
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.Position = UDim2.new(0.5, 0, 0, 0)
	name.Size = UDim2.fromOffset(150, 26)
	name.FontFace = T.title
	name.Text = text
	name.TextSize = 16
	name.TextColor3 = T.cream
	name.RichText = true
	name.Parent = b
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 13)
	c.Parent = name
	local arrow = Instance.new("ImageLabel")
	arrow.Name = "Arrow"
	arrow.BackgroundTransparency = 1
	arrow.AnchorPoint = Vector2.new(0.5, 0)
	arrow.Position = UDim2.new(0.5, 0, 0, 30)
	arrow.Size = UDim2.fromOffset(36, 36)
	arrow.Image = T.IMG.arrow
	arrow.Parent = b
	b.Parent = player:WaitForChild("PlayerGui")
	return b
end

local function beamParts()
	if guide.beam and guide.beam.Parent then
		return
	end
	local a1 = Instance.new("Attachment")
	a1.Name = "TutorialTrailEnd"
	a1.Parent = Workspace.Terrain
	local beam = Instance.new("Beam")
	beam.Name = "TutorialTrail"
	beam.Texture = T.IMG.chev
	beam.TextureMode = Enum.TextureMode.Static
	beam.TextureLength = 3
	beam.TextureSpeed = 1.2
	beam.Color = ColorSequence.new(T.gold)
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.15, 0.05), NumberSequenceKeypoint.new(1, 0.05) })
	beam.Width0, beam.Width1 = 1.6, 1.6
	beam.FaceCamera = true
	beam.LightEmission = 0.5
	beam.LightInfluence = 0
	beam.Segments = 1
	beam.Attachment1 = a1
	beam.Enabled = false
	beam.Parent = Workspace.Terrain
	guide.beam, guide.a1 = beam, a1
end

local function aim(model, part, label)
	if guide.target ~= model then
		clearGuide()
		guide.target = model
		guide.tag = if label then tag(part, label) else nil
		local h = Instance.new("Highlight")
		h.Name = "TutorialGlow"
		h.FillColor = T.gold
		h.FillTransparency = 0.8
		h.OutlineColor = T.gold
		h.OutlineTransparency = 0
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.Adornee = model
		h.Parent = player:WaitForChild("PlayerGui")
		guide.glow = h
	end
	beamParts()
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		guide.beam.Enabled = false
		return
	end
	if not guide.a0 or guide.a0.Parent ~= hrp then
		guide.a0 = Instance.new("Attachment")
		guide.a0.Name = "TutorialTrailStart"
		guide.a0.Position = Vector3.new(0, -2.6, 0)
		guide.a0.Parent = hrp
		guide.beam.Attachment0 = guide.a0
	end
	local p = part.Position
	local feet = hrp.Position.Y - 2.6
	guide.a1.WorldPosition = Vector3.new(p.X, math.min(p.Y, feet + 1), p.Z)
	local flat = Vector3.new(p.X - hrp.Position.X, 0, p.Z - hrp.Position.Z).Magnitude
	guide.beam.Enabled = flat > 7
	guide.beam.TextureLength = 3
	local name = guide.tag and guide.tag:FindFirstChild("Name")
	if name and guide.labelBase then
		name.Text = if flat > 14 then string.format('%s  <font color="%s">%d m</font>', guide.labelBase, TopBar.DIM, math.floor(flat * 0.28 + 0.5)) else guide.labelBase
	end
end

local function follow(st)
	if not st.target then
		clearGuide()
		return
	end
	if st.target == "camel" then
		local m = ownCamel()
		if m and not riding() then
			guide.labelBase = nil
			aim(m, m.Root, nil)
		else
			clearGuide()
		end
		return
	end
	local m = nearestItem(st.target)
	if m then
		local it = Items.BY_ID[st.target]
		guide.labelBase = it and it.name or st.target
		aim(m, m.PrimaryPart, guide.labelBase)
	else
		clearGuide()
	end
end

-- tracker and HUD glow ---------------------------------------------------------------------------------------

local function setPulse(name)
	if pulsing == name then
		return
	end
	if pulsing then
		HudController.pulse(pulsing, false)
	end
	pulsing = name
	if name then
		HudController.pulse(name, true)
	end
end

local function show()
	if not card or finished or step == 0 then
		return
	end
	local st = TutorialController.STEPS[step]
	TopBar.setTracker(card, step, #TutorialController.STEPS, st.title, st.how())
end

local function buildCard(root)
	if finished or step == 0 or not root then
		return
	end
	if card and card.card then
		card.card:Destroy()
	end
	card = TopBar.tracker(root, 16, Hud.TRACKER_Y)
	card.skip.Activated:Connect(function()
		TutorialController.finish(true)
	end)
	show()
	local name = pulsing
	pulsing = nil
	setPulse(name)
end

local function begin(n)
	step = n
	base.thirst = player:GetAttribute("Thirst") or 100
	base.opened = player:GetAttribute("BagOpened") or 0
	clearGuide()
	HudController.setTutorial(true)
	if card and card.card.Parent then
		show()
		local sc = card.card:FindFirstChild("Pop") or Instance.new("UIScale")
		sc.Name = "Pop"
		sc.Scale = 1.05
		sc.Parent = card.card
		TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	elseif HudController.root then
		buildCard(HudController.root)
	end
	local st = TutorialController.STEPS[step]
	setPulse(st.ui and st.ui() or nil)
end

function TutorialController.finish(skipped)
	if finished then
		return
	end
	finished = true
	clearGuide()
	setPulse(nil)
	if card and card.card then
		card.card:Destroy()
	end
	card = nil
	HudController.setTutorial(false)
	remotes.Tutorial:FireServer(if skipped then "skip" else "done")
	if not skipped then
		SoundController.play("sparkle", 0.6, 1)
		NotifyController.announce("THE ROAD IS YOURS", "Next: Well Oasis at 12 km  ·  sell goods for silver  ·  reach the city at 60 km")
	end
end

function TutorialController.start()
	if not Config.isJourney() then
		return
	end
	remotes = require(Shared.Net).client()
	task.spawn(function()
		local t0 = os.clock()
		while player:GetAttribute("TutorialDone") == nil and os.clock() - t0 < 15 do
			task.wait(0.25)
		end
		if player:GetAttribute("TutorialDone") ~= false then
			return
		end
		table.insert(HudController.hudListeners, buildCard)
		task.delay(2.5, function()
			begin(1)
		end)
		local acc, clock = 0, 0
		RunService.Heartbeat:Connect(function(dt)
			clock += dt
			if guide.tag then
				guide.tag.StudsOffsetWorldSpace = Vector3.new(0, 4 + math.abs(math.sin(clock * 3.5)) * 0.7, 0)
			end
			acc += dt
			if acc < 0.1 then
				return
			end
			acc = 0
			if step > 0 then
				tips()
			end
			if finished or step == 0 or busy then
				return
			end
			local st = TutorialController.STEPS[step]
			follow(st)
			if st.ui then
				setPulse(st.ui())
			end
			if st.done() then
				SoundController.play("sparkle", 0.4, 1.3)
				clearGuide()
				setPulse(nil)
				if step >= #TutorialController.STEPS then
					TutorialController.finish(false)
				else
					busy = true
					if card and card.card.Parent then
						TopBar.trackerDone(card)
					end
					task.delay(0.9, function()
						busy = false
						if not finished then
							begin(step + 1)
						end
					end)
				end
			end
		end)
	end)
end

return TutorialController
