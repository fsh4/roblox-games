--!strict
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Audio = require(script.Parent.Parent.Sound)
local Input = require(script.Parent.Parent.Input)
local Store = require(script.Parent.Parent.Store)
local Util = require(ReplicatedStorage:WaitForChild("Shared").Util)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

export type Panel = { Root: Frame, Body: Frame, Open: () -> (), Close: (boolean?) -> (), Shown: boolean, First: GuiObject?, OnClose: (() -> ())?, Title: (string) -> () }

local Modal = { Watch = {} :: { (boolean) -> () }, Current = nil :: any }

local blur = Instance.new("BlurEffect")
blur.Name = "PanelBlur"
blur.Size = 0
blur.Enabled = false
blur.Parent = Lighting

local shade = Kit.new("TextButton", { Name = "Shade", Text = "", AutoButtonColor = false, BackgroundColor3 = Theme.Ink, BackgroundTransparency = 1, Size = UDim2.fromScale(1.4, 1.4), Position = UDim2.fromScale(-0.2, -0.2), ZIndex = 1, Visible = false, Selectable = false, Parent = Kit.Top })
local dark = 0.45
local opened = 0

local function tell(on: boolean)
	for _, fn in Modal.Watch do
		task.spawn(fn, on)
	end
end

function Modal.new(name: string, title: string, icon: string, look: string, w: number, h: number, bare: boolean?): Panel
	local paint = Theme.Paint[look]
	local root = Kit.group(name, Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, if bare then 0 else 14), w, h, "Panel", Kit.Top)
	root.ZIndex = 20
	root.Visible = false
	root.Active = true
	local tail = Kit.new("ImageLabel", { Name = "Tail", Size = UDim2.fromOffset(520, 520), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -30, 1, -70), ZIndex = 0, Parent = root })
	Icons.whole(tail, "Swish")
	Kit.card(root, paint.Lip, 40, 8, { Name = "Base", Size = UDim2.new(1, 0, 1, 14), ZIndex = 1 })
	local plate = Kit.card(root, Theme.White, 40, 0, { Name = "Plate", Size = UDim2.fromScale(1, 1), ZIndex = 2, ClipsDescendants = true })
	Kit.fade(plate, Theme.Panel, Theme.Deep)
	Kit.round(Kit.studs(plate, 58, 0.93, 1), 40)
	local head = Kit.new("Frame", { Name = "Head", BackgroundColor3 = Theme.White, Size = UDim2.new(1, 0, 0, 92), ZIndex = 3, Parent = root })
	Kit.round(head, 40)
	Kit.fade(head, paint.Top, paint.Face, 0.46)
	local foot = Kit.new("Frame", { BackgroundColor3 = paint.Face, Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 1, -44), ZIndex = 1, Parent = head })
	local line = Kit.new("Frame", { BackgroundColor3 = Theme.Ink, Size = UDim2.new(1, 0, 0, 8), Position = UDim2.fromScale(0, 1), ZIndex = 2, Parent = head })
	Kit.sheen(head, 40, 2)
	foot.Name, line.Name = "Foot", "Line"
	local badge = Kit.icon(head, icon, 128, UDim2.fromOffset(74, 36), nil, 6)
	badge.Rotation = -8
	local label = Kit.text(head, { Text = title, Size = 58, Line = 6, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(148, 0), Box = UDim2.new(1, -300, 1, -2), Z = 5, Name = "Title", Drop = 4 })
	local under = head:FindFirstChild("Under") :: TextLabel
	local body = Kit.new("Frame", { Name = "Body", Position = UDim2.fromOffset(34, 122), Size = UDim2.new(1, -68, 1, -148), ZIndex = 4, Parent = root })
	local panel: any
	Kit.button(root, { W = 84, H = 84, Paint = "Red", Icon = "Cross", IconSize = 54, IconAt = UDim2.fromScale(0.5, 0.5), At = UDim2.new(1, 20, 0, -20), Anchor = Vector2.new(1, 0), Radius = 24, Lip = 9, Name = "Close", Z = 8, Line = 6, Quiet = true }, function()
		panel.Close()
	end)
	local clock = 0
	local made: any = {
		Root = root,
		Body = body,
		Shown = false,
		Title = function(text: string)
			label.Text, under.Text = text, text
		end,
		Open = function()
			if panel.Shown then
				return
			end
			if Modal.Current then
				Modal.Current.Close(true)
			end
			opened += 1
			Modal.Current = panel
			panel.Shown = true
			root.Visible = true
			shade.Visible = true
			blur.Enabled = true
			Kit.tween(blur, 0.2, { Size = 14 })
			Kit.tween(shade, 0.2, { BackgroundTransparency = dark })
			Kit.pop(root, 0.85)
			Audio.play("Open")
			if Input.Kind == "Pad" and panel.First then
				GuiService.SelectedObject = panel.First
			end
			tell(true)
			local mine = opened
			task.spawn(function()
				while panel.Shown and opened == mine do
					clock += task.wait()
					tail.Rotation = math.sin(clock * 2.6) * 9 + math.sin(clock * 6.1) * 2
				end
			end)
		end,
		Close = function(quiet: boolean?)
			if not panel.Shown then
				return
			end
			panel.Shown = false
			if Modal.Current == panel then
				Modal.Current = nil
			end
			if quiet then
				root.Visible = false
			else
				local scale = root:FindFirstChildOfClass("UIScale") :: UIScale
				Kit.tween(scale, 0.1, { Scale = Kit.size("Panel") * 0.86 })
				task.delay(0.1, function()
					if not panel.Shown then
						root.Visible = false
					end
				end)
				Audio.play("Close")
				shade.Visible = false
				shade.BackgroundTransparency = 1
				blur.Size = 0
				blur.Enabled = false
			end
			GuiService.SelectedObject = nil
			local after = panel.OnClose
			if after then
				after()
			end
			if not quiet then
				tell(false)
			end
		end,
	}
	panel = made
	return panel :: Panel
end

function Modal.purse(panel: Panel)
	local head = panel.Root:FindFirstChild("Head") :: Frame
	local pill = Kit.card(head, Theme.Slot, 30, 5, { Name = "Purse", Size = UDim2.fromOffset(236, 60), Position = UDim2.new(1, -96, 0.5, -1), AnchorPoint = Vector2.new(1, 0.5), ZIndex = 5 })
	Kit.icon(pill, "Coin", 78, UDim2.new(0, 14, 0.5, 0), nil, 7)
	local label = Kit.text(pill, { Text = "0", Size = 40, Color = Theme.Gold, At = UDim2.fromOffset(44, 0), Box = UDim2.new(1, -56, 1, -1), Z = 6 })
	local shown = ""
	RunService.PreRender:Connect(function()
		if panel.Shown then
			local text = Util.short(math.floor(Store.coins()))
			if text ~= shown then
				shown = text
				label.Text = text
			end
		end
	end)
end

function Modal.shut()
	if Modal.Current then
		Modal.Current.Close()
	end
end

shade.Activated:Connect(function()
	local panel = Modal.Current
	if panel and not panel.Hold then
		Modal.shut()
	end
end)

return Modal
