-- tutorial for a first journey (v10): a pill at the top says what to do next, a bouncing arrow and a gold
-- outline mark the thing to take, each step ticks off by itself (green tick, then the next one). The order follows the camp: take the waterskin, hold it, drink,
-- carry the carpet to your camel, open its bags, ride off to the first oasis. SKIP ends it; the profile remembers.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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
local marker -- BillboardGui over the thing to take
local glow -- its Highlight
local busy = false -- showing the tick between two steps
local base = {} -- what was true when the step started

local function touch()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function key(pc, phone)
	return '<font color="#F6D27A">' .. (if touch() then phone else pc) .. "</font>"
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

-- the steps: text, the item to point at (or nil), done()
TutorialController.STEPS = {
	{
		text = function()
			return "Take the " .. key("Waterskin", "Waterskin") .. " by the campfire. Walk up and press " .. key("E", "the button")
		end,
		target = "Waterskin",
		done = function()
			return table.find(bag(), "Waterskin") ~= nil
		end,
	},
	{
		text = function()
			return "It is in your bag. " .. key("Press 1", "Tap it in your bag") .. " to hold it"
		end,
		done = function()
			return (player:GetAttribute("Held") or 0) > 0
		end,
	},
	{
		text = function()
			return "You are thirsty. " .. key("Hold F", "Hold the blue DRINK button") .. " to drink"
		end,
		done = function()
			return (player:GetAttribute("Thirst") or 0) > (base.thirst or 100)
		end,
	},
	{
		text = function()
			return "Pick up the " .. key("Carpet", "Carpet") .. ". Heavy things go in your arms"
		end,
		target = "Carpet",
		done = function()
			return #carry() > 0
		end,
	},
	{
		text = function()
			return "Walk it into the " .. key("gold ring", "gold ring") .. " at YOUR CAMEL. It loads itself"
		end,
		done = function()
			return #carry() == 0
		end,
	},
	{
		text = function()
			return "Open your camel's bags: " .. key("press B", "tap CAMEL") .. ". Move things with a tap"
		end,
		done = function()
			return (player:GetAttribute("BagOpened") or 0) > (base.opened or 0)
		end,
	},
	{
		text = function()
			return "Ride your camel: " .. key("E", "RIDE") .. ", then hold " .. key("SHIFT", "RUN") .. " to gallop"
		end,
		done = function()
			return riding()
		end,
	},
	{
		text = function()
			return "Ride to " .. key("WELL OASIS", "WELL OASIS") .. ". Further on the loot gets better - sell it all at the city!"
		end,
		done = function()
			return (Workspace:GetAttribute("JourneyKm") or 0) >= 1.2
		end,
	},
}

local function clearMarker()
	if marker then
		marker:Destroy()
		marker = nil
	end
	if glow then
		glow:Destroy()
		glow = nil
	end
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

local function pointAt(model)
	if marker and marker.Adornee == model.PrimaryPart then
		return
	end
	clearMarker()
	local b = Instance.new("BillboardGui")
	b.Name = "TutorialArrow"
	b.Size = UDim2.fromOffset(120, 84)
	b.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	b.AlwaysOnTop = true
	b.LightInfluence = 0
	b.MaxDistance = 300
	b.Adornee = model.PrimaryPart
	local name = Instance.new("TextLabel")
	name.BackgroundColor3 = T.woodBottom
	name.BackgroundTransparency = 0.1
	name.AnchorPoint = Vector2.new(0.5, 0)
	name.Position = UDim2.new(0.5, 0, 0, 0)
	name.Size = UDim2.fromOffset(110, 26)
	name.FontFace = T.title
	name.Text = Items.BY_ID[model:GetAttribute("Item")] and Items.BY_ID[model:GetAttribute("Item")].name or "Take this"
	name.TextSize = 17
	name.TextColor3 = T.gold
	name.Parent = b
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 13)
	c.Parent = name
	local st = Instance.new("UIStroke")
	st.Color = T.ink
	st.Thickness = 2
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = name
	local arrow = Instance.new("ImageLabel")
	arrow.Name = "Arrow"
	arrow.BackgroundTransparency = 1
	arrow.AnchorPoint = Vector2.new(0.5, 0)
	arrow.Position = UDim2.new(0.5, 0, 0, 30)
	arrow.Size = UDim2.fromOffset(44, 44)
	arrow.Image = T.IMG.arrow
	arrow.Parent = b
	b.Parent = player:WaitForChild("PlayerGui")
	marker = b
	local h = Instance.new("Highlight")
	h.Name = "TutorialGlow"
	h.FillColor = T.gold
	h.FillTransparency = 0.75
	h.OutlineColor = T.gold
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.Adornee = model
	h.Parent = player:WaitForChild("PlayerGui")
	glow = h
end

local function buildCard(root)
	if finished or step == 0 then
		return
	end
	if card and card.card then
		card.card:Destroy()
	end
	local screenW = math.max(root.AbsoluteSize.X, if HudController.notice then HudController.notice.AbsoluteSize.X else 0)
	local f = TopBar.objectiveFrame(screenW, HudController.leftW or 134, TopBar.noticeWidth(touch()), touch())
	card = TopBar.objective(root, f, 8, touch())
	card.skip.Activated:Connect(function()
		TutorialController.finish(true)
	end)
	TopBar.setObjective(card, step, #TutorialController.STEPS, TutorialController.STEPS[step].text())
end

local function begin(n)
	step = n
	base.thirst = player:GetAttribute("Thirst") or 100
	base.opened = player:GetAttribute("BagOpened") or 0
	clearMarker()
	HudController.setTutorial(true)
	if card and card.card.Parent then
		TopBar.setObjective(card, step, #TutorialController.STEPS, TutorialController.STEPS[step].text())
		local sc = card.card:FindFirstChild("Pop") or Instance.new("UIScale")
		sc.Name = "Pop"
		sc.Scale = 1.06
		sc.Parent = card.card
		game:GetService("TweenService"):Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	elseif HudController.topRoot then
		buildCard(HudController.topRoot)
	end
end

function TutorialController.finish(skipped)
	if finished then
		return
	end
	finished = true
	clearMarker()
	if card and card.card then
		card.card:Destroy()
	end
	card = nil
	HudController.setTutorial(false)
	remotes.Tutorial:FireServer(if skipped then "skip" else "done")
	if not skipped then
		NotifyController.announce("READY TO TRAVEL", "Fill your camel on the way - the city pays for everything")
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
			if marker then
				marker.StudsOffsetWorldSpace = Vector3.new(0, 4 + math.abs(math.sin(clock * 3.5)) * 0.8, 0)
			end
			if finished or step == 0 or busy then
				return
			end
			acc += dt
			if acc < 0.2 then
				return
			end
			acc = 0
			local st = TutorialController.STEPS[step]
			if st.target then
				local m = nearestItem(st.target)
				if m then
					pointAt(m)
				else
					clearMarker()
				end
			end
			if st.done() then
				SoundController.play("sparkle", 0.4, 1.3)
				clearMarker()
				if step >= #TutorialController.STEPS then
					TutorialController.finish(false)
				else
					busy = true
					if card and card.card.Parent then
						TopBar.objectiveDone(card)
					end
					task.delay(0.8, function()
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
