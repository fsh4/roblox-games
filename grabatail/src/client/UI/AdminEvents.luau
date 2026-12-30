--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Stampede = require(Shared.Stampede)
local Util = require(Shared.Util)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

type Tools = {
	act: (string, ...any) -> (),
	push: (Instance, string, string, number, number, number, () -> (), number?) -> Kit.Button,
	choice: (Instance, { { any } }, number, number, number, string, (any) -> (), any, number?, number?) -> (any) -> (),
}
type Tile = { Card: Frame, State: TextLabel, Dot: Frame }

local AdminEvents = {}
local WIDE, HIGH, GAP = 270, 206, 13
local tiles: { Tile } = {}

local function clock(left: number): string
	return string.format("%d:%02d", left // 60, math.floor(left % 60))
end

local function name(kind: Stampede.Kind): string
	return (string.gsub(kind.Name, " Stampede$", ""))
end

local function odds(index: number): string
	local kind = Stampede.Kinds[index]
	local lane = Stampede.Lanes[kind.Lane]
	if not lane then
		return if index == Stampede.Jar then "Admin only" else "Saturday or admin"
	end
	local sum = 0
	for _, other in Stampede.Kinds do
		sum += if other.Lane == kind.Lane then other.Rate else 0
	end
	return string.format("%d%% every %d min", math.floor(kind.Rate / sum * 100 + 0.5), lane.Every // 60)
end

function AdminEvents.build(page: Frame, tools: Tools)
	local span, wide = 120, true
	Kit.text(page, { Text = "Time", Size = 40, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(6, 2), Box = UDim2.fromOffset(110, 64) })
	tools.choice(page, { { 60, "1m" }, { 120, "2m" }, { 300, "5m" }, { 600, "10m" }, { 1800, "30m" } }, 116, 0, 104, "Blue", function(value)
		span = value
	end, 120, 5, 64)
	tools.choice(page, { { true, "All servers" }, { false, "This server" } }, 838, 0, 280, "Purple", function(value)
		wide = value
	end, true, 2, 64)
	for index, kind in Stampede.Kinds do
		local spot = Kit.new("TextButton", {
			Name = "Tile" .. index, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, ZIndex = 4, Parent = page,
			Position = UDim2.fromOffset(4 + (index - 1) % 5 * (WIDE + GAP), 82 + (index - 1) // 5 * (HIGH + GAP)), Size = UDim2.fromOffset(WIDE, HIGH),
		})
		local card = Kit.card(spot, Theme.Empty, 20, 5, { Name = "Card", Size = UDim2.fromScale(1, 1), ZIndex = 4 })
		local dot = Kit.card(card, Util.hex(kind.Color), 14, 0, { Name = "Tint", Size = UDim2.new(1, -16, 0, 112), Position = UDim2.fromOffset(8, 8), BackgroundTransparency = 0.45, ZIndex = 5 })
		Kit.icon(card, kind.Icon, 124, UDim2.new(0.5, 0, 0, 62), nil, 6)
		Kit.text(card, { Text = name(kind), Size = 38, At = UDim2.fromOffset(4, 118), Box = UDim2.new(1, -8, 0, 44), Z = 6 })
		local state = Kit.text(card, { Text = "", Size = 27, At = UDim2.fromOffset(4, 160), Box = UDim2.new(1, -8, 0, 36), Z = 6 })
		tiles[index] = { Card = card, State = state, Dot = dot }
		spot.Activated:Connect(function()
			Kit.pop(card, 0.94, 0.2)
			if Stampede.find(Workspace:GetServerTimeNow(), index) then
				tools.act("EventStop", index, wide)
			else
				tools.act("Event", index, span, wide)
			end
		end)
	end
	local x, y = 4 + 4 * (WIDE + GAP), 82 + HIGH + GAP
	tools.push(page, "No events 15m", "Red", x, y, WIDE, function()
		tools.act("Quiet", wide)
	end, 96)
	tools.push(page, "Normal again", "Lime", x, y + 108, WIDE, function()
		tools.act("Clear", wide)
	end, 96)
	local low = y + HIGH + 20
	local message = Kit.input(page, "Message", "Message to this server", 676, 84, UDim2.fromOffset(6, low), 40)
	tools.push(page, "Send", "Lime", 696, low, 146, function()
		if #message.Text > 0 then
			tools.act("Say", string.sub(message.Text, 1, 160))
			message.Text = ""
		end
	end, 84)
	tools.push(page, "Free animals", "Teal", 854, low, WIDE, function()
		tools.act("Release")
	end, 84)
	tools.push(page, "Sleeping animal", "Blue", x, low, WIDE, function()
		tools.act("Nap")
	end, 84)
	task.spawn(function()
		while true do
			task.wait(0.25)
			if page.Visible then
				AdminEvents.step()
			end
		end
	end)
	AdminEvents.step()
end

function AdminEvents.step()
	local now = Workspace:GetServerTimeNow()
	local coming: { [number]: number } = {}
	for lane in Stampede.Lanes do
		local kind, wait = Stampede.next(now, lane)
		coming[kind] = wait
	end
	for index, tile in tiles do
		local live = Stampede.find(now, index)
		tile.Card.BackgroundColor3 = if live then Theme.Cash else Theme.Empty
		tile.Dot.BackgroundTransparency = if live then 0 else 0.45
		tile.State.Text = if live then "ON " .. clock(live.Left) .. "  tap to stop" elseif coming[index] then "Next in " .. clock(coming[index]) else odds(index)
		tile.State.TextColor3 = if live or coming[index] then Theme.White else Theme.Soft
	end
end

return AdminEvents
