--!strict
local Players = game:GetService("Players")

local Net = require(script.Parent.Parent.Net)
local Friends = require(script.Parent.Friends)
local Kit = require(script.Parent.Kit)
local Settings = require(script.Parent.Settings)
local Theme = require(script.Parent.Theme)

local Corner = {}
local GEAR, INVITE = 44, 138
local root = Kit.group("Options", Vector2.new(1, 1), UDim2.new(1, -8, 1, -4), GEAR + 10 + INVITE, GEAR, "Bar", Kit.Bar)
Corner.Root = root
Kit.button(root, { W = GEAR, H = GEAR, Paint = "Dark", Icon = "Cog", IconSize = 34, At = UDim2.fromScale(1, 0), Anchor = Vector2.new(1, 0), Name = "Settings", Lip = 3, Radius = 22, Line = 2, Plain = true }, function()
	Settings.open()
end)
Kit.button(root, { W = INVITE, H = GEAR, Paint = "Lime", Text = "Invite", TextSize = 25, TextAt = UDim2.fromOffset(44, -1), TextBox = UDim2.new(1, -54, 1, 0), Icon = "Friends", IconSize = 40, IconAt = UDim2.fromOffset(25, 20), Name = "Invite", Lip = 4, Radius = 22, Line = 2.5, Plain = true, Shine = 6 }, function()
	Friends.open()
end)
local boost = Kit.text(root, { Text = "", Size = 19, Color = Theme.Gold, Line = 2.5, At = UDim2.fromOffset(0, 33), Box = UDim2.fromOffset(INVITE, 20), Z = 9, Name = "Boost" })

local function count()
	local pals = Friends.count()
	boost.Text = if pals > 0 then "+" .. pals * 10 .. "% coins" else ""
end

local dot: TextButton?
local function door(open: any)
	if open == true and not dot then
		local made = Kit.new("TextButton", { Name = "Dot", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(1, -GEAR / 2, 1, -8), Size = UDim2.fromOffset(46, 34), ZIndex = 8, Parent = root }) :: TextButton
		local pip = Kit.card(made, Theme.Gold, 8, 2.5, { Name = "Pip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(15, 15), ZIndex = 9 })
		Kit.circle(pip)
		made.Activated:Connect(function()
			require(script.Parent.Admin).open()
		end)
		dot = made
	elseif open ~= true and dot then
		dot:Destroy()
		dot = nil
	end
end

function Corner.start()
	Friends.start()
	count()
	Players.LocalPlayer:GetAttributeChangedSignal("Pals"):Connect(count)
	Net.on("AdminDoor", door)
	Net.send("AdminDoor")
end

return Corner
