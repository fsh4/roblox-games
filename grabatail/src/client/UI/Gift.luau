--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Shine = require(script.Parent.Shine)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Gift = {}
local panel = Modal.new("Gift", "DAILY GIFT", "Gift", "Purple", 1200, 580)
local days = Kit.new("Frame", { Name = "Days", Size = UDim2.new(1, 0, 0, 280), ZIndex = 4, Parent = panel.Body })
Kit.row(days, 14, true, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
local claim: Kit.Button
claim = Kit.button(panel.Body, { W = 460, H = 108, Paint = "Lime", Text = "OPEN", TextSize = 54, At = UDim2.new(0.5, 0, 1, -2), Anchor = Vector2.new(0.5, 1), Name = "Claim", Shine = 3 }, function()
	local profile = Store.Profile
	if profile and profile.Gift.Open then
		Net.send("Gift")
		Audio.play("New")
	else
		panel.Close()
	end
end)
panel.First = claim.Root

local function fill(profile: any)
	Kit.clear(days)
	local info = profile.Gift
	for index, amount in info.Days do
		local past = index < info.Streak or (index == info.Streak and not info.Open)
		local today = index == info.Streak and info.Open
		local look = Theme.Paint[if today then "Lime" elseif past then "Dark" elseif index == 7 then "Yellow" else "Purple"]
		local card = Kit.card(days, Theme.White, 28, if today then 8 else 6, { Size = UDim2.fromOffset(148, if today then 268 else 244), LayoutOrder = index })
		Kit.fade(card, look.Top, look.Face, 0.5)
		Kit.round(Kit.studs(card, 46, 0.88, 1), 28)
		if today then
			Shine.stars(card, 3, 44, 7)
		end
		Kit.text(card, { Text = "DAY " .. index, Size = 34, At = UDim2.fromOffset(0, 10), Box = UDim2.new(1, 0, 0, 36) })
		Kit.icon(card, if past then "Check" elseif index == 7 then "Gift" else "Coin", 116, UDim2.fromScale(0.5, 0.5))
		Kit.text(card, { Text = Util.short(amount * info.Scale), Size = 38, Color = Theme.Gold, At = UDim2.new(0, 0, 1, -58), Box = UDim2.new(1, 0, 0, 44) })
	end
	claim.Say(if info.Open then "OPEN" else "BACK TOMORROW")
	claim.Paint(if info.Open then "Lime" else "Grey")
	if claim.Label then
		claim.Label.TextSize = if info.Open then 56 else 42
	end
end

function Gift.open()
	fill(Store.Profile)
	panel.Open()
	Kit.cascade(days)
end

function Gift.start()
	Store.watch(function(profile, keys)
		if keys.Gift and panel.Shown then
			fill(profile)
			if keys.Won then
				Toast.say("+" .. Util.short(profile.Won) .. " coins")
				task.delay(0.9, function()
					panel.Close()
				end)
			end
		end
	end)
end

return Gift
