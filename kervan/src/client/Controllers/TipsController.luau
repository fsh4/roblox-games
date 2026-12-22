-- One-line tips on a player's first journey: each says what a button does the first time that button matters, one at
-- a time with a pause between, never over the tutorial card. Nothing repeats and nothing is locked.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Cargo = require(Shared.Cargo)
local Enemies = require(Shared.Enemies)

local EnemyController = require(script.Parent.EnemyController)
local HudController = require(script.Parent.HudController)
local TutorialController = require(script.Parent.TutorialController)

local TipsController = {}

TipsController.SHOW = 6
TipsController.PAUSE = 14 -- from one tip's start to the next
TipsController.CALL_AT = 45 -- studs from your camel

local player = Players.LocalPlayer
local shown = {}
local hadCarry = false

local function touch()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function list(attr)
	return Cargo.decode(player:GetAttribute(attr))
end

local function weaponSlot()
	for i, id in list("Bag") do
		if Enemies.WEAPONS[id] then
			return i, Enemies.WEAPONS[id].word
		end
	end
	return nil
end

local function camelGap()
	local m = TutorialController.ownCamel()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not m or not root or m:GetAttribute("RiderId") == player.UserId then
		return 0
	end
	return (m.Root.Position - root.Position).Magnitude
end

-- in order of urgency; taught: only for a player who closed the tutorial, which shows the same thing
TipsController.TIPS = {
	{
		id = "fists",
		when = function()
			return weaponSlot() == nil and EnemyController.canPunch(nil)
		end,
		text = function()
			return if touch() then "Enemy close: tap PUNCH, or get into firelight" else "Enemy close: press V to punch, or get into firelight"
		end,
	},
	{
		id = "weapon",
		when = function()
			return weaponSlot() ~= nil
		end,
		text = function()
			local i, word = weaponSlot()
			return if touch() then "A weapon! Tap it in your hotbar, then " .. word else "A weapon! Press " .. tostring(i) .. " to hold it, then click to use it"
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
	{
		id = "feed",
		when = function()
			local m = TutorialController.ownCamel()
			return m ~= nil and ((m:GetAttribute("Feed") or 100) < 45 or (m:GetAttribute("Water") or 100) < 45)
		end,
		text = function()
			return if touch() then "Your camel needs feed or water: hold it next to your camel and tap GIVE" else "Your camel needs feed or water: hold it next to your camel and press R"
		end,
	},
	{
		id = "call",
		when = function()
			return camelGap() > TipsController.CALL_AT
		end,
		text = function()
			return if touch() then "Camel far away? Tap CALL and it walks to you" else "Camel far away? Press Q and it walks to you"
		end,
	},
	{
		id = "carry",
		taught = true,
		when = function()
			return #list("Carry") > 0
		end,
		text = function()
			return "Heavy things ride on your camel: walk into its gold ring to load them"
		end,
	},
	{
		id = "bags",
		taught = true,
		when = function()
			return hadCarry and #list("Carry") == 0
		end,
		text = function()
			return if touch() then "Loaded! Tap CAMEL in your hotbar to see its bags" else "Loaded! Press B to see your camel's bags"
		end,
	},
	{
		id = "full",
		when = function()
			return #list("Bag") >= Cargo.HOLDERS.Bag.slots
		end,
		text = function()
			return if touch() then "Bag full: hold a thing and tap LOAD (camel) or DROP" else "Bag full: hold a thing, then R loads your camel and G drops it"
		end,
	},
}

-- the next tip to show, or nil
function TipsController.next()
	hadCarry = hadCarry or #list("Carry") > 0
	local skipped = player:GetAttribute("TutorialSkipped") == true
	for _, t in TipsController.TIPS do
		if not shown[t.id] and (not t.taught or skipped) and t.when() then
			return t
		end
	end
	return nil
end

function TipsController.start()
	if not Config.isJourney() then
		return
	end
	task.spawn(function()
		local t0 = os.clock()
		while player:GetAttribute("TutorialDone") == nil and os.clock() - t0 < 15 do
			task.wait(0.25)
		end
		if player:GetAttribute("TutorialDone") ~= false then
			return
		end
		task.wait(5)
		while #TipsController.TIPS > 0 do
			local t = if HudController.tutorialActive or player:GetAttribute("Dead") then nil else TipsController.next()
			if t then
				shown[t.id] = true
				HudController.showHint(t.text(), TipsController.SHOW)
				task.wait(TipsController.PAUSE)
			else
				task.wait(0.5)
			end
		end
	end)
end

return TipsController
