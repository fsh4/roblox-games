--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rarity = require(Shared.Rarity)
local Rules = require(Shared.Eggs)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Events = require(script.Parent.Events)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Shine = require(script.Parent.Shine)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Eggs = {}
Eggs.Can = nil :: (() -> boolean)?
local panel = Modal.new("Eggs", "Egg Nest", "EggGolden", 1240, 640)
local row = Kit.new("Frame", { Name = "Row", Size = UDim2.new(1, 0, 0, 330), ZIndex = 4, Parent = panel.Body })
Kit.row(row, 11, true, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
local night = Kit.card(panel.Body, Theme.White, 24, 6, { Name = "Dream", Size = UDim2.new(1, -8, 0, 164), Position = UDim2.new(0, 4, 1, -166), ZIndex = 4 })
Kit.fade(night, Util.hex("6d5bff"), Util.hex("2b2b86"))
Kit.icon(night, "EggDream", 176, UDim2.new(0, 104, 0.5, -8), nil, 6)
Kit.text(night, { Text = "Dream Egg", Size = 58, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(210, 14), Box = UDim2.fromOffset(520, 62), Z = 6 })
local tale = Kit.text(night, { Text = "", Size = 40, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(210, 82), Box = UDim2.fromOffset(620, 48), Z = 6 })
Kit.text(panel.Body, { Text = "Keep playing and they hatch. New eggs every day!", Size = 40, Color = Theme.Gold, At = UDim2.fromOffset(0, 334), Box = UDim2.new(1, 0, 0, 46), Z = 5, Name = "Note" })
local live: TextLabel?
local asked = 0

local function now(): number
	return Workspace:GetServerTimeNow()
end

function Eggs.left(): number?
	local state = Store.Profile and Store.Profile.Egg
	return if state and state.Key then math.max(0, state.Ready - now()) else nil
end

function Eggs.dream(): number?
	local state = Store.Profile and Store.Profile.Egg
	return if state and state.Dream > 0 then math.max(0, state.Dream - now()) else nil
end

function Eggs.due(): string?
	if Eggs.dream() == 0 then
		return "EggDream"
	end
	return if Eggs.left() == 0 then Store.Profile.Egg.Key else nil
end

function Eggs.hatch()
	local key = Eggs.due()
	if not key or os.clock() - asked < 1.2 or (Eggs.Can and not Eggs.Can()) then
		return
	end
	asked = os.clock()
	Modal.shut()
	Net.send("Hatch", key == "EggDream")
end

local wake = Kit.button(night, { W = 300, H = 104, Paint = "Grey", Text = "", TextSize = 54, At = UDim2.new(1, -28, 0.5, -4), Anchor = Vector2.new(1, 0.5), Name = "Wake" }, function()
	if Eggs.dream() == 0 then
		Eggs.hatch()
	else
		Audio.play("No")
		Toast.say("It hatches while you are away", true)
	end
end)

function Eggs.clock(left: number): string
	if left >= 3600 then
		return string.format("%dh %02dm", left // 3600, left % 3600 // 60)
	end
	return string.format("%d:%02d", left // 60, math.floor(left % 60))
end

local function promise(egg: Rules.Egg, best: number): (string, Color3)
	local low = #Rarity.List
	for _, info in Rules.pool(egg, best) do
		low = math.min(low, info.Rarity)
	end
	local rank = Rarity.List[low]
	return rank.Name .. "+", Util.hex(rank.Top)
end

local function fill()
	local profile = Store.Profile
	local state = profile.Egg
	Kit.clear(row)
	live = nil
	local best = Worlds.at(profile.Best)
	for index, egg in Rules.List do
		local past, on = index < state.Step, index == state.Step
		local look = Theme.Paint[if on then "Lime" elseif past then "Grey" else "Purple"]
		local card = Kit.card(row, Theme.White, 20, 5, { Name = egg.Key, Size = UDim2.fromOffset(156, if on then 322 else 290), LayoutOrder = index, ZIndex = 4 })
		Kit.fade(card, look.Top, look.Face)
		if on then
			Kit.round(Kit.studs(card, 40, 0.72, 4), 20)
			Shine.spin(Kit.art(card, "Rays", 230, UDim2.new(0.5, 0, 0, 134), Theme.White, 0.45, 4), index)
		end
		local head = Kit.text(card, { Text = egg.At // 60 .. " min", Size = 42, At = UDim2.fromOffset(0, 8), Box = UDim2.new(1, 0, 0, 46), Z = 6 })
		if on then
			live = head
			local press = Kit.new("TextButton", { Name = "Press", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = card })
			press.Activated:Connect(Eggs.hatch)
		end
		local art = Kit.icon(card, egg.Key, 150, UDim2.new(0.5, 0, 0, 132), nil, 5)
		art.ImageTransparency = if past then 0.55 else 0
		if past then
			Kit.icon(card, "Check", 96, UDim2.new(0.5, 0, 0, 132), nil, 6)
		end
		local text, color = promise(egg, profile.Best)
		Kit.text(card, { Text = text, Size = math.min(34, 205 / #text), Color = color, At = UDim2.new(0, 0, 1, -88), Box = UDim2.new(1, 0, 0, 38), Z = 6 })
		local place = Worlds.List[math.min(best + egg.Ahead, #Worlds.List)].Show
		Kit.text(card, { Text = place, Size = math.min(32, 270 / #place), Color = if egg.Ahead > 0 then Theme.Gold else Theme.White, At = UDim2.new(0, 0, 1, -50), Box = UDim2.new(1, 0, 0, 34), Z = 6 })
	end
	local dream = Eggs.dream()
	local place = Worlds.List[math.min(best + 1, #Worlds.List)].Show
	tale.Text = promise(Rules.Dream, profile.Best) .. " pet from " .. place
	wake.Say(if not dream then "Locked" elseif dream == 0 then "Hatch!" else Eggs.clock(dream))
	wake.Paint(if dream == 0 then "Lime" else "Grey")
end

local function tick()
	local left = Eggs.left()
	if live and left then
		live.Text = if left <= 0 then "Hatch!" else Eggs.clock(left)
		live.TextColor3 = if left <= 0 then Theme.Gold else Theme.White
	end
end

function Eggs.open()
	if not Store.Profile or not Store.Profile.Egg then
		return
	end
	fill()
	tick()
	panel.Open()
	Kit.cascade(row)
end

local function tap()
	if Eggs.due() then
		Eggs.hatch()
	else
		Eggs.open()
	end
end

Events.add("Egg", "EggSpotty", function()
	local left = Eggs.left()
	if not left or Store.Profile.Runs < 1 then
		return nil
	end
	return { On = left == 0, Left = left, Icon = Store.Profile.Egg.Key, Line = "Your egg is ready!", Color = "ffe14a", Calm = Events.Place ~= "Hub", Text = if left == 0 then "Hatch!" else nil }
end, tap)
Events.add("Dream", "EggDream", function()
	local left = Eggs.dream()
	if not left then
		return nil
	end
	return { On = left == 0, Left = left, Line = "Your Dream Egg is ready!", Color = "b9a8ff", Calm = Events.Place ~= "Hub", Text = if left == 0 then "Hatch!" elseif left >= 3600 then math.ceil(left / 3600) .. "h" else nil }
end, tap)

function Eggs.start()
	task.spawn(function()
		while true do
			task.wait(1)
			if panel.Shown then
				tick()
				local dream = Eggs.dream()
				if dream and dream > 0 then
					wake.Say(Eggs.clock(dream))
				end
			end
		end
	end)
	Store.watch(function(_, keys)
		if panel.Shown and keys.Egg then
			fill()
			tick()
		end
	end)
end

return Eggs
