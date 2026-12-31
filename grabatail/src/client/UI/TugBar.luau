--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Tug)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local TugBar = { Leave = nil :: (() -> ())? }
local WIDE, RING, FAR = 560, 196, 176
local SPAN = RING + FAR

local box = Kit.group("Tug", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.15, 0), WIDE, 64)
local track = Kit.bar(box, WIDE, 58, UDim2.fromOffset(0, 3), Theme.Hand)
local words = Kit.text(track.Root, { Text = "", Size = 42, Z = 5 })
Kit.icon(box, "Grip", 92, UDim2.fromOffset(2, 30), nil, 7)
Kit.button(box, { W = 176, H = 72, Paint = "Red", Text = "Leave", TextSize = 46, At = UDim2.fromOffset(WIDE + 22, -4), Name = "Leave", Radius = 18, Quiet = true }, function()
	if TugBar.Leave then
		TugBar.Leave()
	end
end)
local low = Kit.group("TugBeat", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.15, 0), WIDE, SPAN)
local beat = Kit.new("Frame", { Name = "Beat", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 78 + SPAN / 2), Size = UDim2.fromOffset(RING, RING), Parent = low })
local core = Kit.card(beat, Theme.Empty, RING / 2, 6, { Name = "Core", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 4 })
local hand = Kit.icon(beat, "Hand", RING * 0.74, UDim2.fromScale(0.5, 0.5), nil, 6)
local ring = Kit.new("Frame", { Name = "Ring", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 5, Parent = beat })
Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = ring })
local edge = Kit.stroke(ring, 13, Theme.White, true)
local shout = Kit.text(low, { Text = "", Size = 72, Color = Theme.Hand, At = UDim2.fromOffset(0, 78 + SPAN / 2 + RING / 2 - 8), Box = UDim2.new(1, 0, 0, 76), Z = 8 })
box.Visible, low.Visible = false, false
local said = 0

function TugBar.show(on: boolean)
	if box.Visible ~= on then
		box.Visible, low.Visible = on, on
		shout.Text = ""
		if on then
			Kit.pop(box, 0.7)
		end
	end
end

function TugBar.fill(value: number, round: number)
	track.Set(math.max(value, 0.03))
	words.Text = string.format("Tail %d of %d: %d%%", round, #Rules.Rounds, math.floor(value * 100))
end

function TugBar.beat(gap: number, open: boolean, spent: boolean)
	beat.Visible = open
	local wait = if gap > 0 then Rules.Beat - gap else -gap
	local size = RING + FAR * math.clamp(wait / Rules.Beat, 0, 1)
	ring.Size = UDim2.fromOffset(size, size)
	local good = Rules.good(gap) and not spent
	edge.Color = if good then Theme.Clover else Theme.White
	edge.Transparency = if spent and gap > 0 then 0.6 else 0
	core.BackgroundColor3 = if good then Theme.Clover else Theme.Empty
	hand.Rotation = if good then -10 else 0
end

function TugBar.say(text: string, good: boolean)
	said += 1
	local mine = said
	shout.Text = text
	shout.TextColor3 = if good then Theme.Clover else Theme.White
	shout.Rotation = math.random(-4, 4)
	Kit.pop(shout, if good then 0.4 else 0.7, 0.26)
	task.delay(0.8, function()
		if mine == said then
			shout.Text = ""
		end
	end)
end

return TugBar
