--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Grip = require(Shared.Grip)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Net = require(script.Parent.Parent.Net)
local Audio = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local GymBar = {}
local WIDE = 560

local box = Kit.group("Gym", Vector2.new(0.5, 0), UDim2.new(0.5, -70, 0.19, 0), WIDE, 64)
local track = Kit.bar(box, WIDE, 58, UDim2.fromOffset(0, 3), Theme.Hand)
local words = Kit.text(track.Root, { Text = "", Size = 44, Z = 5 })
Kit.icon(box, "Grip", 92, UDim2.fromOffset(2, 30), nil, 7)
local plus = Kit.text(box, { Text = "", Size = 70, Color = Theme.Hand, At = UDim2.fromOffset(0, 74), Box = UDim2.new(1, 0, 0, 74), Z = 6 })
local offer = Kit.button(box, { W = 236, H = 96, Paint = "Lime", Text = "", TextSize = 46, Icon = "Up", IconSize = 78, IconAt = UDim2.fromOffset(34, 42), TextAt = UDim2.fromOffset(62, -1), TextBox = UDim2.new(1, -72, 1, 0), At = UDim2.new(1, 26, 0.5, 0), Anchor = Vector2.new(0, 0.5), Name = "Next", Shine = 4 }, function()
	local profile = Store.Profile
	local price = Config.Train.Price[profile.Bar + 1]
	if price and Store.coins() < price then
		Audio.play("No")
		Toast.say("You need " .. Util.short(price - Store.coins()) .. " more coins", true)
	elseif price then
		Net.send("Bar")
	end
end)
box.Visible = false
local rich: boolean? = nil

local NEED: { number } = {}
for index, world in Worlds.List do
	NEED[index] = if index == 1 then 0 else Grip.need(world.From)
end

function GymBar.fill()
	local profile = Store.Profile
	local have = math.floor(profile.Max)
	local goal: number?
	for index, need in NEED do
		if have < need then
			goal = index
			break
		end
	end
	if goal then
		local from, to = NEED[goal - 1], NEED[goal]
		words.Text = Worlds.List[goal].Show .. "  " .. Util.short(have) .. " / " .. Util.short(to)
		track.Paint(Util.hex(Worlds.List[goal].Color))
		track.Set(math.max(0.03, (have - from) / (to - from)))
	else
		words.Text = Util.short(have) .. " Grip"
		track.Set(1)
	end
	local price = Config.Train.Price[profile.Bar + 1]
	offer.Root.Visible = price ~= nil
	if price then
		offer.Say("$" .. Util.short(price))
		local now = Store.coins() >= price
		if now ~= rich then
			rich = now
			offer.Paint(if now then "Lime" else "Grey")
		end
	end
end

function GymBar.show(on: boolean)
	box.Visible = on
	plus.Text = ""
	if on then
		GymBar.fill()
		Kit.pop(box, 0.7)
	end
end

function GymBar.rep(gain: number, quick: boolean, color: Color3?)
	plus.Text = "+" .. (if gain >= 1000 then Util.short(gain) elseif gain % 1 == 0 then tostring(gain) else string.format("%.1f", gain)) .. " Grip"
	plus.TextColor3 = color or Theme.Hand
	plus.Rotation = math.random(-4, 4)
	Kit.pop(plus, if quick then 0.4 else 0.6, 0.28)
end

GymBar.Root = box
GymBar.Offer = offer.Root

return GymBar
