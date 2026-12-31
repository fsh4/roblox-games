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

local GymBar = { Leans = false }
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
local crowd = Kit.new("Frame", { Name = "Party", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 74), Size = UDim2.fromOffset(440, 48), BackgroundTransparency = 1, Parent = box })
local share = Kit.bar(crowd, 440, 44, UDim2.fromOffset(0, 2), Util.hex("ffb02e"))
local many = Kit.text(share.Root, { Text = "", Size = 34, Z = 5 })
Kit.icon(crowd, "EvPower", 84, UDim2.fromOffset(0, 22), nil, 7)
crowd.Visible = false
box.Visible = false
local rich: boolean? = nil

local NEED: { number } = {}
for index in Worlds.List do
	NEED[index] = Grip.ready(index)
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

function GymBar.lean(on: boolean)
	GymBar.Leans = on
	Kit.tween(box, 0.25, { Position = UDim2.new(0.5, -70 - (if on then 330 * Kit.size("Hud") else 0), 0.19, 0) })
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

function GymBar.party(row: { Text: string, Share: number, Full: boolean, Times: number }?)
	if row then
		if many.Text ~= row.Text then
			many.Text = row.Text
			share.Set(math.max(0.04, row.Share))
			share.Paint(Util.hex(if row.Full then "6fe04a" else "ffb02e"))
		end
	elseif not crowd.Visible then
		return
	else
		many.Text = ""
	end
	if crowd.Visible ~= (row ~= nil) then
		crowd.Visible = row ~= nil
		plus.Position = UDim2.fromOffset(0, if row then 124 else 74)
		if row then
			Kit.pop(crowd, 0.6)
		end
	end
end

GymBar.Root = box
GymBar.Offer = offer.Root

return GymBar
