--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Rules = require(ReplicatedStorage:WaitForChild("Shared").Perks)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

type Chip = { Root: Frame, Text: TextLabel, Read: (any, number) -> (number, number) }

local Boosts = {}
local HIGH, GAP = 58, 6
local chips: { Chip } = {}

local function mine(kind: string): (any, number) -> (number, number)
	return function(profile, now)
		local till = if profile.Boost then profile.Boost[kind] or 0 else 0
		local times = Rules.Boost
		if kind == "Luck" then
			local mega = if profile.Boost then profile.Boost.Mega or 0 else 0
			if mega > now then
				till, times = mega, Rules.Mega
			end
			local all: number = (Workspace:GetAttribute("LuckTill") :: any) or 0
			if all > now then
				local more: number = (Workspace:GetAttribute("LuckTimes") :: any) or 1
				times = if till > now then times * more else more
				till = math.max(till, all)
			end
		end
		return till - now, times
	end
end

local function chip(parent: GuiObject, name: string, icon: string, color: Color3)
	local root = Kit.new("Frame", { Name = name, Size = UDim2.fromOffset(240, HIGH), Visible = false, Parent = parent })
	Kit.icon(root, icon, HIGH * 1.15, UDim2.fromOffset(30, HIGH / 2))
	local text = Kit.text(root, { Text = "", Size = 44, Color = color, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(68, 0), Box = UDim2.fromOffset(190, HIGH), Name = "Left" })
	table.insert(chips, { Root = root, Text = text, Read = mine(name) })
end

function Boosts.step()
	local profile = Store.Profile
	if not profile then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local y = 0
	for _, item in chips do
		local left, times = item.Read(profile, now)
		local on = left > 0
		if on ~= item.Root.Visible then
			item.Root.Visible = on
			if on then
				Kit.pop(item.Root, 0.5)
			end
		end
		if on then
			item.Root.Position = UDim2.fromOffset(0, y)
			y -= HIGH + GAP
			item.Text.Text = string.format("%dx %d:%02d", times, left // 60, math.floor(left % 60))
		end
	end
end

function Boosts.start(parent: GuiObject)
	local shelf = Kit.new("Frame", { Name = "Boosts", Size = UDim2.fromOffset(240, HIGH), Position = UDim2.fromOffset(300, 64), Parent = parent })
	chip(shelf, "Luck", "Clover", Theme.Cash)
	chip(shelf, "Coins", "Coins2", Theme.Gold)
end

return Boosts
