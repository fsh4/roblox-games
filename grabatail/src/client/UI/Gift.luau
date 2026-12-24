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
local Spray = require(script.Parent.Spray)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Gift = {}
local panel = Modal.new("Gift", "Daily Gift", "Gifts", 1070, 500)
local days = Kit.new("Frame", { Name = "Days", Size = UDim2.new(1, 0, 0, 280), ZIndex = 4, Parent = panel.Body })
Kit.row(days, 12, true, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
local claim: Kit.Button
claim = Kit.button(panel.Body, { W = 420, H = 100, Paint = "Lime", Text = "Open!", TextSize = 62, At = UDim2.new(0.5, 0, 1, -2), Anchor = Vector2.new(0.5, 1), Name = "Claim", Shine = 3 }, function()
	local profile = Store.Profile
	if profile and profile.Gift.Open then
		Net.send("Gift")
		Spray.coins(claim.Root)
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
		local look = Theme.Paint[if today then "Lime" elseif past then "Grey" elseif index == 7 then "Yellow" else "Purple"]
		local card = Kit.card(days, Theme.White, 20, 5, { Size = UDim2.fromOffset(132, if today then 274 else 246), LayoutOrder = index })
		Kit.fade(card, look.Top, look.Face)
		if today then
			Kit.round(Kit.studs(card, 40, 0.72, 1), 20)
			Shine.spin(Kit.art(card, "Rays", 194, UDim2.fromScale(0.5, 0.5), Theme.White, 0.45, 2), index)
			Shine.stars(card, 3, 48, 7)
		end
		Kit.text(card, { Text = "Day " .. index, Size = 38, At = UDim2.fromOffset(0, 8), Box = UDim2.new(1, 0, 0, 44) })
		Kit.icon(card, if past then "Check" elseif index == 7 then "Gifts" else "CoinPile", if index == 7 then 126 else 108, UDim2.fromScale(0.5, 0.5))
		Kit.text(card, { Text = Util.short(amount * info.Scale), Size = 43, Color = Theme.Gold, At = UDim2.new(0, 0, 1, -64), Box = UDim2.new(1, 0, 0, 50) })
	end
	claim.Say(if info.Open then "Open!" else "Back tomorrow")
	claim.Paint(if info.Open then "Lime" else "Grey")
	if claim.Label then
		claim.Label.TextSize = if info.Open then 62 else 48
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
