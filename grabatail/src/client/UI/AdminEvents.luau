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
local WIDE, HIGH, GAP = 266, 188, 13
local TOP, ROW = 78, 84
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
	local field = Kit.scroll(page, { Name = "Tiles", Position = UDim2.fromOffset(0, TOP), Size = UDim2.new(1, 0, 1, -TOP - 2 * (ROW + GAP) - 6), ScrollBarThickness = 14 })
	Kit.pad(field, 6, 6, 14, 10)
	for index, kind in Stampede.Kinds do
		local spot = Kit.new("TextButton", {
			Name = "Tile" .. index, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, ZIndex = 4, Parent = field,
			Position = UDim2.fromOffset((index - 1) % 5 * (WIDE + GAP), (index - 1) // 5 * (HIGH + GAP)), Size = UDim2.fromOffset(WIDE, HIGH),
		})
		local card = Kit.card(spot, Theme.Empty, 20, 5, { Name = "Card", Size = UDim2.fromScale(1, 1), ZIndex = 4 })
		local dot = Kit.card(card, Util.hex(kind.Color), 14, 0, { Name = "Tint", Size = UDim2.new(1, -16, 0, 98), Position = UDim2.fromOffset(8, 8), BackgroundTransparency = 0.45, ZIndex = 5 })
		Kit.icon(card, kind.Icon, 110, UDim2.new(0.5, 0, 0, 55), nil, 6)
		Kit.text(card, { Text = name(kind), Size = 38, At = UDim2.fromOffset(4, 104), Box = UDim2.new(1, -8, 0, 44), Z = 6 })
		local state = Kit.text(card, { Text = "", Size = 27, At = UDim2.fromOffset(4, 145), Box = UDim2.new(1, -8, 0, 36), Z = 6 })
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
	local foot = Kit.new("Frame", { Name = "Foot", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, 0), Size = UDim2.new(1, -20, 0, 2 * ROW + GAP), ZIndex = 5, Parent = page })
	local wing = 337
	for index, row in {
		{ "No events 15m", "Red", "Quiet" }, { "Normal again", "Lime", "Clear" }, { "Free animals", "Teal", "Release" }, { "Sleeping animal", "Blue", "Nap" },
	} do
		tools.push(foot, row[1], row[2], (index - 1) * (wing + GAP), 0, wing, function()
			if index <= 2 then
				tools.act(row[3], wide)
			else
				tools.act(row[3])
			end
		end, ROW)
	end
	local message = Kit.input(foot, "Message", "Message to this server", 1130, ROW - 4, UDim2.fromOffset(0, ROW + GAP), 40)
	tools.push(foot, "Send", "Lime", 1143, ROW + GAP, 244, function()
		if #message.Text > 0 then
			tools.act("Say", string.sub(message.Text, 1, 160))
			message.Text = ""
		end
	end, ROW)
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
