--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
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
local panel = Modal.new("Friends", "Friends", "Friends", 1120, 760)

local function band(name: string, look: string, y: number, h: number): Frame
	local paint = Theme.Paint[look]
	local card = Kit.card(panel.Body, Theme.White, 20, 5, { Name = name, Size = UDim2.new(1, -8, 0, h), Position = UDim2.fromOffset(4, y) })
	Kit.fade(card, paint.Top, paint.Face)
	Kit.round(Kit.studs(card, 40, 0.8, 1), 20)
	return card
end

local boost = band("Boost", "Blue", 6, 250)
Kit.text(boost, { Text = "Friend boost", Size = 58, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(28, 14), Box = UDim2.fromOffset(560, 62) })
local total = Kit.text(boost, { Text = "", Size = 58, Color = Theme.Gold, X = Enum.TextXAlignment.Right, At = UDim2.new(1, -428, 0, 14), Box = UDim2.fromOffset(400, 62) })
local seats: { { Root: Frame, Face: ImageLabel, Plus: ImageLabel, Line: TextLabel } } = {}
for index = 1, Rules.Pals do
	local seat = Kit.card(boost, Theme.White, 20, 5, { Name = "Seat" .. index, Size = UDim2.fromOffset(112, 112), Position = UDim2.new(0.5, (index - (Rules.Pals + 1) / 2) * 190 - 56, 0, 86), ZIndex = 3 })
	local face = Kit.new("ImageLabel", { Name = "Head", Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = seat })
	Kit.round(face, 20)
	local plus = Kit.icon(seat, "Friends", 84, UDim2.fromScale(0.5, 0.5), nil, 4)
	local line = Kit.text(seat, { Text = "+" .. Rules.Pal * 100 .. "%", Size = 42, At = UDim2.new(0, -30, 1, -18), Box = UDim2.new(1, 60, 0, 44), Z = 6 })
	seats[index] = { Root = seat, Face = face, Plus = plus, Line = line }
end

local gift = band("Invite", "Purple", 274, 246)
local function prize(x: number, w: number, title: string): Frame
	local box = Kit.new("Frame", { Name = title, Size = UDim2.fromOffset(w, 230), Position = UDim2.fromOffset(x, 8), ZIndex = 3, Parent = gift })
	Kit.text(box, { Text = title, Size = 44, At = UDim2.fromOffset(0, 4), Box = UDim2.new(1, 0, 0, 48) })
	return box
end
local function reward(box: Frame, icon: string, k: number, line: string): TextLabel
	Kit.icon(box, icon, 118, UDim2.new(k, 0, 0, 112), nil, 4)
	return Kit.text(box, { Text = line, Size = 40, Color = Theme.Gold, At = UDim2.new(k, -110, 0, 166), Box = UDim2.fromOffset(220, 44), Z = 5 })
end
local theirs = prize(14, 330, "New friend gets")
reward(theirs, "CoinPile", 0.27, Util.short(Rules.Welcome.Coins))
reward(theirs, "Clover", 0.76, Rules.Welcome.Luck .. " min")
local mine = prize(362, 330, "You get")
local mineCoins = reward(mine, "CoinPile", 0.27, "")
reward(mine, "Clover", 0.76, Rules.Thanks.Luck .. " min")
local third = prize(712, 330, Rules.Thanks.Pet .. " friends")
Kit.icon(third, Icons.animal("Unicorn", 5), 142, UDim2.new(0.5, 0, 0, 114), nil, 4)
local tally = Kit.text(third, { Text = "", Size = 44, Color = Theme.Gold, At = UDim2.fromOffset(0, 172), Box = UDim2.new(1, 0, 0, 46), Z = 6 })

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
				options.PromptMessage = "Ride together! New friends get " .. Util.short(Rules.Welcome.Coins) .. " coins"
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
local send = Kit.button(panel.Body, { W = 520, H = 118, Paint = "Lime", Text = "Invite friends", TextSize = 60, Icon = "Friends", IconSize = 112, IconAt = UDim2.fromOffset(50, 50), TextAt = UDim2.fromOffset(94, -2), TextBox = UDim2.new(1, -108, 1, 0), At = UDim2.new(0.5, 0, 1, -2), Anchor = Vector2.new(0.5, 1), Name = "Send", Shine = 3 }, invite)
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
	total.Text = "+" .. math.floor(#list * Rules.Pal * 100 + 0.5) .. "% coins"
	for index, seat in seats do
		local friend = list[index]
		seat.Face.Visible = friend ~= nil
		seat.Plus.Visible = friend == nil
		seat.Plus.ImageTransparency = 0.45
		seat.Root.BackgroundColor3 = if friend then Theme.White else Theme.Empty
		seat.Line.TextColor3 = if friend then Theme.Cash else Theme.White
		if friend then
			seat.Face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. friend.UserId .. "&w=150&h=150"
		end
	end
	local profile = Store.Profile
	mineCoins.Text = Util.short(math.max(Rules.Thanks.Coins, math.floor((profile.Income or 0) * Rules.Thanks.Minutes * 60)))
	local count = profile.Invites or 0
	tally.Text = if count >= Rules.Thanks.Pet then "Yours!" else count .. "/" .. Rules.Thanks.Pet .. "  " .. Animals.title("Unicorn", 5)
	tally.TextSize = if count >= Rules.Thanks.Pet then 44 else 38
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
