--!strict
local Players = game:GetService("Players")

local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Banner = require(script.Parent.Banner)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Speech = {}
local FACE, WIDE, ROW, TEXT = 92, 560, 30, 30
local PACE, STAY = 0.025, 6

local box = Kit.group("Speech", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, -220), 420, 100, "Hud", Kit.Top)
box.ZIndex = 41
local sheet = Kit.card(box, Theme.Ink, 22, 0, { Name = "Sheet", BackgroundTransparency = 0.38, Position = UDim2.fromOffset(FACE / 2, 0), Size = UDim2.new(1, -FACE / 2, 1, 0) })
local ring = Kit.new("Frame", { Name = "Ring", BackgroundColor3 = Theme.White, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(FACE, FACE), ZIndex = 5, Parent = box })
Kit.circle(ring)
Kit.stroke(ring, 5, nil, true)
local head = Kit.new("ImageLabel", { Name = "Head", BackgroundColor3 = Theme.Sky, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(FACE - 10, FACE - 10), ZIndex = 6, Parent = ring })
Kit.circle(head)
local LEFT = FACE / 2 + 18
local who = Kit.text(sheet, { Text = "", Size = 26, Color = Theme.Gold, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(LEFT, 9), Box = UDim2.new(1, -LEFT - 14, 0, 30), Z = 6, Name = "Who" })
local said = Kit.text(sheet, { Text = "", Size = TEXT, Wrap = true, X = Enum.TextXAlignment.Left, Y = Enum.TextYAlignment.Top, At = UDim2.fromOffset(LEFT, 42), Box = UDim2.new(1, -LEFT - 22, 1, -48), Z = 6, Name = "Said" })
local spoke = 0

local function place(): UDim2
	local size = Kit.size("Hud")
	local training = Players.LocalPlayer:GetAttribute("Training") ~= nil
	return UDim2.new(0.5, 0, 0, (if Kit.Phone then 54 else 118) + (if Banner.low() then 156 * size else 0) + (if training then 190 * size else 0))
end

function Speech.say(text: string, id: number, name: string)
	spoke += 1
	local mine = spoke
	local letters = utf8.len(text) or #text
	local across = math.clamp(math.max(letters, #name + 2) * TEXT * 0.66, 220, WIDE)
	local rows = math.max(1, math.ceil(letters * TEXT * 0.53 / across))
	box.Size = UDim2.fromOffset(FACE / 2 + LEFT + across + 22, math.max(FACE, 54 + rows * ROW))
	head.Image = "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=150&h=150"
	who.Text, said.Text = name, text
	said.MaxVisibleGraphemes = 0
	Audio.play("Bell")
	Kit.tween(box, 0.35, { Position = place() }, Enum.EasingStyle.Back)
	Kit.pop(ring, 0.5, 0.3)
	task.spawn(function()
		for index = 1, letters do
			if spoke ~= mine then
				return
			end
			said.MaxVisibleGraphemes = index
			task.wait(PACE)
		end
		said.MaxVisibleGraphemes = -1
		task.wait(STAY + letters * 0.03)
		if spoke == mine then
			Kit.tween(box, 0.22, { Position = UDim2.new(0.5, 0, 0, -220) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
end

function Speech.start()
	Net.on("Say", function(text: any, id: any, name: any)
		if type(text) == "string" and type(id) == "number" and type(name) == "string" then
			Speech.say(text, id, name)
		end
	end)
end

return Speech
