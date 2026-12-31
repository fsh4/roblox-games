--!strict
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Layout = require(Shared.Pens)
local Audio = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)
local GymBar = require(script.Parent.GymBar)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

type Game = { Score: number, Over: boolean, Tap: () -> (), Step: (number) -> () }
type App = { Key: string, Name: string, Icon: string, Unit: string, new: (Frame, number, number, { string }) -> Game }

local Phone = { On = false }
local APPS: { App } = { require(script.Parent.Games.TailHop), require(script.Parent.Games.PetStack) }
local W, H, EDGE, TOP, FOOT = 540, 850, 20, 74, 84
local WIDE, HIGH = W - EDGE * 2, H - TOP - FOOT
local FROM, STILL, MOST = 3, 0.6, 1 / 20

local open = Kit.group("Games", Vector2.new(0, 1), UDim2.new(0.5, 236, 1, -44), 250, 104)
open.Visible = false
local home = Kit.group("Phone", Vector2.new(0.5, 0.5), UDim2.fromScale(0.755, 0.47), W, H)
home.ZIndex = 6
home.Visible = false

local case = Kit.card(home, Theme.White, 46, 6, { Name = "Case", Size = UDim2.fromScale(1, 1), Active = true, ZIndex = 1 })
Kit.fade(case, Theme.Paint.Pink.Top, Theme.Paint.Pink.Face)
Kit.round(Kit.studs(case, 44, 0.82, 1), 46)
local title = Kit.text(case, { Text = "", Size = 46, At = UDim2.fromOffset(26, 8), Box = UDim2.fromOffset(300, 60), X = Enum.TextXAlignment.Left, Z = 4 })
local best = Kit.text(case, { Text = "", Size = 36, Color = Theme.Gold, At = UDim2.fromOffset(200, 8), Box = UDim2.fromOffset(222, 60), X = Enum.TextXAlignment.Right, Z = 4 })
local window = Kit.card(case, Theme.White, 22, 5, { Name = "Window", Position = UDim2.fromOffset(EDGE, TOP), Size = UDim2.fromOffset(WIDE, HIGH), ClipsDescendants = true, ZIndex = 2 })

local app: App?
local live: Game?
local score: TextLabel?
local ended = 0
local record: { [string]: number } = {}
local pick: () -> ()
local menu: () -> ()

local function pets(): { string }
	local rows: { any } = Layout.known(Store.Profile.Pets)
	table.sort(rows, function(a: any, b: any): boolean
		return Catch.income(a) > Catch.income(b)
	end)
	local out = {}
	for index = 1, math.min(#rows, 8) do
		out[index] = Icons.animal(rows[index].Name, rows[index].Variant)
	end
	for _, name in { "Pig", "Cow", "Zebra", "Lion" } do
		if #out < 4 then
			table.insert(out, Icons.animal(name, 1))
		end
	end
	return out
end

local function clean()
	live, score = nil, nil
	Kit.clear(window)
	for _, item in window:GetChildren() do
		if item:IsA("UIGradient") then
			item:Destroy()
		end
	end
end

local function begin(which: App)
	clean()
	app = which
	title.Text = which.Name
	best.Text = if record[which.Key] then "Best " .. record[which.Key] .. which.Unit else ""
	live = which.new(window, WIDE, HIGH, pets())
	score = Kit.text(window, { Text = "0", Size = 96, At = UDim2.fromOffset(0, 14), Box = UDim2.new(1, 0, 0, 100), Z = 9 })
	Kit.text(window, { Text = "Tap!", Size = 60, At = UDim2.new(0, 0, 1, -84), Box = UDim2.new(1, 0, 0, 64), Z = 9, Name = "Hint" })
	local pad = Kit.new("TextButton", { Name = "Pad", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = window })
	pad.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Phone.tap()
		end
	end)
	GuiService.SelectedObject = nil
	ContextActionService:BindActionAtPriority("PhoneTap", function(_, state)
		if state == Enum.UserInputState.Begin then
			Phone.tap()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
end

function Phone.tap()
	local now = live
	if not Phone.On or not now then
		return
	elseif not now.Over then
		local hint = window:FindFirstChild("Hint")
		if hint then
			hint:Destroy()
		end
		now.Tap()
	elseif os.clock() - ended > STILL and app then
		begin(app)
	end
end

local function over(now: Game, which: App)
	ended = os.clock()
	local old = record[which.Key] or 0
	record[which.Key] = math.max(old, now.Score)
	best.Text = "Best " .. record[which.Key] .. which.Unit
	local sheet = Kit.card(window, Theme.Sheet, 24, 6, { Name = "Over", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(390, 250), ZIndex = 9 })
	Kit.text(sheet, { Text = if now.Score > old and old > 0 then "New best!" else "Nice try!", Size = 58, Color = if now.Score > old and old > 0 then Theme.Gold else Theme.White, At = UDim2.fromOffset(0, 14), Box = UDim2.new(1, 0, 0, 64), Z = 9 })
	Kit.text(sheet, { Text = now.Score .. which.Unit, Size = 84, At = UDim2.fromOffset(0, 78), Box = UDim2.new(1, 0, 0, 90), Z = 9 })
	Kit.text(sheet, { Text = "Tap to play again", Size = 40, Color = Theme.Cash, At = UDim2.fromOffset(0, 178), Box = UDim2.new(1, 0, 0, 50), Z = 9 })
	Kit.pop(sheet, 0.6, 0.3)
end

menu = function()
	ContextActionService:UnbindAction("PhoneTap")
	clean()
	app = nil
	title.Text, best.Text = "Games", ""
	Kit.fade(window, Color3.fromHex("5b4bd6"), Color3.fromHex("a77bff"))
	for index, line in { "You keep training", "while you play" } do
		Kit.text(window, { Text = line, Size = 42, At = UDim2.fromOffset(0, 20 + (index - 1) * 50), Box = UDim2.new(1, 0, 0, 50), Z = 4 })
	end
	for index, item in APPS do
		local button = Kit.button(window, { W = 420, H = 220, Paint = if index == 1 then "Lime" else "Orange", Text = item.Name, TextSize = 48, TextAt = UDim2.fromOffset(196, 34), TextBox = UDim2.fromOffset(214, 70), Icon = item.Icon, IconSize = 184, IconAt = UDim2.fromOffset(106, 102), At = UDim2.fromOffset((WIDE - 420) / 2, 152 + (index - 1) * 252), Name = item.Key, Z = 4 }, function()
			begin(item)
		end)
		Kit.text(button.Root, { Text = if record[item.Key] then "Best " .. record[item.Key] .. item.Unit else "Play", Size = 40, Color = Theme.Gold, At = UDim2.fromOffset(196, 112), Box = UDim2.fromOffset(214, 54), Z = 7 })
		if index == 1 and UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then
			GuiService.SelectedObject = button.Root
		end
	end
end

function Phone.show(on: boolean)
	if on == Phone.On then
		return
	end
	Phone.On = on
	home.Visible = on
	open.Visible = not on
	GymBar.lean(on)
	if on then
		menu()
		Kit.pop(home, 0.7, 0.28)
		Audio.play("Open")
	else
		ContextActionService:UnbindAction("PhoneTap")
		clean()
		app = nil
		Audio.play("Close")
	end
end

pick = function()
	Phone.show(not Phone.On)
end

local offered = false
function Phone.offer(on: boolean)
	on = on and Store.Profile.Runs >= FROM
	if on == offered then
		return
	end
	offered = on
	open.Visible = on
	open.Position = UDim2.new(0.5, 236 * Kit.size("Hud"), 1, -40 - 14 * Kit.size("Hud"))
	if on then
		Kit.pop(open, 0.6)
		ContextActionService:BindAction("PhoneOpen", function(_, state)
			if state == Enum.UserInputState.Begin then
				pick()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.KeyCode.G, Enum.KeyCode.ButtonY)
	else
		ContextActionService:UnbindAction("PhoneOpen")
		Phone.show(false)
		open.Visible = false
	end
end

function Phone.step(dt: number)
	local now, which = live, app
	if not Phone.On or not now or not which then
		return
	end
	local before = now.Over
	now.Step(math.min(dt, MOST))
	if score and score.Text ~= tostring(now.Score) then
		score.Text = tostring(now.Score)
	end
	if now.Over and not before then
		over(now, which)
	end
end

function Phone.busy(): boolean
	return Phone.On and live ~= nil
end

Kit.button(open, { W = 230, H = 104, Paint = "Purple", Text = "Games", TextSize = 44, Icon = "Games", IconSize = 92, IconAt = UDim2.fromOffset(48, 46), TextAt = UDim2.fromOffset(84, -1), TextBox = UDim2.new(1, -94, 1, 0), Name = "Open" }, function()
	pick()
end)
Kit.button(case, { W = 72, H = 60, Paint = "Red", Icon = "Cross", IconSize = 48, At = UDim2.new(1, -90, 0, 8), Name = "Close", Z = 6 }, function()
	Phone.show(false)
end)
Kit.button(case, { W = 170, H = 60, Paint = "Dark", Icon = "Home", IconSize = 50, At = UDim2.new(0.5, -85, 1, -72), Name = "Home", Z = 6 }, function()
	menu()
end)

return Phone
