--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Race = require(ReplicatedStorage:WaitForChild("Shared").Race)

local RaceInput = { Way = 0, Held = false, Pad = nil :: Vector2?, Thumb = 0, Quit = nil :: (() -> ())? }
local LEFT = { [Enum.KeyCode.A] = true, [Enum.KeyCode.Left] = true, [Enum.KeyCode.DPadLeft] = true }
local RIGHT = { [Enum.KeyCode.D] = true, [Enum.KeyCode.Right] = true, [Enum.KeyCode.DPadRight] = true }
local HOLD = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.LeftShift] = true, [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonR2] = true, [Enum.KeyCode.ButtonR1] = true }
local TAP, SPLIT, SOFT, FULL = 0.09, 0.46, 0.16, 0.6
local MOST, EVERY, KEEP = 6, 0.14, 2
local on = false
local lefts, rights, holds = {} :: { [Enum.KeyCode]: boolean }, {} :: { [Enum.KeyCode]: boolean }, {} :: { [any]: boolean }
local stick, since, side = 0, 0, 0
local thumb: InputObject?
local tokens, filled = MOST, 0

local function level(x: number): number
	local far = math.abs(x)
	return if far < SOFT then 0 elseif far < FULL then math.sign(x) else 2 * math.sign(x)
end

function RaceInput.open()
	on = true
	table.clear(lefts)
	table.clear(rights)
	table.clear(holds)
	stick, side, thumb, tokens, filled = 0, 0, nil, MOST, os.clock()
	RaceInput.Way, RaceInput.Held, RaceInput.Thumb = 0, false, 0
end

function RaceInput.close()
	on = false
	RaceInput.Way, RaceInput.Held, RaceInput.Thumb = 0, false, 0
end

local function drag(input: InputObject)
	local wide = (Workspace.CurrentCamera :: Camera).ViewportSize.X
	local middle = RaceInput.Pad or Vector2.new(wide * 0.17, 0)
	RaceInput.Thumb = math.clamp((input.Position.X - middle.X) / (wide * 0.1), -1, 1)
end

function RaceInput.step(): number
	local keys = (if next(rights) then 1 else 0) - (if next(lefts) then 1 else 0)
	if keys ~= side then
		side, since = keys, os.clock()
	end
	local way = 0
	if thumb then
		way = level(RaceInput.Thumb)
	elseif keys ~= 0 then
		way = keys * (if os.clock() - since < TAP then 1 else 2)
	else
		way = level(stick)
	end
	RaceInput.Way, RaceInput.Held = way, next(holds) ~= nil
	return Race.code(way, RaceInput.Held)
end

function RaceInput.pay(urgent: boolean): boolean
	local now = os.clock()
	tokens = math.min(MOST, tokens + (now - filled) / EVERY)
	filled = now
	if tokens < (if urgent then 1 else 1 + KEEP) then
		return false
	end
	tokens -= 1
	return true
end

function RaceInput.start()
	UserInputService.InputBegan:Connect(function(input, used)
		if not on then
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch then
			if used then
				return
			elseif input.Position.X < (Workspace.CurrentCamera :: Camera).ViewportSize.X * SPLIT then
				if not thumb then
					thumb = input
					drag(input)
				end
			else
				holds[input] = true
			end
		elseif UserInputService:GetFocusedTextBox() then
			return
		elseif LEFT[input.KeyCode] then
			lefts[input.KeyCode] = true
		elseif RIGHT[input.KeyCode] then
			rights[input.KeyCode] = true
		elseif HOLD[input.KeyCode] then
			holds[input.KeyCode] = true
		elseif input.KeyCode == Enum.KeyCode.ButtonB and RaceInput.Quit then
			RaceInput.Quit()
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input == thumb then
			drag(input)
		elseif input.KeyCode == Enum.KeyCode.Thumbstick1 then
			stick = input.Position.X
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == thumb then
			thumb = nil
			RaceInput.Thumb = 0
		end
		holds[input] = nil
		holds[input.KeyCode] = nil
		lefts[input.KeyCode] = nil
		rights[input.KeyCode] = nil
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		table.clear(lefts)
		table.clear(rights)
		table.clear(holds)
	end)
end

return RaceInput
