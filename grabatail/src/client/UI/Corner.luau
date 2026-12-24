--!strict
local Players = game:GetService("Players")

local Net = require(script.Parent.Parent.Net)
local Friends = require(script.Parent.Friends)
local Kit = require(script.Parent.Kit)
local Settings = require(script.Parent.Settings)
local Theme = require(script.Parent.Theme)

local Corner = {}
local GEAR, INVITE = 44, 38
local root = Kit.group("Options", Vector2.new(1, 1), UDim2.new(1, -8, 1, -4), GEAR + 8 + INVITE, GEAR, "Bar", Kit.Bar)
Corner.Root = root
Kit.button(root, { W = GEAR, H = GEAR, Paint = "Dark", Icon = "Cog", IconSize = 34, At = UDim2.fromScale(1, 0), Anchor = Vector2.new(1, 0), Name = "Settings", Lip = 3, Radius = 22, Line = 2, Plain = true }, function()
	Settings.open()
end)
Kit.button(root, { W = INVITE, H = INVITE, Paint = "Lime", Icon = "Friends", IconSize = 32, At = UDim2.fromScale(0, 0.5), Anchor = Vector2.new(0, 0.5), Name = "Invite", Lip = 3, Radius = 19, Line = 2, Plain = true }, function()
	Friends.open()
end)
local boost = Kit.text(root, { Text = "", Size = 14, Color = Theme.Gold, Line = 2, At = UDim2.fromOffset(-10, 29), Box = UDim2.fromOffset(INVITE + 20, 15), Z = 9, Name = "Boost" })

local function count()
	local pals = Friends.count()
	boost.Text = if pals > 0 then "+" .. pals * 10 .. "%" else ""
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
