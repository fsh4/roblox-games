-- the first night (v49): a short guide in the same top card as the tutorial, once per profile. Four steps: get
-- Firewood (the server gives a bundle to anyone without one: onto the camel while riding, else into the bag),
-- hold it, light a fire, and what the night brings (jackals keep out of firelight, raiders do not). Nothing is
-- locked; X closes it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Cargo = require(Shared.Cargo)
local TopBar = require(Shared.Ui.TopBar)

local HudController = require(script.Parent.HudController)
local NotifyController = require(script.Parent.NotifyController)
local SoundController = require(script.Parent.SoundController)
local TutorialController = require(script.Parent.TutorialController)

local NightGuideController = {}

local player = Players.LocalPlayer
local remotes
local card
local step = 0
local finished = false
local busy = false
local startedAt = 0
local pulsing = nil

NightGuideController.WOOD = "Firewood"
NightGuideController.FIRE_NEAR = 18

local function touch()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function k(s)
	return '<font color="' .. TopBar.GOLD .. '">' .. s .. "</font>"
end

local function list(attr)
	return Cargo.decode(player:GetAttribute(attr))
end

local function riding()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	return seat ~= nil and seat:GetAttribute("CamelSeat") == true
end

local function onCamel()
	local m = TutorialController.ownCamel()
	return m ~= nil and table.find(Cargo.decode(m:GetAttribute("Cargo")), NightGuideController.WOOD) ~= nil
end

local function inBag()
	return table.find(list("Bag"), NightGuideController.WOOD)
end

local function held()
	local h = player:GetAttribute("Held") or 0
	return h > 0 and list("Bag")[h] == NightGuideController.WOOD
end

-- a burning fire close to you
function NightGuideController.fireNear(pos: Vector3?): boolean
	local camp = Workspace:FindFirstChild("Camp")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local at = pos or (root and root.Position)
	if not camp or not at then
		return false
	end
	for _, m in camp:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("FuelMax") ~= nil and (m:GetAttribute("Fuel") or 0) > 0 then
			if (m:GetPivot().Position - at).Magnitude <= NightGuideController.FIRE_NEAR then
				return true
			end
		end
	end
	return false
end

NightGuideController.STEPS = {
	{
		title = "Night falls: get your Firewood",
		how = function()
			if onCamel() then
				if riding() then
					return if touch() then "Get off with " .. k("JUMP") .. ", then tap " .. k("CAMEL") else "Get off with " .. k("SPACE") .. ", then press " .. k("B") .. " and take it"
				end
				return if touch() then "Tap " .. k("CAMEL") .. " and take the Firewood" else "Press " .. k("B") .. " and take the Firewood"
			end
			return if touch() then "Tap the Firewood at your feet" else "Pick up the Firewood with " .. k("E")
		end,
		target = function()
			if onCamel() then
				return if riding() then nil else "camel"
			end
			return if inBag() or #list("Carry") > 0 then nil else NightGuideController.WOOD
		end,
		ui = function()
			return if onCamel() and not riding() then "camel" else nil
		end,
		done = function()
			return inBag() ~= nil or held() or NightGuideController.fireNear()
		end,
	},
	{
		title = "Light a fire",
		how = function()
			if not held() then
				return if touch() then "Tap the Firewood in your " .. k("hotbar") else "Press " .. k(tostring(inBag() or 1)) .. " to hold the Firewood"
			end
			return if touch() then "Hold " .. k("FIRE") .. " where you stand" else "Hold " .. k("F") .. " where you stand"
		end,
		ui = function()
			if held() then
				return "use"
			end
			local i = inBag()
			return if i then "slot" .. i else nil
		end,
		done = function()
			return NightGuideController.fireNear()
		end,
	},
	{
		title = "Stay in the firelight",
		how = function()
			return "Jackals will not step into it. " .. k("Raiders will") .. ": fight them"
		end,
		read = 8,
	},
	{
		title = "Get through the night",
		how = function()
			return if touch() then "Feed the fire more wood, or sleep in a " .. k("Tent") else "Feed the fire more wood, or sleep in a " .. k("Tent") .. " to pass the night faster"
		end,
		read = 8,
	},
}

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
	if card and step > 0 and not finished then
		local st = NightGuideController.STEPS[step]
		TopBar.setTracker(card, step, #NightGuideController.STEPS, st.title, st.how())
	end
end

local function buildCard(root)
	if finished or step == 0 or not root then
		return
	end
	if card and card.card then
		card.card:Destroy()
	end
	card = TopBar.tracker(root, touch())
	card.card.Name = "NightGuide"
	NotifyController.setTop(TopBar.TRACKER_Y + card.height + 6)
	card.skip.Activated:Connect(function()
		NightGuideController.finish()
	end)
	show()
end

function NightGuideController.finish()
	if finished then
		return
	end
	finished = true
	TutorialController.guide(nil)
	setPulse(nil)
	if card and card.card then
		card.card:Destroy()
	end
	card = nil
	NotifyController.setTop(6)
	HudController.setTutorial(false)
	remotes.Tutorial:FireServer("nightdone")
end

local function begin(n)
	step = n
	startedAt = os.clock()
	if card and card.card.Parent then
		show()
	else
		buildCard(HudController.topRoot)
	end
end

-- it is night (RoadService.isNight: from 19:00 to 05:30)
function NightGuideController.isNight(h: number?): boolean
	local hour = h or Workspace:GetAttribute("Hour") or 12
	return hour >= 19 or hour < 5.5
end

-- the guide wants a night, a living player, and the tutorial card out of the way
function NightGuideController.wanted(): boolean
	return Config.isJourney()
		and NightGuideController.isNight()
		and player:GetAttribute("NightGuideDone") == false
		and (Workspace:GetAttribute("Night") or 0) >= 1
		and player:GetAttribute("Dead") ~= true
		and not HudController.tutorialActive
end

local function open()
	HudController.setTutorial(true)
	table.insert(HudController.topListeners, buildCard)
	if not inBag() and #list("Carry") == 0 and not onCamel() then
		remotes.Tutorial:FireServer("nightwood")
	end
	begin(1)
	local acc = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.15 then
			return
		end
		acc = 0
		if finished then
			conn:Disconnect()
			return
		end
		if busy then
			return
		end
		local st = NightGuideController.STEPS[step]
		TutorialController.guide(if st.target then st.target() else nil)
		setPulse(if st.ui then st.ui() else nil)
		show()
		local done = (st.done and st.done()) or (st.read ~= nil and os.clock() - startedAt >= st.read)
		if done then
			SoundController.play("sparkle", 0.4, 1.3)
			TutorialController.guide(nil)
			setPulse(nil)
			if step >= #NightGuideController.STEPS then
				NightGuideController.finish()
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
end

function NightGuideController.start()
	if not Config.isJourney() then
		return
	end
	remotes = require(Shared.Net).client()
	task.spawn(function()
		while not NightGuideController.wanted() do
			if player:GetAttribute("NightGuideDone") == true then
				return
			end
			task.wait(1)
		end
		open()
	end)
end

return NightGuideController
