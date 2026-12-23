--!strict
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Input = {}
Input.Steer = 0
Input.Kind = "Key" :: string
Input.On = false
Input.Eager = false
Input.Tap = nil :: (() -> ())?
Input.Home = nil :: (() -> ())?
Input.Changed = {} :: { (string) -> () }

local keys = { Left = false, Right = false }
local stick = 0
local finger: InputObject?
local from = Vector2.zero
local began = 0
local moved = 0
local drag = 0

local function kind(name: string)
	if Input.Kind ~= name then
		Input.Kind = name
		for _, fn in Input.Changed do
			task.spawn(fn, name)
		end
	end
end

local function tap()
	local fn = Input.Tap
	if Input.On and fn then
		fn()
	end
end
Input.press = tap

local lefts = { [Enum.KeyCode.A] = true, [Enum.KeyCode.Left] = true }
local rights = { [Enum.KeyCode.D] = true, [Enum.KeyCode.Right] = true }
local taps = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonR2] = true, [Enum.KeyCode.W] = true, [Enum.KeyCode.Up] = true, [Enum.KeyCode.E] = true }

local function sort(t: Enum.UserInputType)
	if t == Enum.UserInputType.Touch then
		kind("Touch")
	elseif t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseMovement then
		kind("Key")
	elseif string.find(t.Name, "Gamepad") then
		kind("Pad")
	end
end

function Input.enable(on: boolean)
	Input.On = on
	keys.Left, keys.Right, stick, drag, finger = false, false, 0, 0, nil
	Input.Steer = 0
	if on then
		ContextActionService:BindActionAtPriority("TailRide", function()
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.ButtonA, Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.Thumbstick1)
	else
		ContextActionService:UnbindAction("TailRide")
	end
end

function Input.read(): number
	local value = drag + stick
	if keys.Left then
		value -= 1
	end
	if keys.Right then
		value += 1
	end
	Input.Steer = math.clamp(value, -1, 1)
	return Input.Steer
end

function Input.start()
	if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		Input.Kind = "Touch"
	elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		Input.Kind = "Pad"
	end
	UserInputService.LastInputTypeChanged:Connect(sort)
	UserInputService.InputBegan:Connect(function(input, used)
		if not Input.On then
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch then
			if used then
				return
			end
			local wide = (Workspace.CurrentCamera :: Camera).ViewportSize.X
			if input.Position.X > wide * 0.56 then
				tap()
			elseif not finger then
				finger = input
				from = Vector2.new(input.Position.X, input.Position.Y)
				began = os.clock()
				moved = 0
				if Input.Eager then
					moved = math.huge
					tap()
				end
			end
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			if not used then
				tap()
			end
			return
		end
		if UserInputService:GetFocusedTextBox() then
			return
		end
		if lefts[input.KeyCode] then
			keys.Left = true
		elseif rights[input.KeyCode] then
			keys.Right = true
		elseif taps[input.KeyCode] then
			tap()
		elseif input.KeyCode == Enum.KeyCode.H or input.KeyCode == Enum.KeyCode.ButtonY then
			local fn = Input.Home
			if fn then
				fn()
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not Input.On then
			return
		end
		if input == finger then
			local wide = (Workspace.CurrentCamera :: Camera).ViewportSize.X * 0.055
			local x = input.Position.X
			moved = math.max(moved, math.abs(x - from.X))
			local gap = x - from.X
			if math.abs(gap) > wide then
				from = Vector2.new(x - math.sign(gap) * wide, from.Y)
				gap = math.sign(gap) * wide
			end
			drag = if math.abs(gap) < 5 then 0 else gap / wide
		elseif input.KeyCode == Enum.KeyCode.Thumbstick1 then
			stick = if math.abs(input.Position.X) > 0.15 then input.Position.X else 0
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == finger then
			finger = nil
			drag = 0
			if os.clock() - began < 0.22 and moved < 10 then
				tap()
			end
		elseif lefts[input.KeyCode] then
			keys.Left = false
		elseif rights[input.KeyCode] then
			keys.Right = false
		end
	end)
end

return Input
