-- notifications (v25): one-line pills at the top middle under the Roblox row, newest on top, at most 2, about three
-- seconds each; a repeat counts up instead of stacking. announce() is the big place banner ("WELL OASIS").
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

local function fade(card: Instance, to: number, t: number)
	local info = TweenInfo.new(t)
	for _, d in card:GetDescendants() do
		if d:IsA("TextLabel") then
			TweenService:Create(d, info, { TextTransparency = to }):Play()
		elseif d:IsA("UIStroke") then
			TweenService:Create(d, info, { Transparency = math.max(to, 0.88) }):Play()
		elseif d:IsA("Frame") and d.Name == "Dot" then
			TweenService:Create(d, info, { BackgroundTransparency = to }):Play()
		end
	end
	if card:IsA("GuiObject") then
		TweenService:Create(card, info, { BackgroundTransparency = math.max(to, 0.25) }):Play()
	end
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
	if entry.card and entry.card.Parent then
		fade(entry.card, 1, 0.2)
	end
	task.delay(0.22, function()
		if entry.holder then
			entry.holder:Destroy()
		end
	end)
end

-- the notices start at this y (under the tutorial card while it is up)
function NotifyController.setTop(y)
	HudController.noticeAt = { y = y }
	if box and box.Parent then
		box.Position = UDim2.new(0.5, 0, 0, y)
	end
end

-- push a notice. kind: info, good, warn, bad, item, water, silver, place, camel (the colour of the dot).
-- The same title again while it is still up counts up ("x2") instead of stacking a second card.
function NotifyController.push(title, text, kind, _icon, seconds)
	if not box or not box.Parent then
		local root = HudController.topRoot
		if not root then
			return
		end
		place(root)
	end
	local now = os.clock()
	local hold = seconds or 3.2
	for _, e in live do
		if e.title == title and not e.gone then
			e.count += 1
			e.until_ = now + hold
			e.parts.line.Text = TopBar.noticeText(title, text, e.count)
			return e
		end
	end
	order -= 1
	local holder, card, parts = TopBar.banner(box, { title = title, text = text, kind = kind }, order, touch())
	local entry = { holder = holder, card = card, parts = parts, title = title, count = 1, until_ = now + hold }
	table.insert(live, 1, entry)
	local pop = Instance.new("UIScale")
	pop.Scale = 0.85
	pop.Parent = card
	fade(card, 1, 0)
	fade(card, 0, 0.18)
	TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	while #live > (if touch() then TopBar.MAX_NOTICES.touch else TopBar.MAX_NOTICES.pc) do
		remove(live[#live])
	end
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
	task.delay(hold, check)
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
					SoundController.cue("dawn")
				else
					NotifyController.announce(title, text)
					SoundController.cue("oasis")
				end
			else
				NotifyController.push(title, text, kind, icon)
			end
		end)
	end
	Players.LocalPlayer:SetAttribute("NotifyReady", true)
end

return NotifyController
