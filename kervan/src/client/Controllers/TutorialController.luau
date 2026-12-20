-- tutorial for a first journey (v48). Five short steps that teach by doing, nothing is locked: water,
-- loading the camel, the camel's bags, riding, and what the night asks of you. Each step is done the moment
-- the player does the thing (or, for the night, after a few seconds of reading), so a player who already
-- knows just plays on. A slim card at the top middle says what and how; the world shows where (chevron trail,
-- gold outline, tag with a bouncing arrow); the HUD button the step is about breathes gold. X ends it; the
-- profile remembers. Finishing pays the Apprentice achievement.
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

local function camelCargo()
	local m = TutorialController.ownCamel()
	return Cargo.decode(m and m:GetAttribute("Cargo"))
end

local function onCamel(id)
	return table.find(camelCargo(), id) ~= nil
end

-- title: what to do; how: the key or button; target: an item id or "camel" (trail + tag), may change with
-- what the player has; ui: the HUD button to glow; read: seconds of reading before an info step is done;
-- passKm: a player already this far down the road has moved on, the step passes quietly (tips cover it)
TutorialController.STEPS = {
	{
		title = "Drink some water",
		passKm = 0.6,
		how = function()
			if not table.find(bag(), "Waterskin") then
				return if touch() then "Tap the Waterskin to take it" else "Walk to the Waterskin and press " .. k("E")
			end
			if (player:GetAttribute("Held") or 0) == 0 then
				return if touch() then "Tap it in your " .. k("hotbar") else "Press " .. k(tostring(slotOf("Waterskin"))) .. " to hold it"
			end
			return if touch() then "Hold " .. k("DRINK") else "Hold " .. k("F") .. " to drink"
		end,
		target = function()
			return if table.find(bag(), "Waterskin") then nil else "Waterskin"
		end,
		ui = function()
			if not table.find(bag(), "Waterskin") then
				return nil
			end
			return if (player:GetAttribute("Held") or 0) == 0 then "slot" .. slotOf("Waterskin") else "use"
		end,
		done = function()
			return (player:GetAttribute("Thirst") or 0) > (base.thirst or 100)
		end,
	},
	{
		title = "Load the Carpet",
		passKm = 0.6,
		how = function()
			if #carry() == 0 then
				return if touch() then "Too heavy for a bag: tap it" else "Too heavy for a bag: press " .. k("E") .. " to lift it"
			end
			return if touch() then "Walk to your camel, or " .. k("LOAD") else "Walk into your camel's " .. k("gold ring") .. " or press " .. k("R")
		end,
		target = function()
			if #carry() > 0 then
				return "camel"
			end
			return if TutorialController.nearestItem("Carpet") then "Carpet" else nil
		end,
		ui = function()
			return if #carry() > 0 and touch() then "load" else nil
		end,
		done = function()
			if onCamel("Carpet") or #camelCargo() > (base.cargo or 0) then
				return true
			end
			-- someone else took it: nothing to load, move on
			return #carry() == 0 and TutorialController.nearestItem("Carpet") == nil
		end,
	},
	{
		title = "Open your camel's bags",
		passKm = 0.6,
		how = function()
			return if touch() then "Tap " .. k("CAMEL") .. " in your hotbar" else "Press " .. k("B") .. " or click " .. k("CAMEL") .. " in your hotbar"
		end,
		ui = function()
			return "camel"
		end,
		done = function()
			return (player:GetAttribute("BagOpened") or 0) > (base.opened or 0)
		end,
	},
	{
		title = "Ride down the road",
		how = function()
			if not riding() then
				return if touch() then "Tap " .. k("RIDE") .. " by your camel" else "Walk up to it and press " .. k("E")
			end
			return if touch() then "Hold " .. k("RUN") .. " to gallop" else "Hold " .. k("SHIFT") .. " to gallop, " .. k("SPACE") .. " gets off"
		end,
		target = function()
			return if riding() then nil else "camel"
		end,
		ui = function()
			return if riding() and touch() then "run" else nil
		end,
		done = function()
			return (Workspace:GetAttribute("JourneyKm") or 0) >= 1
		end,
	},
	{
		title = "At night, light a fire",
		how = function()
			return if touch() then "Hold " .. k("Firewood") .. ", then " .. k("BURN") else "Hold " .. k("Firewood") .. ", then hold " .. k("F") .. "  ·  jackals fear fire"
		end,
		read = 9,
		done = function()
			return false
		end,
	},
}

-- one-time tips, the first time each thing matters. A player who skipped the tutorial still meets them;
-- a player on the tutorial gets only the ones it does not teach.
TutorialController.TIPS = {
	{
		id = "carry",
		taught = true,
		when = function()
			return #carry() > 0
		end,
		text = function()
			return "Heavy things ride on your camel: walk into its gold ring to load them"
		end,
	},
	{
		id = "bags",
		taught = true,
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
local tipState = { shown = {}, hadCarry = false, skipped = false }

local function tips()
	if #carry() > 0 then
		tipState.hadCarry = true
	end
	for _, t in TutorialController.TIPS do
		if not tipState.shown[t.id] and (not t.taught or tipState.skipped) and t.when(tipState) then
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

function TutorialController.nearestItem(id)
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

function TutorialController.ownCamel()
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
	local target = if type(st.target) == "function" then st.target() else st.target
	if not target then
		clearGuide()
		return
	end
	if target == "camel" then
		local m = TutorialController.ownCamel()
		if m and not riding() then
			guide.labelBase = nil
			aim(m, m.Root, nil)
		else
			clearGuide()
		end
		return
	end
	local m = TutorialController.nearestItem(target)
	if m then
		local it = Items.BY_ID[target]
		guide.labelBase = it and it.name or target
		aim(m, m.PrimaryPart, guide.labelBase)
	else
		clearGuide()
	end
end

-- the night guide shares the world guide: a trail and outline to an item id or "camel", nil clears it
function TutorialController.guide(target)
	follow({ target = target })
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
	card = TopBar.tracker(root, touch())
	NotifyController.setTop(TopBar.TRACKER_Y + card.height + 6)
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
	base.cargo = #camelCargo()
	base.t = os.clock()
	clearGuide()
	HudController.setTutorial(true)
	if card and card.card.Parent then
		show()
		local sc = card.card:FindFirstChild("Pop") or Instance.new("UIScale")
		sc.Name = "Pop"
		sc.Scale = 1.05
		sc.Parent = card.card
		TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	elseif HudController.topRoot then
		buildCard(HudController.topRoot)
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
	NotifyController.setTop(6)
	tipState.skipped = tipState.skipped or skipped == true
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
		table.insert(HudController.topListeners, buildCard)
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
