--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Rebirth)
local Util = require(Shared.Util)
local Audio = require(script.Parent.Parent.Sound)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Shine = require(script.Parent.Shine)
local Theme = require(script.Parent.Theme)

local Raise = {}
local REST = UDim2.fromScale(0.5, 0.3)
local AWAY = UDim2.new(0.5, 0, 0, -320)
local box = Kit.group("Raise", Vector2.new(0.5, 0.5), REST, 900, 420, "Panel", Kit.Top)
box.ZIndex = 30
box.Visible = false
local rays = Kit.art(box, "Rays", 620, UDim2.new(0.5, 0, 0, 120), Theme.Gold, 0.35, 1)
Shine.spin(rays, 1)
local crown = Kit.icon(box, "Crown", 210, UDim2.new(0.5, 0, 0, 120), nil, 4)
local title = Kit.text(box, { Text = "", Size = 92, Color = Theme.Gold, At = UDim2.fromOffset(0, 216), Box = UDim2.new(1, 0, 0, 96), Z = 5 })

local function gain(icon: string, x: number): TextLabel
	Kit.icon(box, icon, 84, UDim2.new(0.5, x, 0, 356), nil, 5)
	return Kit.text(box, { Text = "", Size = 64, X = Enum.TextXAlignment.Left, At = UDim2.new(0.5, x + 50, 0, 320), Box = UDim2.fromOffset(200, 72), Z = 5 })
end
local coins = gain("Coin", -230)
local train = gain("Grip", 70)

local turn = 0
table.insert(Modal.Watch, function(on: boolean)
	if on then
		turn += 1
		box.Visible = false
	end
end)

local function times(value: number): string
	return Util.brief(math.floor(value * 100 + 0.5) / 100, 4) .. "x"
end

function Raise.up(): boolean
	return box.Visible
end

function Raise.show(count: number)
	turn += 1
	local mine = turn
	box.Visible = true
	box.Position = REST
	Kit.pop(box, 0.3, 0.45)
	title.Text = "Rebirth " .. count .. "!"
	crown.Position = UDim2.new(0.5, 0, 0, -180)
	crown.Rotation = -40
	Kit.tween(crown, 0.55, { Position = UDim2.new(0.5, 0, 0, 120), Rotation = 0 }, Enum.EasingStyle.Bounce)
	coins.Text, train.Text = times(Rules.coins(count - 1)), times(Rules.train(count - 1))
	task.delay(0.6, function()
		if turn ~= mine then
			return
		end
		Audio.play("Power", 1.1, 0.8)
		Kit.count(coins, Rules.coins(count - 1), Rules.coins(count), 0.7, times)
		Kit.count(train, Rules.train(count - 1), Rules.train(count), 0.7, times)
	end)
	task.delay(3.2, function()
		if turn ~= mine then
			return
		end
		Kit.tween(box, 0.3, { Position = AWAY }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.3)
		if turn == mine then
			box.Visible = false
		end
	end)
end

return Raise
