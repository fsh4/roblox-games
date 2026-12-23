--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Quests)
local Util = require(Shared.Util)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Quests = { Ready = false }
Quests.Changed = nil :: ((boolean) -> ())?
local panel = Modal.new("Quests", "Daily Quests", "Target", 1120, 770)
local list = Kit.new("Frame", { Name = "List", Size = UDim2.new(1, -8, 0, 540), Position = UDim2.fromOffset(4, 6), ZIndex = 4, Parent = panel.Body })
Kit.row(list, 16)
local bonus = Kit.text(panel.Body, { Text = "All " .. Rules.Count .. ": 2x luck for " .. Rules.Luck .. " min", Size = 48, Color = Theme.Clover, X = Enum.TextXAlignment.Left, At = UDim2.new(0, 96, 1, -92), Box = UDim2.fromOffset(620, 70) })
Kit.icon(bonus, "Clover", 104, UDim2.fromOffset(-44, 32), nil, 4)
local clock = Kit.text(panel.Body, { Text = "", Size = 42, X = Enum.TextXAlignment.Right, At = UDim2.new(1, -366, 1, -92), Box = UDim2.fromOffset(350, 70) })
local heard = 0
local whole: { [string]: boolean } = {}

local function left(): number
	local quest = Store.Profile.Quest
	return math.max(0, quest.Left - (os.clock() - heard))
end

local function tell()
	local seconds = left()
	clock.Text = "New in " .. seconds // 3600 .. "h " .. math.floor(seconds % 3600 / 60) .. "m"
end

local function fill()
	local quest = Store.Profile and Store.Profile.Quest
	if not quest then
		return
	end
	Kit.clear(list)
	panel.First = nil
	for index, row in quest.Rows do
		local kind = Rules.ByKey[row.Key]
		local ready = row.Have >= row.Goal and not row.Done
		local look = Theme.Paint[if row.Done then "Grey" elseif ready then "Lime" else "Orange"]
		local card = Kit.card(list, Theme.White, 20, 5, { Name = "Quest" .. index, Size = UDim2.new(1, 0, 0, 164), LayoutOrder = index })
		Kit.fade(card, look.Top, look.Face)
		Kit.round(Kit.studs(card, 40, 0.8, 1), 20)
		Kit.icon(card, if row.Done then "Check" else kind.Icon, 136, UDim2.new(0, 84, 0.5, 0), nil, 4)
		local text = string.format(kind.Text, Util.comma(row.Goal))
		Kit.text(card, { Text = text, Size = math.min(54, 1080 / #text), X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(168, 18), Box = UDim2.fromOffset(600, 60) })
		local bar = Kit.bar(card, 560, 48, UDim2.fromOffset(170, 92), Theme.Cash)
		bar.Set(math.max(row.Have / row.Goal, 0.03))
		Kit.text(bar.Root, { Text = Util.comma(math.min(row.Have, row.Goal)) .. " / " .. Util.comma(row.Goal), Size = 38, Z = 6 })
		if row.Done then
			Kit.text(card, { Text = "Done", Size = 58, At = UDim2.new(1, -270, 0, 0), Box = UDim2.new(0, 250, 1, 0) })
		else
			local claim = Kit.button(card, { W = 250, H = 116, Paint = if ready then "Yellow" else "Dark", Text = Util.short(quest.Coins), TextSize = 52, Icon = "Coin", IconSize = 82, IconAt = UDim2.fromOffset(44, 52), TextAt = UDim2.fromOffset(80, -1), TextBox = UDim2.new(1, -92, 1, 0), At = UDim2.new(1, -20, 0.5, 0), Anchor = Vector2.new(1, 0.5), Name = "Claim", Shine = if ready then 2 else nil }, function()
				if ready then
					Net.send("Quest", index)
					Audio.play("Quest")
				else
					Audio.play("No")
				end
			end)
			if ready and not panel.First then
				panel.First = claim.Root
			end
		end
	end
	tell()
end

local function watch(quest: any)
	local ready = false
	for _, row in quest.Rows do
		if row.Have >= row.Goal and not row.Done then
			ready = true
			local key = row.Key .. row.Goal
			if not whole[key] then
				whole[key] = true
				Toast.say("Quest complete!")
				Audio.play("Quest", 1.06, 0.8)
			end
		end
	end
	Quests.Ready = ready
	local fn = Quests.Changed
	if fn then
		fn(ready)
	end
end

function Quests.open()
	fill()
	panel.Open()
	Kit.cascade(list)
	task.spawn(function()
		while panel.Shown do
			tell()
			task.wait(5)
		end
	end)
end

function Quests.start()
	Store.watch(function(profile, keys)
		if keys.Quest then
			heard = os.clock()
			watch(profile.Quest)
			if panel.Shown then
				fill()
			end
		end
	end)
end

return Quests
