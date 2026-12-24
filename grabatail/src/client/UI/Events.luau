--!strict
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Season = require(Shared.Season)
local Stampede = require(Shared.Stampede)
local Util = require(Shared.Util)
local Spare = require(script.Parent.Parent.Spare)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Icons = require(script.Parent.Icons)
local Theme = require(script.Parent.Theme)

export type Now = { On: boolean, Left: number, Line: string?, Color: string?, Sign: string?, Text: string?, Calm: boolean?, Icon: string? }
type Event = { Root: Frame, Icon: ImageLabel, Sign: ImageLabel, Time: TextLabel, Line: TextLabel, Read: (number) -> Now?, Was: boolean, Since: number, Shown: string, Face: string }

local Events = { Place = "" }
local WIDE, GAP, TELL = 112, 10, 7
local list: { Event } = {}
local touch = UserInputService.TouchEnabled

local shelf = Kit.group("Events", Vector2.new(1, 1), UDim2.fromScale(1, 1), 10, WIDE)
shelf.Visible = false
Events.Shelf = shelf

function Events.add(name: string, icon: string, read: (number) -> Now?, tap: (() -> ())?)
	local root = Kit.new("Frame", { Name = name, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(WIDE, WIDE), Visible = false, Parent = shelf })
	local art = Kit.icon(root, icon, WIDE, UDim2.fromScale(0.5, 0.44))
	local sign = Kit.icon(root, icon, WIDE * 0.5, UDim2.fromScale(0.86, 0.2), nil, 4)
	sign.Visible = false
	local clock = Kit.text(root, { Text = "", Size = 42, At = UDim2.new(0, -30, 1, -44), Box = UDim2.new(1, 60, 0, 44), Z = 5, Name = "Time" })
	local line = Kit.text(root, { Text = "", Size = 36, X = Enum.TextXAlignment.Right, At = UDim2.new(0, -412, 0.5, -20), Box = UDim2.fromOffset(400, 40), Z = 5, Name = "Line" })
	line.Visible = false
	if tap then
		local press = Kit.new("TextButton", { Name = "Press", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1.1), ZIndex = 8, Parent = root })
		press.Activated:Connect(tap)
	end
	table.insert(list, { Root = root, Icon = art, Sign = sign, Time = clock, Line = line, Read = read, Was = false, Since = -TELL, Shown = "", Face = icon })
end

local function corner(): UDim2
	if Events.Place == "Ride" then
		return UDim2.new(1, -(if touch then 280 else 236) * Kit.size("Hud"), 1, -8)
	end
	if not touch then
		return UDim2.new(1, -10, 1, -4)
	end
	local view = (Workspace.CurrentCamera :: Camera).ViewportSize
	return if math.min(view.X, view.Y) <= 500 then UDim2.new(1, -102, 1, -2) else UDim2.new(1, -10, 1, -4)
end

function Events.show(place: string)
	if Events.Place ~= place then
		Events.Place = place
		Events.step(true)
	end
	shelf.Visible = place ~= ""
end

local shown = 0
function Events.step(all: boolean?)
	if not all and os.clock() - shown < 0.2 then
		return
	end
	shown = os.clock()
	shelf.Position = corner()
	local now = Workspace:GetServerTimeNow()
	local x = 0
	for _, event in list do
		local state = event.Read(now)
		local open = state ~= nil and ((state.On and not state.Calm) or Events.Place == "Hub")
		event.Root.Visible = open
		if open and state then
			event.Root.Position = UDim2.new(1, -x, 1, 0)
			x += WIDE + GAP
			event.Time.Text = state.Text or string.format("%d:%02d", state.Left // 60, math.floor(state.Left % 60))
			event.Time.TextColor3 = if state.On then Util.hex(state.Color or "8dff3a") else Theme.White
			if state.Icon and state.Icon ~= event.Face then
				event.Face = state.Icon
				Icons.set(event.Icon, state.Icon)
				event.Since = os.clock()
				Kit.pop(event.Root, 0.5)
			end
			if state.On ~= event.Was then
				event.Was = state.On
				event.Since = os.clock()
				Kit.pop(event.Root, 0.5)
			end
			event.Icon.Rotation = if state.On and not state.Calm and not GuiService.ReducedMotionEnabled then math.sin(os.clock() * 14) * 9 else 0
			local sign = if state.On then state.Sign or "" else ""
			if event.Shown ~= sign then
				event.Shown = sign
				event.Sign.Visible = sign ~= ""
				if sign ~= "" then
					Icons.set(event.Sign, sign)
				end
			end
			event.Line.Visible = state.On and Events.Place == "Hub" and os.clock() - event.Since < TELL
			if event.Line.Visible then
				event.Line.Text = state.Line or ""
				event.Line.TextColor3 = event.Time.TextColor3
			end
		end
	end
	local high = 0
	for _, event in list do
		if event.Root.Visible and event.Line.Visible then
			event.Line.Position = UDim2.new(0, WIDE + GAP - x - event.Root.Position.X.Offset - 412, 0.5, -20 - high)
			high += 44
		end
	end
end

Events.add("Stampede", "Bull", function(now)
	local on, left = Stampede.at(now)
	local kind = Stampede.Kinds[Stampede.kind(now)]
	return { On = on, Left = left, Line = kind.Line, Color = kind.Color, Sign = kind.Icon }
end)

Events.add("Season", "Reindeer:N", function(now)
	local season = Season.on(now)
	if not season then
		return nil
	end
	local left = season.Till - now
	return { On = false, Left = left, Text = if left > 86400 then math.ceil(left / 86400) .. " days" else nil }
end)

Events.add("Spare", "Chance", function()
	if not Store.Profile or not Store.Profile.Spare or Store.Profile.Runs < 1 then
		return nil
	end
	local have = Spare.count()
	return { On = have > 0, Calm = true, Left = Spare.left(), Color = "ff8fb8", Text = if have > 0 then "x" .. have else Spare.wait() }
end)

local function boost(kind: string): (number) -> Now?
	return function(now)
		local profile = Store.Profile
		local till = if profile and profile.Boost then profile.Boost[kind] or 0 else 0
		local line = if kind == "Luck" then "2x luck!" else "2x coins!"
		if kind == "Luck" and (Workspace:GetAttribute("LuckTill") :: any or 0) > now then
			till = Workspace:GetAttribute("LuckTill")
			line = (Workspace:GetAttribute("LuckTimes") :: any) .. "x server luck!"
		end
		return if till > now then { On = true, Left = till - now, Line = line, Color = "7dff2a" } else nil
	end
end
Events.add("Luck", "Clover", boost("Luck"))
Events.add("Coins", "Coins2", boost("Coins"))

return Events
