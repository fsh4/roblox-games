--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Perks)
local Util = require(Shared.Util)
local Store = require(script.Parent.Parent.Store)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Friends = {}
local me = Players.LocalPlayer
local panel = Modal.new("Friends", "Invite", "Friends", 590, 400, false, true, true)

local seats: { { Root: Frame, Face: ImageLabel, Plus: ImageLabel } } = {}
for index = 1, Rules.Pals do
	local seat = Kit.card(panel.Body, Theme.White, 14, 4, { Name = "Seat" .. index, Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(4 + (index - 1) * 80, 6), ZIndex = 3 })
	local face = Kit.new("ImageLabel", { Name = "Head", Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = seat })
	Kit.round(face, 14)
	seats[index] = { Root = seat, Face = face, Plus = Kit.icon(seat, "Friends", 54, UDim2.fromScale(0.5, 0.5), nil, 4) }
end
local total = Kit.text(panel.Body, { Text = "", Size = 48, Color = Theme.Gold, X = Enum.TextXAlignment.Right, At = UDim2.new(1, -144, 0, 2), Box = UDim2.fromOffset(140, 46) })
Kit.text(panel.Body, { Text = "coins", Size = 32, X = Enum.TextXAlignment.Right, At = UDim2.new(1, -144, 0, 44), Box = UDim2.fromOffset(140, 34) })

local gift = Kit.card(panel.Body, Theme.White, 16, 4, { Name = "Gift", Size = UDim2.new(1, -8, 0, 124), Position = UDim2.fromOffset(4, 92) })
Kit.fade(gift, Theme.Paint.Purple.Top, Theme.Paint.Purple.Face)
Kit.round(Kit.studs(gift, 40, 0.8, 1), 16)
local function prize(icon: string, k: number, size: number): TextLabel
	Kit.icon(gift, icon, size, UDim2.new(k, 0, 0, 44), nil, 4)
	return Kit.text(gift, { Text = "", Size = 36, Color = Theme.Gold, At = UDim2.new(k, -90, 1, -46), Box = UDim2.fromOffset(180, 40), Z = 5 })
end
local mineCoins = prize("CoinPile", 0.17, 88)
prize("Clover", 0.5, 88).Text = "2x " .. Rules.Thanks.Luck .. " min"
local tally = prize(Icons.animal("Unicorn", 5), 0.83, 96)

local asking = false
local function invite()
	if asking then
		return
	end
	asking = true
	task.spawn(function()
		local ok, can = pcall(function()
			return SocialService:CanSendGameInviteAsync(me)
		end)
		if ok and can then
			local sent = pcall(function()
				local options = Instance.new("ExperienceInviteOptions")
				options.PromptMessage = "Grab a tail with me! New friends get " .. Util.short(Rules.Welcome.Coins) .. " coins"
				SocialService:PromptGameInvite(me, options)
			end)
			if not sent then
				Toast.say("Try again in a moment", true)
			end
		else
			Toast.say("Invites are off for your account", true)
		end
		asking = false
	end)
end
local send = Kit.button(panel.Body, { W = 340, H = 98, Paint = "Lime", Text = "Invite", TextSize = 56, Icon = "Friends", IconSize = 92, IconAt = UDim2.fromOffset(48, 42), TextAt = UDim2.fromOffset(82, -2), TextBox = UDim2.new(1, -96, 1, 0), At = UDim2.new(0.5, 0, 1, 0), Anchor = Vector2.new(0.5, 1), Name = "Send", Shine = 3 }, invite)
panel.First = send.Root

local function pals(): { Player }
	local list = {}
	for _, other in Players:GetPlayers() do
		if other ~= me and me:GetAttribute("Friend" .. other.UserId) and #list < Rules.Pals then
			table.insert(list, other)
		end
	end
	return list
end

local function fill()
	local list = pals()
	total.Text = "+" .. math.floor(#list * Rules.Pal * 100 + 0.5) .. "%"
	for index, seat in seats do
		local friend = list[index]
		seat.Face.Visible = friend ~= nil
		seat.Plus.Visible = friend == nil
		seat.Plus.ImageTransparency = 0.45
		seat.Root.BackgroundColor3 = if friend then Theme.White else Theme.Empty
		if friend then
			seat.Face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. friend.UserId .. "&w=150&h=150"
		end
	end
	local profile = Store.Profile
	mineCoins.Text = Util.short(math.max(Rules.Thanks.Coins, math.floor((profile.Income or 0) * Rules.Thanks.Minutes * 60)))
	local count = profile.Invites or 0
	tally.Text = if count >= Rules.Thanks.Pet then "Yours!" else count .. "/" .. Rules.Thanks.Pet .. " friends"
end

function Friends.count(): number
	return (me:GetAttribute("Pals") :: any) or 0
end

function Friends.open()
	fill()
	panel.Open()
end

function Friends.start()
	me:GetAttributeChangedSignal("Pals"):Connect(function()
		if panel.Shown then
			fill()
		end
	end)
	Store.watch(function(_, keys)
		if panel.Shown and (keys.Invites or keys.Income) then
			fill()
		end
	end)
end

return Friends
