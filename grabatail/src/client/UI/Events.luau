--!strict
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Intro = require(Shared.Intro)
local Season = require(Shared.Season)
local Stampede = require(Shared.Stampede)
local Util = require(Shared.Util)
local Store = require(script.Parent.Parent.Store)
local Banner = require(script.Parent.Banner)
local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

export type Now = { On: boolean, Dim: boolean?, Left: number, Color: string?, Icon: string?, Text: string?, Calm: boolean?, Card: Banner.Row? }
type Event = { Root: Frame, Icon: ImageLabel, Glow: ImageLabel, Time: TextLabel, Read: (number) -> Now?, State: Now?, Was: boolean, Face: string, Key: string }

local Events = { Place = "", Held = nil :: (() -> number?)? }
local WIDE, SLOT, SOON = 112, 134, 25
local list: { Event } = {}
local touch = UserInputService.TouchEnabled

local shelf = Kit.group("Events", Vector2.new(1, 1), UDim2.fromScale(1, 1), 10, WIDE)
shelf.Visible = false
Events.Shelf = shelf

function Events.clock(left: number): string
	if left >= 86400 then
		return math.ceil(left / 86400) .. "d"
	elseif left >= 3600 then
		return math.ceil(left / 3600) .. "h"
	end
	return string.format("%d:%02d", left // 60, math.floor(left % 60))
end

function Events.key(kind: number?, name: string?): string
	return if name == "Nap" then "Nap" elseif kind and not Stampede.rides(kind) then "Shop" else "Events"
end

function Events.add(name: string, icon: string, read: (number) -> Now?, tap: ((Now) -> ())?, sign: string?)
	local root = Kit.new("Frame", { Name = name, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(SLOT, WIDE), Visible = false, Parent = shelf })
	local glow = Kit.art(root, "Glow", WIDE * 1.7, UDim2.fromScale(0.5, 0.42), Theme.White, 0.4, 1)
	glow.Visible = false
	local art = Kit.icon(root, icon, WIDE, UDim2.fromScale(0.5, 0.4), nil, 3)
	if sign then
		Kit.icon(root, sign, WIDE * 0.5, UDim2.fromScale(0.82, 0.14), nil, 4)
	end
	local clock = Kit.text(root, { Text = "", Size = 42, At = UDim2.new(0, 0, 1, -44), Box = UDim2.new(1, 0, 0, 44), Z = 5, Name = "Time" })
	local event: Event = { Root = root, Icon = art, Glow = glow, Time = clock, Read = read, State = nil, Was = false, Face = icon, Key = Events.key(tonumber(string.match(name, "^Wild(%d+)$")), name) }
	local press = Kit.new("TextButton", { Name = "Press", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 8, Parent = root })
	press.Activated:Connect(function()
		local state = event.State
		if not state then
			return
		end
		Kit.pop(root, 0.8, 0.3)
		if tap then
			tap(state)
		elseif state.Card then
			Banner.show(state.Card)
		end
	end)
	table.insert(list, event)
end

local function corner(): UDim2
	if Events.Place == "Ride" then
		return UDim2.new(1, -(if touch then 318 else 244) * Kit.size("Hud"), 1, -8)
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
		local state = if Intro.on(Store.Profile, event.Key) then event.Read(now) else nil
		local open = state ~= nil and ((state.On and not state.Calm) or Events.Place == "Hub")
		event.State = state
		event.Root.Visible = open
		if open and state then
			local lit = state.On and not state.Calm and not state.Dim
			event.Root.Position = UDim2.new(1, -x, 1, 0)
			x += SLOT
			event.Time.Text = state.Text or Events.clock(state.Left)
			event.Time.TextColor3 = if state.On and not state.Dim then Util.hex(state.Color or "8dff3a") else Theme.White
			local face = state.Icon or event.Face
			if face ~= event.Face then
				event.Face = face
				Icons.set(event.Icon, face)
				Kit.pop(event.Root, 0.5)
			end
			if state.On ~= event.Was then
				event.Was = state.On
				Kit.pop(event.Root, 0.5)
			end
			event.Glow.Visible = lit
			event.Glow.ImageColor3 = event.Time.TextColor3
			event.Icon.Rotation = if lit and not GuiService.ReducedMotionEnabled then math.sin(os.clock() * 14) * 7 else 0
		end
	end
end

local function next(kind: number): boolean
	return Events.Place == "Ride" and Stampede.rides(kind) and Events.Held ~= nil and not Stampede.has(Events.Held(), kind)
end

local told: { [number]: number } = {}
local came = os.clock()
for index, kind in Stampede.Kinds do
	Events.add("Wild" .. index, kind.Icon, function(now)
		local live = Stampede.find(now, index)
		if not live or (not Stampede.rides(index) and Events.Place == "Ride") or (index == Stampede.Jar and (not Workspace:GetAttribute("JarId") or Workspace:GetAttribute("JarLaunch"))) then
			return nil
		end
		local later = next(index)
		local card: Banner.Row = { Line = if later then "From your next ride" else "Happening now!", Title = kind.Name, Icon = kind.Icon, Color = kind.Color, Tag = kind.Line, Sound = "Bell", Rank = 1e12, Key = Events.key(index) }
		if (told[index] or 0) < live.Id and Events.Place ~= "" then
			told[index] = live.Id
			if live.Left > 20 or os.clock() - came > 60 then
				if Events.Place == "Ride" and Intro.on(Store.Profile, Events.key(index)) then
					if not later then
						Hud.word(kind.Name .. "! " .. kind.Line, kind.Color, 3, 2.2)
					elseif live.Left > SOON then
						Hud.word("Next ride: " .. kind.Line, kind.Color, 3, 2.2)
					end
				else
					Banner.show(card)
				end
			end
		end
		return { On = true, Dim = later, Left = live.Left, Color = kind.Color, Icon = kind.Icon, Card = card }
	end)
end

Events.add("Season", "Reindeer:N", function(now)
	local season = Season.on(now)
	if not season then
		return nil
	end
	local left = season.Till - now
	return { On = true, Calm = true, Left = left, Color = "ffffff", Card = { Line = "Only for " .. Events.clock(left), Title = Animals.title(season.Animal, 1), Icon = Icons.animal(season.Animal, 1), Color = "3aa8ff", Tag = "Limited pet", Rank = 1e12 } }
end)

return Events
