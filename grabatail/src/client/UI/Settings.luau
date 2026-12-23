--!strict
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Icons = require(script.Parent.Icons)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)

local Settings = {}
local panel = Modal.new("Settings", "SETTINGS", "Cog", "Teal", 800, 500)
local rows: { [string]: { Button: Kit.Button, Icon: ImageLabel } } = {}

local function row(key: string, name: string, y: number)
	local card = Kit.card(panel.Body, Theme.Card, 28, 6, { Size = UDim2.new(1, -12, 0, 140), Position = UDim2.fromOffset(6, y), Name = key })
	local icon = Kit.icon(card, key .. "On", 112, UDim2.fromOffset(84, 70))
	Kit.text(card, { Text = name, Size = 54, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(166, 0), Box = UDim2.new(1, -400, 1, -4) })
	rows[key] = {
		Icon = icon,
		Button = Kit.button(card, { W = 200, H = 100, Paint = "Lime", Text = "ON", TextSize = 48, At = UDim2.new(1, -22, 0.5, 0), Anchor = Vector2.new(1, 0.5), Name = "Switch" }, function()
			local set = Store.Profile.Set
			set[key] = not set[key]
			Net.send("Set", key, set[key])
			Settings.apply(set)
		end),
	}
end
row("Music", "Music", 4)
row("Sound", "Sound", 164)

function Settings.apply(set: any)
	Audio.set(set.Music, set.Sound)
	for key, item in rows do
		local on = set[key]
		item.Button.Say(if on then "ON" else "OFF")
		item.Button.Paint(if on then "Lime" else "Grey")
		Icons.set(item.Icon, key .. (if on then "On" else "Off"))
	end
end

function Settings.open()
	Settings.apply(Store.Profile.Set)
	panel.Open()
end

return Settings
