--!strict
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Audio = require(script.Parent.Parent.Sound)
local Guard = require(script.Parent.Parent.Guard)
local Input = require(script.Parent.Parent.Input)
local Store = require(script.Parent.Parent.Store)
local Util = require(ReplicatedStorage:WaitForChild("Shared").Util)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

export type Panel = { Root: Frame, Body: Frame, Open: () -> (), Close: (boolean?) -> (), Shown: boolean, First: GuiObject?, OnClose: (() -> ())?, Title: (string) -> () }

local Modal = { Watch = {} :: { (boolean) -> () }, Current = nil :: any }

local blur = Instance.new("BlurEffect")
blur.Name = "PanelBlur"
blur.Size = 0
blur.Enabled = false
blur.Parent = Lighting

local shade = Kit.new("TextButton", { Name = "Shade", Text = "", AutoButtonColor = false, BackgroundColor3 = Theme.Ink, BackgroundTransparency = 1, Size = UDim2.fromScale(1.4, 1.4), Position = UDim2.fromScale(-0.2, -0.2), ZIndex = 1, Visible = false, Selectable = false, Modal = true, Parent = Kit.Shade })
local dark = 0.62
local opened = 0
local REST = 22
local BAR = Vector2.new(112, 56)

local function tell(on: boolean)
	for _, fn in Modal.Watch do
		task.spawn(fn, on)
	end
end

local GUESTS: { [string]: { string } } = {
	Shop = { "Pig", "TailPig" },
	Pets = { "Cow", "TailCow" },
	Index = { "Lion", "TailLion" },
	Gift = { "Unicorn", "TailUnicorn" },
	Settings = { "Zebra", "TailZebra" },
	Riders = { "Gorilla", "TailFox" },
	Odds = { "StarWhale", "TailFox" },
	Friends = { "Pig", "TailPig" },
	Quests = { "Tiger", "TailTiger" },
	Eggs = { "Chicken", "TailCow" },
	Rebirth = { "Unicorn", "TailUnicorn" },
	Deal = { "Penguin", "TailFox" },
	Trade = { "Penguin", "TailFox" },
	Lab = { "Octopus", "TailFox" },
	Admin = { "Gorilla", "TailLion" },
	Second = { "TRex", "TailDino" },
}
local HIDE, PEEK, LEAN = 40, -66, 66

function Modal.new(name: string, title: string, icon: string, w: number, h: number, bare: boolean?, mini: boolean?, dock: boolean?): Panel
	local rest = if dock then UDim2.new(1, -30, 1, if Kit.Phone then -64 else -84) else UDim2.new(0.5, 0, 0.5, REST)
	local root = Kit.group(name, if dock then Vector2.new(1, 1) else Vector2.new(0.5, 0.5), rest, w, h, "Panel", Kit.Top)
	root.ZIndex = 20
	root.Visible = false
	root.Active = true
	local guest = GUESTS[name] or GUESTS.Trade
	local head = Kit.icon(root, guest[1] .. ":N", 216, UDim2.new(0.64, 0, 0, HIDE), nil, 1)
	head.Name = "Guest"
	local tail = Kit.new("Frame", { Name = "Tail", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 14, 1, -150), Size = UDim2.fromOffset(170, 340), ZIndex = 1, Parent = root })
	Kit.icon(tail, guest[2], 170, UDim2.fromScale(0, 0.5), Vector2.zero, 1)
	head.Visible, tail.Visible = not mini, not mini
	local sheet = Kit.card(root, Theme.Sheet, 24, if mini then 5 else 6, { Name = "Sheet", Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	Kit.round(Kit.studs(sheet, 40, 0.86, 1), 24)
	local badge = Kit.icon(root, icon, if mini then 92 else 132, if mini then UDim2.fromOffset(26, 12) else UDim2.fromOffset(34, 14), nil, 8)
	badge.Rotation = -8
	local label = Kit.text(root, { Text = title, Size = if mini then 56 else 84, X = Enum.TextXAlignment.Left, At = if mini then UDim2.fromOffset(76, -34) else UDim2.fromOffset(106, -50), Box = UDim2.fromOffset(if mini then w - 160 else w - 420, if mini then 64 else 96), Z = 7, Name = "Title" })
	local body = Kit.new("Frame", { Name = "Body", Position = if mini then UDim2.fromOffset(20, 44) else UDim2.fromOffset(28, 64), Size = if mini then UDim2.new(1, -40, 1, -62) else UDim2.new(1, -56, 1, -92), ZIndex = 4, Parent = root })
	local panel: any
	if not bare then
		Kit.button(root, { W = if mini then 84 else 104, H = if mini then 84 else 104, Paint = "Red", Text = "X", TextSize = if mini then 64 else 84, At = if mini then UDim2.new(1, 22, 0, -30) else UDim2.new(1, 30, 0, -34), Anchor = Vector2.new(1, 0), Lip = 8, Name = "Close", Z = 9, Line = 6, Quiet = true, Plain = true }, function()
			panel.Close()
		end)
	end
	local badgeAt, labelAt = badge.Position, label.Position
	local function edge(): number
	local ok, x = pcall(function()
		return GuiService.TopbarInset.Min.X
	end)
	return if ok then x else 0
end

local function clear()
		local scale = Kit.size("Panel")
		local view = (Workspace.CurrentCamera :: Camera).ViewportSize
		local left = (view.X - w * scale) / 2
		local high = (view.Y - h * scale) / 2 + (REST - 60 * scale)
		local bar = math.max(BAR.X, edge())
		local push = if Kit.Phone and not mini and high < BAR.Y then math.max(0, (bar - left) / scale + 40) else 0
		badge.Position, label.Position = badgeAt + UDim2.fromOffset(push, 0), labelAt + UDim2.fromOffset(push, 0)
	end
	local clock = 0
	local made: any = {
		Root = root,
		Body = body,
		Shown = false,
		Title = function(text: string)
			label.Text = text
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
			blur.Enabled = not mini
			blur.Size = if mini then 0 else blur.Size
			if not mini then
				Kit.tween(blur, 0.2, { Size = 14 })
			end
			Kit.tween(shade, 0.2, { BackgroundTransparency = if mini then 0.86 else dark })
			clear()
			panel.Root.Position = rest - UDim2.fromOffset(0, if dock then -60 else 50)
			Kit.tween(root, 0.28, { Position = rest }, Enum.EasingStyle.Back)
			Kit.pop(root, 0.72, 0.28)
			head.Position = UDim2.new(0.64, 0, 0, HIDE)
			task.delay(0.2, function()
				Kit.tween(head, 0.34, { Position = UDim2.new(0.64, 0, 0, PEEK) }, Enum.EasingStyle.Back)
			end)
			Audio.play("Open")
			if Input.Kind == "Pad" and panel.First then
				GuiService.SelectedObject = panel.First
			end
			tell(true)
			local mine = opened
			task.spawn(function()
				while panel.Shown and opened == mine do
					clock += task.wait()
					local fast = clock % 5 < 1.1
					tail.Rotation = LEAN + math.sin(clock * (if fast then 15 else 2.6)) * (if fast then 13 else 9)
					head.Rotation = math.sin(clock * 1.7) * 4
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
				Guard.run(name, after)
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
	local label = Kit.text(panel.Root, { Text = "0", Size = 62, Color = Theme.Gold, X = Enum.TextXAlignment.Right, At = UDim2.new(1, -92, 0, -37), Anchor = Vector2.new(1, 0), Box = UDim2.fromOffset(0, 74), Z = 7, Name = "Purse" })
	label.AutomaticSize = Enum.AutomaticSize.X
	Kit.icon(label, "Coin", 84, UDim2.new(0, -46, 0.5, 0), nil, 7)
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

local lost = 0
function Modal.mend(dt: number)
	local panel = Modal.Current
	if panel then
		local scale = panel.Root:FindFirstChildOfClass("UIScale")
		local seen = panel.Shown and panel.Root.Visible and Kit.Top.Enabled and scale ~= nil and scale.Scale > 0.1
		lost = if seen then 0 else lost + dt
		if lost < 0.8 then
			return
		end
		Guard.note("Tidy", "Lost panel " .. panel.Root.Name)
		lost = 0
		panel.Shown = false
		panel.Root.Visible = false
		Modal.Current = nil
		tell(false)
	end
	if shade.Visible or blur.Enabled then
		if not panel then
			Guard.note("Tidy", "Shade")
		end
		shade.Visible, shade.BackgroundTransparency = false, 1
		blur.Size, blur.Enabled = 0, false
	end
end

shade.Activated:Connect(function()
	local panel = Modal.Current
	if panel and not panel.Hold then
		Modal.shut()
	end
end)

return Modal
