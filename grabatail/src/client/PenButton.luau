--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Util = require(ReplicatedStorage:WaitForChild("Shared").Util)
local Signs = require(script.Parent.Signs)
local Icons = require(script.Parent.UI.Icons)
local Kit = require(script.Parent.UI.Kit)
local Theme = require(script.Parent.UI.Theme)

local PenButton = {}
PenButton.__index = PenButton

local W, H = 5.8, 6.4
local DULL = Util.hex("9aa3b8")

type Data = { Gui: BillboardGui, Holder: Instance, Icon: ImageLabel, Glow: ImageLabel, Pill: Frame, Lip: Frame, Shade: UIGradient, Price: TextLabel, Rich: boolean }
export type Button = typeof(setmetatable({} :: Data, PenButton))

local function brick(parent: Instance, name: string, y: number, z: number): Frame
	local frame = Kit.new("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, y), Size = UDim2.fromScale(0.94, 0.3), BackgroundColor3 = Theme.White, ZIndex = z, Parent = parent })
	Kit.new("UICorner", { CornerRadius = UDim.new(0.24, 0), Parent = frame })
	return frame
end

function PenButton.new(at: Vector3, parent: Instance, press: () -> ()): Button
	local gui = Signs.bill(at, W, H, 80, parent, 12, 25)
	local holder = gui.Parent :: Instance
	gui.Name = "PenButton"
	gui.Active = true
	gui.AlwaysOnTop = true
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local root = Kit.new("TextButton", { Name = "Raise", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })
	local glow = Kit.new("ImageLabel", { Name = "Glow", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.34), Size = UDim2.fromScale(1, 0.9), ImageColor3 = Util.hex("b6ff5c"), ImageTransparency = 0.25, ZIndex = 1, Parent = root })
	Icons.set(glow, "Glow")
	local lip = brick(root, "Lip", 0.695, 2)
	Kit.new("UIStroke", { Color = Theme.Ink, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize, Thickness = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = lip })
	local pill = brick(root, "Pill", 0.66, 3)
	local shade = Kit.fade(pill, Theme.White, Theme.White)
	local studs = Kit.new("ImageLabel", { Name = "Studs", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromScale(0.125, 0.355), ImageTransparency = 0.6, ZIndex = 3, Parent = pill })
	Icons.whole(studs, "Brick")
	Kit.new("UICorner", { CornerRadius = UDim.new(0.24, 0), Parent = studs })
	local price = Signs.line(pill, 0.1, 0.8, Theme.White, 0.04, 0.92)
	price.ZIndex = 5
	local icon = Kit.new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.34), Size = UDim2.fromScale(0.72, 0.72 * W / H), ScaleType = Enum.ScaleType.Fit, ZIndex = 4, Parent = root })
	Icons.set(icon, "Upgrade")
	local self = setmetatable({ Gui = gui, Holder = holder, Icon = icon, Glow = glow, Pill = pill, Lip = lip, Shade = shade, Price = price, Rich = true } :: Data, PenButton)
	self:rich(false)
	root.MouseButton1Down:Connect(function()
		pill.Position = UDim2.fromScale(0.5, 0.69)
	end)
	local function up()
		TweenService:Create(pill, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.66) }):Play()
	end
	root.MouseButton1Up:Connect(up)
	root.MouseLeave:Connect(up)
	root.Activated:Connect(press)
	return self
end

function PenButton.rich(self: Button, on: boolean)
	if self.Rich == on then
		return
	end
	self.Rich = on
	local paint = if on then Theme.Paint.Lime else Theme.Paint.Grey
	self.Shade.Color = ColorSequence.new(paint.Top, paint.Face)
	self.Lip.BackgroundColor3 = paint.Lip
	self.Icon.ImageColor3 = if on then Theme.White else DULL
	self.Glow.Visible = on
end

function PenButton.say(self: Button, text: string)
	self.Price.Text = text
end

function PenButton.show(self: Button, on: boolean)
	self.Gui.Enabled = on
end

function PenButton.step(self: Button, clock: number)
	local hop = if self.Rich then math.abs(math.sin(clock * 3.2)) else 0
	self.Icon.Position = UDim2.fromScale(0.5, 0.35 - hop * 0.06)
	self.Glow.ImageTransparency = 0.45 - hop * 0.25
end

function PenButton.destroy(self: Button)
	self.Gui:Destroy()
	self.Holder:Destroy()
end

return PenButton
