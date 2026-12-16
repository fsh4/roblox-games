-- notifications (v22): cards drop in at the top middle under the Roblox row, newest on top, at most 3 (2 on phones),
-- a few seconds each; title and detail wrap instead of being cut. announce() is the big place banner ("WELL OASIS").
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Ui = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ui")
local TopBar = require(Ui.TopBar)
local T = require(Ui.Theme)

local HudController = require(script.Parent.HudController)
local SoundController = require(script.Parent.SoundController)

local NotifyController = {}

local box
local order = 0
local live: { any } = {}
local lastKey, lastAt = nil, 0
local announceBox

local function touch()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function place(root)
	if box then
		box:Destroy()
	end
	local at = HudController.noticeAt or { y = 6 }
	box = TopBar.stack(root, at.y, TopBar.noticeWidth(touch()))
	live = {}
end

local function remove(entry)
	if entry.gone then
		return
	end
	entry.gone = true
	local i = table.find(live, entry)
	if i then
		table.remove(live, i)
	end
	local card = entry.card
	if card and card.Parent then
		TweenService:Create(card, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0, 0, 0, -16) }):Play()
		for _, d in card:GetDescendants() do
			if d:IsA("TextLabel") then
				TweenService:Create(d, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
			elseif d:IsA("UIStroke") then
				TweenService:Create(d, TweenInfo.new(0.2), { Transparency = 1 }):Play()
			elseif d:IsA("ImageLabel") then
				TweenService:Create(d, TweenInfo.new(0.2), { ImageTransparency = 1 }):Play()
			elseif d:IsA("Frame") then
				TweenService:Create(d, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
			end
		end
		TweenService:Create(card, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
	end
	task.delay(0.25, function()
		if entry.holder then
			entry.holder:Destroy()
		end
	end)
end

-- push a notice. kind: info, good, warn, item, water, silver, place, camel (picks the icon and the colour edge);
-- icon: a Theme.IMG key to use instead. The same title twice within a second only refreshes the first one.
function NotifyController.push(title, text, kind, icon, seconds)
	if not box or not box.Parent then
		local root = HudController.topRoot
		if not root then
			return
		end
		place(root)
	end
	local now = os.clock()
	if lastKey == title and now - lastAt < 1 and live[1] then
		lastAt = now
		live[1].until_ = now + (seconds or 3.8)
		return
	end
	lastKey, lastAt = title, now
	order -= 1
	local holder, card = TopBar.banner(box, { title = title, text = text, kind = kind, icon = icon }, order, touch())
	local entry = { holder = holder, card = card, until_ = now + (seconds or 3.8) }
	table.insert(live, 1, entry)
	card.Position = UDim2.new(0, 0, 0, -18)
	card.BackgroundTransparency = 1
	TweenService:Create(card, TweenInfo.new(0.32, Enum.EasingStyle.Back), { Position = UDim2.new(0, 0, 0, 0) }):Play()
	TweenService:Create(card, TweenInfo.new(0.2), { BackgroundTransparency = 0.22 }):Play()
	local ring = card:FindFirstChild("Ring")
	if ring then
		local sc = Instance.new("UIScale")
		sc.Scale = 0.4
		sc.Parent = ring
		TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	while #live > (if touch() then TopBar.MAX_NOTICES.touch else TopBar.MAX_NOTICES.pc) do
		remove(live[#live])
	end
	task.delay(seconds or 3.8, function()
		local function check()
			if entry.gone then
				return
			end
			if os.clock() < entry.until_ then
				task.delay(entry.until_ - os.clock(), check)
			else
				remove(entry)
			end
		end
		check()
	end)
	return entry
end

-- the big place banner in the middle of the top third
function NotifyController.announce(title, sub, color, sound)
	local root = HudController.topRoot
	if not root then
		return
	end
	if announceBox then
		announceBox:Destroy()
	end
	local y = math.floor(root.AbsoluteSize.Y * 0.18)
	local b, t = TopBar.announce(root, y, title, sub, color)
	announceBox = b
	local sc = Instance.new("UIScale")
	sc.Scale = if touch() then 0.6 else 1
	sc.Parent = b
	local labels = {}
	for _, d in b:GetDescendants() do
		if d:IsA("TextLabel") then
			table.insert(labels, d)
			d.TextTransparency = 1
		elseif d:IsA("Frame") then
			d.BackgroundTransparency = 1
		end
	end
	t.Position = UDim2.new(0, 0, 0, 14)
	TweenService:Create(t, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Position = UDim2.new(0, 0, 0, 0) }):Play()
	for _, l in labels do
		TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
	end
	for _, d in b:GetDescendants() do
		if d:IsA("Frame") then
			TweenService:Create(d, TweenInfo.new(0.4), { BackgroundTransparency = 0 }):Play()
		end
	end
	SoundController.play(sound or "sparkle", 0.5, 0.9)
	task.delay(3.6, function()
		if announceBox ~= b then
			return
		end
		for _, l in labels do
			TweenService:Create(l, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
		end
		for _, d in b:GetDescendants() do
			if d:IsA("Frame") then
				TweenService:Create(d, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
			elseif d:IsA("UIStroke") then
				TweenService:Create(d, TweenInfo.new(0.6), { Transparency = 1 }):Play()
			end
		end
		task.delay(0.7, function()
			if announceBox == b then
				b:Destroy()
				announceBox = nil
			end
		end)
	end)
end

NotifyController.Theme = T

function NotifyController.start()
	table.insert(HudController.topListeners, place)
	if HudController.topRoot then
		place(HudController.topRoot)
	end
	local remotes = require(ReplicatedStorage.Shared.Net).client()
	if remotes.Notify then
		remotes.Notify.OnClientEvent:Connect(function(kind, title, text, icon)
			if kind == "announce" then
				if icon == "night" then
					NotifyController.announce(title, text, T.madder, "howl")
				elseif icon == "day" then
					NotifyController.announce(title, text, T.gold, "sparkle")
				else
					NotifyController.announce(title, text)
				end
			else
				NotifyController.push(title, text, kind, icon)
			end
		end)
	end
	Players.LocalPlayer:SetAttribute("NotifyReady", true)
end

return NotifyController
