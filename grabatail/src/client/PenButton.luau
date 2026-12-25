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

local PIXELS = 60
local REST, DOWN = UDim2.fromScale(0.5, 0.56), UDim2.fromScale(0.5, 0.585)
local ROUND = UDim.new(0.14, 0)

type Data = { Gui: SurfaceGui, Holder: BasePart, Pill: Frame, Lip: Frame, Shade: UIGradient, Price: TextLabel, Level: TextLabel, Rich: boolean }
export type Button = typeof(setmetatable({} :: Data, PenButton))

local function brick(parent: Instance, name: string, at: UDim2, z: number): Frame
	local frame = Kit.new("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0), Position = at, Size = UDim2.fromScale(0.86, 0.35), BackgroundColor3 = Theme.White, ZIndex = z, Parent = parent })
	Kit.new("UICorner", { CornerRadius = ROUND, Parent = frame })
	return frame
end

function PenButton.new(at: CFrame, w: number, h: number, parent: Instance, press: () -> ()): Button
	local gui = Signs.screen(at, w, h, PIXELS, parent)
	local holder = gui.Parent :: BasePart
	holder.CanQuery = true
	gui.Name = "PenButton"
	gui.Active = true
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local root = Kit.new("TextButton", { Name = "Raise", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })
	local title = Signs.line(root, 0.04, 0.28, Theme.White, 0.04, 0.92)
	title.Text = "Upgrade Pen"
	local level = Signs.line(root, 0.32, 0.2, Theme.Cash, 0.04, 0.92)
	local lip = brick(root, "Lip", UDim2.fromScale(0.5, 0.6), 2)
	Kit.new("UIStroke", { Color = Theme.Ink, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize, Thickness = 0.07, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = lip })
	local pill = brick(root, "Pill", REST, 3)
	local shade = Kit.fade(pill, Theme.White, Theme.White)
	local studs = Kit.new("ImageLabel", { Name = "Studs", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromScale(0.095, 0.5), ImageTransparency = 0.6, ZIndex = 3, Parent = pill })
	Icons.whole(studs, "Brick")
	Kit.new("UICorner", { CornerRadius = ROUND, Parent = studs })
	local price = Signs.line(pill, 0.08, 0.84, Theme.White, 0.04, 0.92)
	price.ZIndex = 5
	local self = setmetatable({ Gui = gui, Holder = holder, Pill = pill, Lip = lip, Shade = shade, Price = price, Level = level, Rich = true } :: Data, PenButton)
	self:rich(false)
	root.MouseButton1Down:Connect(function()
		pill.Position = DOWN
	end)
	local function up()
		TweenService:Create(pill, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Position = REST }):Play()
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
end

function PenButton.say(self: Button, level: number, cost: number)
	self.Level.Text = "Level " .. level .. " > Level " .. level + 1
	self.Price.Text = "$" .. Util.short(cost)
end

function PenButton.destroy(self: Button)
	self.Gui:Destroy()
	self.Holder:Destroy()
end

return PenButton
