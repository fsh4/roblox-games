--!strict
local RunService = game:GetService("RunService")

local Icons = require(script.Parent.Icons)

local Shine = {}
local WHITE = Color3.new(1, 1, 1)
local moves: { [Instance]: (number) -> () } = {}

local function run(item: Instance, step: (number) -> ())
	moves[item] = step
end

local function band(): NumberSequence
	local n = NumberSequenceKeypoint.new
	return NumberSequence.new({ n(0, 1), n(0.3, 1), n(0.32, 0.62), n(0.42, 0.62), n(0.44, 1), n(0.5, 1), n(0.52, 0.42), n(0.68, 0.42), n(0.7, 1), n(1, 1) })
end

function Shine.sweep(parent: GuiObject, radius: number, every: number, z: number?): Frame
	local frame = Instance.new("Frame")
	frame.Name = "Sweep"
	frame.BackgroundColor3 = WHITE
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = z or 2
	frame.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = frame
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 24
	gradient.Transparency = band()
	gradient.Parent = frame
	frame.Parent = parent
	local shift = math.random() * every
	run(frame, function(clock)
		local k = ((clock + shift) % every) / 0.75
		frame.Visible = k < 1
		if k < 1 then
			gradient.Offset = Vector2.new(-1.1 + 2.2 * k, 0)
		end
	end)
	return frame
end

function Shine.glow(parent: Instance, size: UDim2, at: UDim2, color: Color3, z: number): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = "Aura"
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Size = size
	image.Position = at
	image.ImageColor3 = color
	image.ZIndex = z
	Icons.whole(image, "Glow")
	image.Parent = parent
	run(image, function(clock)
		image.ImageTransparency = 0.42 + math.sin(clock * 3.4) * 0.22
	end)
	return image
end

function Shine.stars(parent: GuiObject, count: number, size: number, z: number)
	for index = 1, count do
		local image = Instance.new("ImageLabel")
		image.Name = "Twinkle"
		image.BackgroundTransparency = 1
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.ZIndex = z
		Icons.whole(image, "Star")
		image.Parent = parent
		local shift = index * 0.61
		local turn = -1
		run(image, function(clock)
			local t = (clock + shift) / 1.3
			local k = math.sin(t % 1 * math.pi)
			if t // 1 ~= turn then
				turn = t // 1
				local side = (turn + index) % 3
				local along = 0.1 + math.random() * 0.8
				image.Position = if side == 0 then UDim2.fromScale(along, 0.02) elseif side == 1 then UDim2.fromScale(0.98, along * 0.6) else UDim2.fromScale(0.02, along * 0.6)
			end
			image.Size = UDim2.fromOffset(size * k, size * k)
			image.Rotation = t * 70
		end)
	end
end

function Shine.spin(item: GuiObject, shift: number)
	run(item, function(clock)
		item.Rotation = (clock * 22 + shift * 40) % 360
	end)
end

function Shine.wag(item: GuiObject, on: () -> boolean, base: number)
	run(item, function(clock)
		local t = clock % 2.6
		item.Rotation = if t < 0.7 and on() then base + math.sin(t * 27) * 13 * (1 - t / 0.7) else base
	end)
end

RunService.PreRender:Connect(function()
	local clock = os.clock()
	for item, step in moves do
		if item.Parent then
			step(clock)
		else
			moves[item] = nil
		end
	end
end)

return Shine
