--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Conga)
local Util = require(Shared.Util)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local LineBar = {}
local GAP, SIZE = 47, 36
local LIT, DIM = { "ff5fa2", "ffd84a", "4ab8ff", "7be84a" }, Util.hex("2b3560")
local wide = Rules.Need * GAP + 130

local row = Kit.group("Conga", Vector2.zero, UDim2.new(0, 14, 0, if Kit.Phone then 62 else 66), wide, 84)
row.Visible = false
local dots: { Frame } = {}
for index = 1, Rules.Need do
	local dot = Kit.card(row, DIM, 8, 5, { Name = "Dot" .. index, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(28 + (index - 1) * GAP, 42), Size = UDim2.fromOffset(SIZE, SIZE), ZIndex = 3 })
	Kit.studs(dot, 18, 0.8, 4)
	dots[index] = dot
end
local prize = Kit.icon(row, "Gift", 92, UDim2.fromOffset(Rules.Need * GAP + 52, 38), nil, 4)
local lit, won = -1, false

function LineBar.show(on: boolean)
	if row.Visible ~= on then
		row.Visible = on
		if on then
			lit, won = -1, false
			Kit.pop(row, 0.6)
		end
	end
end

function LineBar.set(count: number, done: boolean)
	local now = if done then Rules.Need else math.min(count, Rules.Need)
	if now == lit and done == won then
		return
	end
	lit = now
	for index, dot in dots do
		dot.BackgroundColor3 = if index <= now then Util.hex(LIT[(index - 1) % #LIT + 1]) else DIM
	end
	if done and not won then
		Kit.pop(prize, 1.9, 0.4)
	end
	won = done
	prize.ImageColor3 = if done or now >= Rules.Need - 1 then Theme.White else Color3.fromHex("c9cbd8")
end

function LineBar.pop(count: number)
	local dot = dots[math.min(count, Rules.Need)]
	if dot then
		Kit.pop(dot, 1.7, 0.25)
	end
end

return LineBar
