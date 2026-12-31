--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Util = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Util"))
local Banner = require(script.Parent.Banner)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Menu = require(script.Parent.Menu)
local Theme = require(script.Parent.Theme)

export type Offer = { Key: string, Icon: string, Title: string, Line: string, Color: string, Text: string, Paint: string, Press: () -> () }

local Invite = {}
local WIDE, HIGH = 660, 122
local offers: { [string]: Offer } = {}
local shut: { [string]: string } = {}
local now: Offer?
local from = ""

local root = Kit.group("Invite", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.165, 0), WIDE, HIGH)
root.Visible = false
local card = Kit.card(root, Theme.White, 22, 6, { Name = "Card", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
Kit.round(Kit.studs(card, 40, 0.8, 3), 22)
local art = Kit.icon(root, "Flag", 150, UDim2.fromOffset(58, 54), nil, 6)
local title = Kit.text(root, { Text = "", Size = 48, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(134, 10), Box = UDim2.fromOffset(330, 52), Z = 6 })
local line = Kit.text(root, { Text = "", Size = 32, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(134, 64), Box = UDim2.fromOffset(330, 40), Z = 6 })
local press = Kit.button(root, { W = 166, H = 84, Paint = "Lime", Text = "Join", TextSize = 50, At = UDim2.fromOffset(WIDE - 184, 17), Name = "Go", Radius = 18, Z = 6 }, function()
	if now then
		now.Press()
	end
end)
Kit.button(root, { W = 58, H = 58, Paint = "Red", Text = "X", TextSize = 40, At = UDim2.fromOffset(WIDE - 26, -24), Name = "Shut", Radius = 16, Z = 8, Quiet = true, Plain = true }, function()
	if now then
		shut[from] = now.Key
		root.Visible = false
		Banner.hold("Invite", false)
	end
end)

function Invite.set(name: string, offer: Offer?)
	offers[name] = offer :: any
end

function Invite.step()
	now = nil
	for name, offer in offers do
		if shut[name] ~= offer.Key and (not now or name < from) then
			now, from = offer, name
		end
	end
	local offer = now
	local on = offer ~= nil and Menu.free() and not Banner.Under
	if on and offer then
		card.BackgroundColor3 = Util.hex(offer.Color)
		title.Text, line.Text = offer.Title, offer.Line
		Icons.set(art, offer.Icon)
		press.Say(offer.Text)
		press.Paint(offer.Paint)
	end
	if on ~= root.Visible then
		root.Visible = on
		Banner.hold("Invite", on)
		if on then
			Kit.pop(root, 0.6)
		end
	end
end

return Invite
