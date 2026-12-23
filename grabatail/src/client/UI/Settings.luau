--!strict
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Icons = require(script.Parent.Icons)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)

local Settings = {}
local panel = Modal.new("Settings", "Settings", "Gear", 860, 620)
local rows: { [string]: { Button: Kit.Button, Icon: ImageLabel } } = {}

local function row(key: string, name: string, line: string, look: string, y: number)
	local paint = Theme.Paint[look]
	local card = Kit.card(panel.Body, Theme.White, 20, 5, { Size = UDim2.new(1, -8, 0, 158), Position = UDim2.fromOffset(4, y), Name = key })
	Kit.fade(card, paint.Top, paint.Face)
	local icon = Kit.icon(card, key .. "On", 128, UDim2.fromOffset(86, 79))
	Kit.text(card, { Text = name, Size = 66, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(170, 20), Box = UDim2.new(1, -400, 0, 68) })
	Kit.text(card, { Text = line, Size = 36, Font = Theme.Body, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(172, 92), Box = UDim2.new(1, -400, 0, 40) })
	rows[key] = {
		Icon = icon,
		Button = Kit.button(card, { W = 208, H = 104, Paint = "Lime", Text = "ON", TextSize = 62, At = UDim2.new(1, -24, 0.5, 0), Anchor = Vector2.new(1, 0.5), Name = "Switch" }, function()
			local set = Store.Profile.Set
			set[key] = not set[key]
			Net.send("Set", key, set[key])
			Settings.apply(set)
		end),
	}
end
local SHOWS = {
	{ "ALWAYS", "Lime", "Full show for every crate" },
	{ "1K+", "Blue", "Full show from 1 in 1,000" },
	{ "100K+", "Purple", "Full show from 1 in 100,000" },
	{ "NEVER", "Red", "Straight to the animal" },
}
row("Music", "Music", "Songs", "Purple", 6)
row("Sound", "Sound", "Animals and hits", "Blue", 184)

local crate = Kit.card(panel.Body, Theme.White, 20, 5, { Size = UDim2.new(1, -8, 0, 158), Position = UDim2.fromOffset(4, 362), Name = "Show" })
Kit.fade(crate, Theme.Paint.Orange.Top, Theme.Paint.Orange.Face)
Kit.icon(crate, "Show", 128, UDim2.fromOffset(86, 79))
Kit.text(crate, { Text = "Crate show", Size = 66, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(170, 20), Box = UDim2.new(1, -440, 0, 68) })
local showLine = Kit.text(crate, { Text = "", Size = 32, Font = Theme.Body, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(172, 92), Box = UDim2.new(1, -440, 0, 40) })
local showButton = Kit.button(crate, { W = 230, H = 104, Paint = "Lime", Text = "ALWAYS", TextSize = 48, At = UDim2.new(1, -24, 0.5, 0), Anchor = Vector2.new(1, 0.5), Name = "Switch" }, function()
	local set = Store.Profile.Set
	set.Show = (set.Show or 1) % #SHOWS + 1
	Net.send("Set", "Show", set.Show)
	Settings.apply(set)
end)

function Settings.apply(set: any)
	Audio.set(set.Music, set.Sound)
	local look = SHOWS[set.Show or 1]
	showButton.Say(look[1])
	showButton.Paint(look[2])
	showLine.Text = look[3]
	for key, item in rows do
		local on = set[key]
		item.Button.Say(if on then "ON" else "OFF")
		item.Button.Paint(if on then "Lime" else "Red")
		Icons.set(item.Icon, key .. (if on then "On" else "Off"))
	end
end

function Settings.open()
	Settings.apply(Store.Profile.Set)
	panel.Open()
end

return Settings
