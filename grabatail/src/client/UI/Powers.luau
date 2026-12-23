--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Powers = {}

local SIZE, GAP = 88, 10
type Row = { Name: string, Root: Frame, Bar: Kit.Bar, Color: Color3 }
local rows: { Row } = {}
local ORDER = { { "Magnet", "ff5c5c" }, { "Purse", "7dff2a" }, { "Balloon", "ff86c3" }, { "Helmet", "3fc4ff" } }

Powers.Words = {
	Magnet = { Text = "Coin magnet!", Color = "ff8a8a" },
	Purse = { Text = "Double coins!", Color = "8dff3a" },
	Balloon = { Text = "Float!", Color = "ff9fd2" },
	Helmet = { Text = "Helmet on!", Color = "7ad3ff" },
} :: { [string]: { Text: string, Color: string } }

function Powers.build(parent: Instance)
	for _, info in ORDER do
		local root = Kit.new("Frame", { Name = info[1], Size = UDim2.fromOffset(SIZE, SIZE), AnchorPoint = Vector2.new(1, 1), Visible = false, ZIndex = 3, Parent = parent })
		Kit.icon(root, "Power" .. info[1], SIZE, UDim2.fromScale(0.5, 0.42), nil, 3)
		local bar = Kit.bar(root, SIZE - 14, 20, UDim2.new(0, 7, 1, -20), Color3.fromHex(info[2]))
		bar.Root.Visible = info[1] ~= "Helmet"
		table.insert(rows, { Name = info[1], Root = root, Bar = bar, Color = Theme.White })
	end
end

function Powers.live(sim: any)
	local x = -26
	for _, row in rows do
		local on = if row.Name == "Helmet" then sim.Helmet else sim[row.Name] > 0
		if on then
			if not row.Root.Visible then
				row.Root.Visible = true
				Kit.pop(row.Root, 0.3)
			end
			row.Root.Position = UDim2.new(0, x, 1, 0)
			x -= SIZE + GAP
			if row.Name ~= "Helmet" then
				row.Bar.Set(sim[row.Name] / (Config.Powers :: any)[row.Name])
			end
		elseif row.Root.Visible then
			row.Root.Visible = false
		end
	end
end

return Powers
