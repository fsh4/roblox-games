--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Gifts)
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
local panel = Modal.new("Gift", "Daily Gift", "Gifts", 1090, 540)
local days = Kit.new("Frame", { Name = "Days", Size = UDim2.new(1, 0, 0, 320), ZIndex = 4, Parent = panel.Body })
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

local BOOST: { [string]: string } = { Luck = "Clover", Coins = "Coins2" }
local WORDS: { [string]: string } = { Luck = "2x luck", Coins = "2x coins" }

local function fill(profile: any)
	Kit.clear(days)
	local info = profile.Gift
	for index, day in Rules.Days do
		local past = index < info.Streak or (index == info.Streak and not info.Open)
		local today = index == info.Streak and info.Open
		local look = Theme.Paint[if today then "Lime" elseif past then "Grey" elseif index == 7 then "Yellow" else "Purple"]
		local card = Kit.card(days, Theme.White, 20, 5, { Size = UDim2.fromOffset(132, if today then 312 else 286), LayoutOrder = index })
		Kit.fade(card, look.Top, look.Face)
		if today then
			Kit.round(Kit.studs(card, 40, 0.72, 1), 20)
			Shine.spin(Kit.art(card, "Rays", 194, UDim2.fromScale(0.5, 0.5), Theme.White, 0.45, 2), index)
			Shine.stars(card, 3, 48, 7)
		end
		Kit.text(card, { Text = "Day " .. index, Size = 38, At = UDim2.fromOffset(0, 8), Box = UDim2.new(1, 0, 0, 44) })
		Kit.icon(card, if past then "Check" elseif index == 7 then "Gifts" else "CoinPile", if index == 7 then 112 else 92, UDim2.new(0.5, 0, 0, if today then 106 else 98))
		Kit.text(card, { Text = Util.short(day.Coins * info.Scale), Size = 40, Color = Theme.Gold, At = UDim2.new(0, 0, 1, -140), Box = UDim2.new(1, 0, 0, 46) })
		local plate = Kit.card(card, Theme.Ink, 14, 0, { Name = "Boost", BackgroundTransparency = 0.55, Size = UDim2.new(1, -16, 0, 80), Position = UDim2.new(0, 8, 1, -90), ZIndex = 4 })
		for spot, kind in day.Boosts do
			Kit.icon(plate, BOOST[kind], 50, UDim2.new(spot / (#day.Boosts + 1), 0, 0, 24), nil, 5)
		end
		Kit.text(plate, { Text = "2x " .. index .. " min", Size = 29, Color = if #day.Boosts > 1 then Theme.White elseif day.Boosts[1] == "Luck" then Theme.Clover else Theme.Gold, At = UDim2.new(0, 0, 1, -36), Box = UDim2.new(1, 0, 0, 34), Z = 6 })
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
				local said = {}
				for _, kind in Rules.Days[profile.Gift.Streak].Boosts do
					table.insert(said, WORDS[kind])
				end
				Toast.say("+" .. Util.short(profile.Won) .. " coins and " .. table.concat(said, " and ") .. " for " .. profile.Gift.Streak .. " min")
				task.delay(1.1, function()
					panel.Close()
				end)
			end
		end
	end)
end

return Gift
