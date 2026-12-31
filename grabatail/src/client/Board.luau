--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Data = require(Shared.Data.World) :: any
local Perks = require(Shared.Perks)
local Util = require(Shared.Util)
local Week = require(Shared.Week)
local Net = require(script.Parent.Net)
local Store = require(script.Parent.Store)
local Signs = require(script.Parent.Signs)
local Icons = require(script.Parent.UI.Icons)
local Kit = require(script.Parent.UI.Kit)
local TextLock = require(script.Parent.UI.TextLock)
local Theme = require(script.Parent.UI.Theme)

local Board = {}
local ROWS = 8
local PX = 34
type Line = { Back: Frame, Rank: TextLabel, Who: TextLabel, Value: TextLabel }
local me = Players.LocalPlayer
type Face = { Lines: { Line }, Left: TextLabel?, Last: TextLabel? }
local faces: { [string]: { Face } } = {}
local MEDAL = { "ffc928", "cfd8ea", "e8935a" }

local kinds = {
	{ Key = "Week", Prop = "LedgerBest", Title = "Farthest This Week", Icon = "Road", Show = function(value: number): string
		return Util.comma(value) .. " m"
	end },
	{ Key = "Luck", Prop = "LedgerLuck", Title = "Luckiest Catch", Icon = "Clover", Show = function(value: number): string
		return "1 in " .. Util.short(value)
	end },
	{ Key = "Pen", Prop = "LedgerPen", Title = "Richest Pens", Icon = "Cash", Show = function(value: number): string
		return "$" .. Util.short(value) .. "/s"
	end },
}

local function label(parent: Instance, text: string, size: number, color: Color3, at: UDim2, box: UDim2, x: Enum.TextXAlignment): TextLabel
	local item = Kit.new("TextLabel", { Text = text, FontFace = Theme.Title, TextSize = size * 1.12, TextColor3 = color, TextXAlignment = x, TextTruncate = Enum.TextTruncate.AtEnd, Position = at, Size = box, ZIndex = 3, Parent = parent })
	Kit.new("UIStroke", { Color = Theme.Ink, Thickness = size * 0.12, LineJoinMode = Enum.LineJoinMode.Bevel, Parent = item })
	TextLock.keep(item)
	return item
end

local function face(at: CFrame, kind: any, scale: number, parent: Instance): Face
	local gui = Signs.screen(at, 19 * scale, 14.2 * scale, PX / scale, parent)
	local w = 19 * PX
	local head = Kit.new("Frame", { BackgroundColor3 = Theme.White, Size = UDim2.fromOffset(w, 82), Parent = gui })
	Kit.fade(head, Theme.Paint.Lime.Top, Theme.Paint.Lime.Face)
	Kit.studs(head, 40, 0.72, 1)
	local icon = Kit.new("ImageLabel", { Size = UDim2.fromOffset(92, 92), Position = UDim2.fromOffset(10, -5), ZIndex = 4, Parent = head })
	Icons.set(icon, kind.Icon)
	local weekly = kind.Key == "Week"
	label(head, kind.Title, if weekly then 46 else 54, Theme.White, UDim2.fromOffset(104, 0), UDim2.new(1, -112, if weekly then 0.62 else 1, 0), Enum.TextXAlignment.Center)
	local left = if weekly then label(head, "", 26, Theme.Gold, UDim2.new(0, 104, 0.58, 0), UDim2.new(1, -112, 0.4, 0), Enum.TextXAlignment.Center) else nil
	local lines = {}
	local rows = if weekly then ROWS - 1 else ROWS
	for index = 1, rows do
		local back = Kit.new("Frame", { BackgroundColor3 = if index % 2 == 0 then Color3.fromHex("d6ecff") else Color3.fromHex("f2f8ff"), Size = UDim2.fromOffset(w - 28, 44), Position = UDim2.fromOffset(14, 92 + (index - 1) * 48), Parent = gui })
		Kit.round(back, 12)
		local tint = Util.hex(MEDAL[index] or "ffffff")
		lines[index] = {
			Back = back,
			Rank = label(back, tostring(index), 34, tint, UDim2.fromOffset(4, 0), UDim2.new(0, 46, 1, 0), Enum.TextXAlignment.Center),
			Who = label(back, "", 32, tint, UDim2.fromOffset(58, 0), UDim2.new(1, -270, 1, 0), Enum.TextXAlignment.Left),
			Value = label(back, "", 32, Theme.Gold, UDim2.new(1, -206, 0, 0), UDim2.new(0, 196, 1, 0), Enum.TextXAlignment.Right),
		}
	end
	local last
	if weekly then
		local strip = Kit.new("Frame", { Name = "Prize", BackgroundColor3 = Theme.White, Size = UDim2.fromOffset(w - 28, 48), Position = UDim2.fromOffset(14, 90 + rows * 48), Parent = gui })
		Kit.fade(strip, Theme.Paint.Purple.Top, Theme.Paint.Purple.Face)
		Kit.round(strip, 12)
		label(strip, "#1 wins", 30, Theme.White, UDim2.fromOffset(12, 0), UDim2.new(0, 120, 1, 0), Enum.TextXAlignment.Left)
		for index, name in { "PotionUltra", "Clover", "Gifts" } do
			local art = Kit.new("ImageLabel", { Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(({ 134, 184, 284 })[index], 0), ZIndex = 4, Parent = strip })
			Icons.set(art, name)
		end
		label(strip, Perks.Mega .. "x", 32, Theme.Gold, UDim2.fromOffset(234, 0), UDim2.new(0, 50, 1, 0), Enum.TextXAlignment.Left)
		last = label(strip, "", 26, Theme.Gold, UDim2.fromOffset(342, 0), UDim2.new(1, -354, 1, 0), Enum.TextXAlignment.Right)
	end
	return { Lines = lines, Left = left, Last = last }
end

local function own(key: string): number
	local profile = Store.Profile
	return if not profile then 0 elseif key == "Week" then Week.best(profile.Week, Workspace:GetServerTimeNow()) elseif key == "Luck" then profile.Luckiest or 0 else Catch.total(profile.Pets)
end

local function fill(kind: any, rows: { any }, champ: string?)
	local value, top = math.floor(own(kind.Key)), false
	local most = if kind.Key == "Week" then ROWS - 1 else ROWS
	for index = 1, most do
		top = top or (rows[index] ~= nil and rows[index][1] == me.DisplayName)
	end
	local last = rows[most] ~= nil and not top and value >= 1
	for _, item in faces[kind.Key] do
		if item.Left then
			item.Left.Text = Week.show(Workspace:GetServerTimeNow())
		end
		if item.Last then
			item.Last.Text = if champ then "Last: " .. champ else ""
		end
		for index, line in item.Lines do
			local row = rows[index]
			line.Who.Text = if row then row[1] else ""
			line.Value.Text = if row then kind.Show(row[2]) else ""
			line.Rank.TextTransparency = if row then 0 else 0.6
			line.Rank.Text = tostring(index)
			if index == most and last then
				line.Rank.Text, line.Who.Text, line.Value.Text = "", "You", kind.Show(value)
			end
		end
	end
end

function Board.start()
	local folder = Instance.new("Folder")
	folder.Name = "Boards"
	folder.Parent = Workspace
	for _, kind in kinds do
		faces[kind.Key] = {}
		for _, row in Data.Hub.props do
			if row[1] == kind.Prop then
				local scale = row[6]
				local at = CFrame.new(row[2], row[3], row[4]) * CFrame.Angles(0, math.rad(row[5]), 0)
				table.insert(faces[kind.Key], face(at * CFrame.new(0, 13.6 * scale, -0.86 * scale), kind, scale, folder))
			end
		end
		fill(kind, {})
	end
	Net.on("Boards", function(data)
		for _, kind in kinds do
			fill(kind, data[kind.Key] or {}, if data.Champ then data.Champ[1] else nil)
		end
	end)
end

return Board
