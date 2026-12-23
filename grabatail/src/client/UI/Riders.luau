--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Crew)
local Util = require(Shared.Util)
local Others = require(script.Parent.Parent.Others)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)

type Line = { Root: Frame, Far: TextLabel, Crew: TextLabel, Join: Kit.Button }

local Riders = {}
Riders.Join = nil :: ((number) -> ())?
local panel = Modal.new("Riders", "Ride Together", "Friends", 1040, 760)
local list: ScrollingFrame = Kit.scroll(panel.Body, { Name = "List" })
Kit.row(list, 16)
Kit.pad(list, 6, 8, 20, 12)
local empty = Kit.text(panel.Body, { Text = "Nobody is riding right now", Size = 52, Wrap = true })
local lines: { [number]: Line } = {}

local function line(id: number, player: Player): Line
	local root = Kit.card(list, Theme.White, 20, 5, { Name = "Rider" .. id, Size = UDim2.new(1, 0, 0, 142) })
	Kit.fade(root, Theme.Paint.Blue.Top, Theme.Paint.Blue.Face)
	Kit.round(Kit.studs(root, 40, 0.78, 1), 20)
	local face = Kit.card(root, Theme.Soft, 18, 5, { Name = "Face", Size = UDim2.fromOffset(112, 112), Position = UDim2.new(0, 16, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), ZIndex = 3 })
	Kit.round(Kit.new("ImageLabel", { Name = "Head", Size = UDim2.fromScale(1, 1), Image = "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=150&h=150", ZIndex = 4, Parent = face }), 18)
	local name = player.DisplayName
	Kit.text(root, { Text = name, Size = math.min(56, 860 / math.max(#name, 1)), X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(152, 16), Box = UDim2.fromOffset(480, 58) })
	local far = Kit.text(root, { Text = "", Size = 46, Color = Theme.Gold, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(152, 78), Box = UDim2.fromOffset(260, 48) })
	Kit.icon(root, "Friends", 64, UDim2.fromOffset(458, 102))
	local crew = Kit.text(root, { Text = "", Size = 46, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(500, 78), Box = UDim2.fromOffset(120, 48) })
	local join = Kit.button(root, { W = 250, H = 104, Paint = "Lime", Text = "Join", TextSize = 60, At = UDim2.new(1, -20, 0.5, 0), Anchor = Vector2.new(1, 0.5), Name = "Join" }, function()
		local fn = Riders.Join
		if fn then
			fn(id)
		end
	end)
	return { Root = root, Far = far, Crew = crew, Join = join }
end

local function fill()
	local seen = {}
	local riders = Others.riders()
	for index, row in riders do
		local player = Players:GetPlayerByUserId(row.Id)
		if player then
			seen[row.Id] = true
			local item = lines[row.Id] or line(row.Id, player)
			lines[row.Id] = item
			local full = row.Crew >= Rules.Most
			item.Root.LayoutOrder = index
			item.Far.Text = Util.comma(math.max(0, math.floor(row.S))) .. " m"
			item.Crew.Text = row.Crew .. "/" .. Rules.Most
			item.Join.Say(if full then "Full" else "Join")
			item.Join.Paint(if full then "Grey" else "Lime")
			item.Join.Enabled = not full
			if index == 1 then
				panel.First = item.Join.Root
			end
		end
	end
	for id, item in lines do
		if not seen[id] then
			lines[id] = nil
			item.Root:Destroy()
		end
	end
	empty.Visible = next(seen) == nil
end

function Riders.open()
	fill()
	panel.Open()
	task.spawn(function()
		while panel.Shown do
			task.wait(0.4)
			fill()
		end
	end)
end

return Riders
