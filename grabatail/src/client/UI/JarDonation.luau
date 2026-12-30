--!strict
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Jar)
local Util = require(Shared.Util)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)

local Jar = {}
local me = Players.LocalPlayer
local W, H = 900, 590
local REST = 0.8
local panel = Modal.new("PawJar", "Coin Jar", "EvJar", W, H)
local body = panel.Body
local wide = W - 76
local sent = 0

local bar = Kit.card(body, Theme.Empty, 20, 5, { Name = "Fill", Size = UDim2.new(1, -16, 0, 78), Position = UDim2.fromOffset(8, 8), ZIndex = 4, ClipsDescendants = true })
local fill = Kit.card(bar, Theme.Gold, 16, 0, { Name = "Gold", Size = UDim2.fromScale(0, 1), ZIndex = 5 })
Kit.fade(fill, Theme.Paint.Yellow.Top, Theme.Paint.Yellow.Face)
local much = Kit.text(bar, { Text = "", Size = 46, Box = UDim2.fromScale(1, 1), Z = 7 })
Kit.text(body, { Text = "Full jar = coins for everyone + " .. Rules.Luck .. "x luck!", Size = 40, At = UDim2.fromOffset(0, 98), Box = UDim2.new(1, 0, 0, 54) })
local note = Kit.text(body, { Text = "", Size = 36, Color = Theme.Clover, At = UDim2.fromOffset(0, 150), Box = UDim2.new(1, 0, 0, 46) })

local buttons: { Kit.Button } = {}
local costs: { number } = {}
local GAP = 18
local each = (wide - 16 - GAP) / 2
for step, minutes in Rules.Steps do
	buttons[step] = Kit.button(body, {
		Name = "Give" .. step, W = each, H = 118, At = UDim2.fromOffset(8 + (step - 1) % 2 * (each + GAP), 214 + (step - 1) // 2 * 134), Paint = "Lime", Text = "", TextSize = 46, Icon = "Coin", IconSize = 78, IconAt = UDim2.new(0, 62, 0.5, 0), TextAt = UDim2.fromOffset(104, 0), TextBox = UDim2.new(1, -124, 1, 0), Line = 5,
	}, function()
		local id = Workspace:GetAttribute("JarId")
		if os.clock() - sent < REST or not id or Store.coins() < (costs[step] or math.huge) then
			return
		end
		sent = os.clock()
		Net.send("JarGive", id, step)
		panel.Close()
	end)
end
panel.First = buttons[1].Root

local function refresh()
	local goal, total = (Workspace:GetAttribute("JarGoal") :: any) or 1, (Workspace:GetAttribute("JarTotal") :: any) or 0
	local left = math.max(0, ((Workspace:GetAttribute("JarEnds") :: any) or 0) - Workspace:GetServerTimeNow())
	local given = (me:GetAttribute("JarGiven") :: any) or 0
	fill.Size = UDim2.fromScale(math.clamp(total / goal, 0, 1), 1)
	much.Text = string.format("%d%% full   %d:%02d", math.floor(total / goal * 100), left // 60, math.floor(left % 60))
	note.Text = if given >= Rules.Each then "You gave the most you can. Thank you!" else "You get your coins back x" .. Rules.Back .. " when it opens"
	for step, minutes in Rules.Steps do
		costs[step] = Rules.cost(if Store.Profile then Store.Profile.Income or 0 else 0, minutes)
		buttons[step].Say(string.format("%s  +%d%%", Util.short(costs[step]), math.max(1, math.floor(minutes / goal * 100 + 0.5))))
		buttons[step].Paint(if Store.coins() >= costs[step] and given + minutes <= Rules.Each then "Lime" else "Dark")
	end
end

function Jar.open()
	refresh()
	panel.Open()
end

local function stand(): (BasePart?, number)
	local part = Workspace:FindFirstChild("JarStand") :: BasePart?
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return part, if part and root then (root.CFrame.Position - part.CFrame.Position).Magnitude else math.huge
end

function Jar.near(): boolean
	local _, gap = stand()
	return panel.Shown or gap <= Rules.Reach
end

function Jar.start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name ~= "JarDonate" or me:GetAttribute("Running") or me:GetAttribute("JarThrow") or me:GetAttribute("PetThrow") then
			return
		end
		if Workspace:GetAttribute("JarId") and not Workspace:GetAttribute("JarLaunch") then
			Jar.open()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			if panel.Shown then
				local part, gap = stand()
				if not part or gap > Rules.Reach + 1 or Workspace:GetAttribute("JarLaunch") then
					panel.Close()
				else
					refresh()
				end
			end
		end
	end)
end

return Jar
