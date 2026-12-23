--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Util = require(Shared.Util)
local Net = require(script.Parent.Parent.Net)
local Audio = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)
local Cards = require(script.Parent.Cards)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

type Side = { Root: Frame, Name: TextLabel, Sum: TextLabel, Check: ImageLabel, Slots: { Frame } }
type Deal = { With: number, Name: string, Mine: { number }, Theirs: { Catch.Pet }, Ready: boolean, Other: boolean, Count: number? }

local Trade = {}
local me = Players.LocalPlayer
local MOST, HOLD = 6, 1.6
local panel = Modal.new("Trade", "Trade", "Swap", 1360, 800)
local people: ScrollingFrame = Kit.scroll(panel.Body, { Name = "People" })
Kit.row(people, 16)
Kit.pad(people, 6, 8, 20, 12)
local empty = Kit.text(panel.Body, { Text = "", Size = 52, Wrap = true, Box = UDim2.new(1, 0, 0.8, 0) })
local board = Kit.new("Frame", { Name = "Deal", Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 4, Parent = panel.Body })

local function side(name: string, look: string, x: number): Side
	local paint = Theme.Paint[look]
	local card = Kit.card(board, Theme.White, 20, 5, { Name = name, Size = UDim2.fromOffset(586, 354), Position = UDim2.fromOffset(x, 4) })
	Kit.fade(card, paint.Top, paint.Face)
	Kit.round(Kit.studs(card, 40, 0.82, 1), 20)
	local title = Kit.text(card, { Text = "", Size = 46, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(20, 8), Box = UDim2.fromOffset(330, 50) })
	local sum = Kit.text(card, { Text = "", Size = 42, Color = Theme.Cash, X = Enum.TextXAlignment.Right, At = UDim2.new(1, -236, 0, 8), Box = UDim2.fromOffset(216, 50) })
	local slots = {}
	for index = 1, MOST do
		slots[index] = Kit.new("Frame", { Name = "Slot" .. index, Size = UDim2.fromOffset(174, 132), Position = UDim2.fromOffset(18 + (index - 1) % 3 * 188, 66 + (index - 1) // 3 * 142), ZIndex = 3, Parent = card })
	end
	local check = Kit.icon(card, "Check", 150, UDim2.new(1, -62, 1, -58), nil, 9)
	check.Visible = false
	return { Root = card, Name = title, Sum = sum, Check = check, Slots = slots }
end
local ours, others = side("Mine", "Blue", 4), side("Theirs", "Orange", 710)
Kit.icon(board, "Swap", 116, UDim2.fromOffset(650, 180), nil, 8)
local pets: ScrollingFrame = Kit.scroll(board, { Name = "Pets", Size = UDim2.fromOffset(1300, 206), Position = UDim2.fromOffset(0, 370) })
Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(146, 146), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = pets })
Kit.pad(pets, 8, 8, 16, 10)

local deal: Deal? = nil
local since, quiet = 0, false
local ready: Kit.Button
ready = Kit.button(board, { W = 420, H = 108, Paint = "Lime", Text = "Ready", TextSize = 62, At = UDim2.new(1, -10, 1, 0), Anchor = Vector2.new(1, 1), Name = "Ready" }, function()
	local now = deal
	if now and (now.Ready or os.clock() - since > HOLD) then
		Net.send("TradeReady", not now.Ready)
	else
		Audio.play("No")
	end
end)
Kit.button(board, { W = 300, H = 108, Paint = "Red", Text = "Cancel", TextSize = 56, At = UDim2.new(0, 10, 1, 0), Anchor = Vector2.new(0, 1), Name = "Stop" }, function()
	panel.Close()
end)
local note = Kit.text(board, { Text = "", Size = 46, Color = Theme.Gold, At = UDim2.new(0, 320, 1, -108), Box = UDim2.fromOffset(530, 108) })

local function chip(parent: Instance, pet: Catch.Pet, size: UDim2, press: (() -> ())?)
	local spot = Kit.new("TextButton", { Name = "Pet" .. pet.Id, Text = "", AutoButtonColor = false, Size = size, ZIndex = 4, Parent = parent })
	local plate = Cards.plate(spot, Cards.rank(pet.Name), 16, { Size = UDim2.fromScale(1, 1), Lip = 6 })
	Cards.animal(plate, pet.Name, pet.Variant, 116, UDim2.new(0.5, 0, 0, 56), true, 4)
	if pet.Size > 1 then
		local kind = Catch.Sizes[pet.Size]
		Kit.text(plate, { Text = kind.Name, Size = 28, Color = Util.hex(kind.Color), X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(8, 2), Box = UDim2.new(1, -10, 0, 30), Z = 6 })
	end
	Kit.text(plate, { Text = Cards.rate(Catch.income(pet)), Size = 34, Color = Theme.Cash, At = UDim2.new(0, 0, 1, -44), Box = UDim2.new(1, 0, 0, 36), Z = 5 })
	if press then
		spot.Activated:Connect(press)
	end
	return spot
end

local function put(id: number)
	Net.send("TradePut", id)
	Audio.play("Put")
end

local function lay(item: Side, rows: { Catch.Pet }, mine: boolean)
	local sum = 0
	for index, slot in item.Slots do
		Kit.clear(slot)
		local pet = rows[index]
		if pet then
			sum += Catch.income(pet)
			chip(slot, pet, UDim2.fromScale(1, 1), if mine then function()
				put(pet.Id)
			end else nil)
		else
			Kit.card(slot, Theme.Ink, 16, 0, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.78, ZIndex = 3 })
		end
	end
	item.Sum.Text = Cards.rate(sum)
end

local function fill()
	local now = deal
	if not now then
		return
	end
	local profile = Store.Profile
	local mine = {}
	for _, id in now.Mine do
		for _, pet in profile.Pets do
			if pet.Id == id then
				table.insert(mine, pet)
			end
		end
	end
	ours.Name.Text = "You"
	others.Name.Text = now.Name
	others.Name.TextSize = math.min(46, 520 / math.max(#now.Name, 1) * 1.1)
	lay(ours, mine, true)
	lay(others, now.Theirs, false)
	ours.Check.Visible, others.Check.Visible = now.Ready, now.Other
	Kit.clear(pets)
	local rows = table.clone(profile.Pets)
	table.sort(rows, function(a, b)
		return Catch.income(a) > Catch.income(b)
	end)
	for index, pet in rows do
		if not table.find(now.Mine, pet.Id) then
			chip(pets, pet, UDim2.fromOffset(146, 146), function()
				if #now.Mine >= MOST then
					Audio.play("No")
				else
					put(pet.Id)
				end
			end).LayoutOrder = index
		end
	end
	ready.Say(if now.Ready then "Wait" else "Ready")
	ready.Paint(if now.Ready then "Orange" else "Lime")
	note.Text = if now.Count then "Trading..." elseif now.Ready then "Waiting for them" elseif now.Other then "They are ready!" elseif #now.Mine + #now.Theirs == 0 then "Tap a pet to add it" else ""
end

local function list()
	Kit.clear(people)
	local count = 0
	for _, player in Players:GetPlayers() do
		if player ~= me then
			count += 1
			local can = player:GetAttribute("CanTrade") == true
			local root = Kit.card(people, Theme.White, 20, 5, { Name = "Player" .. player.UserId, Size = UDim2.new(1, 0, 0, 142), LayoutOrder = if can then count else count + 100 })
			Kit.fade(root, Theme.Paint.Blue.Top, Theme.Paint.Blue.Face)
			Kit.round(Kit.studs(root, 40, 0.78, 1), 20)
			local face = Kit.card(root, Theme.Soft, 18, 5, { Name = "Face", Size = UDim2.fromOffset(112, 112), Position = UDim2.new(0, 16, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), ZIndex = 3 })
			Kit.round(Kit.new("ImageLabel", { Name = "Head", Size = UDim2.fromScale(1, 1), Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150", ZIndex = 4, Parent = face }), 18)
			local name = player.DisplayName
			Kit.text(root, { Text = name, Size = math.min(58, 1200 / math.max(#name, 1)), X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(156, 0), Box = UDim2.new(0, 700, 1, 0) })
			Kit.button(root, { W = 290, H = 104, Paint = if can then "Lime" else "Grey", Text = if can then "Trade" else "Can't trade", TextSize = if can then 60 else 42, At = UDim2.new(1, -20, 0.5, 0), Anchor = Vector2.new(1, 0.5), Name = "Ask" }, function()
				if can then
					Net.send("TradeAsk", player.UserId)
				else
					Audio.play("No")
				end
			end)
		end
	end
	local allowed = me:GetAttribute("CanTrade") == true
	people.Visible = count > 0 and allowed
	empty.Visible = not people.Visible
	empty.Text = if allowed then "Nobody else is here yet" else "Trading is off for your account"
end

local function look()
	board.Visible = deal ~= nil
	if deal then
		people.Visible, empty.Visible = false, false
		fill()
	else
		panel.Title("Trade")
		list()
	end
end

function Trade.open()
	look()
	panel.Open()
end

local card = Kit.group("TradeAsk", Vector2.new(1, 0), UDim2.new(1, 640, 0, 0), 560, 216, "Hud", Kit.Top)
card.ZIndex = 38
local sheet = Kit.card(card, Theme.White, 22, 6, { Size = UDim2.fromScale(1, 1) })
Kit.fade(sheet, Theme.Paint.Blue.Top, Theme.Paint.Blue.Face)
Kit.round(Kit.studs(sheet, 40, 0.8, 1), 22)
Kit.icon(card, "Swap", 116, UDim2.fromOffset(58, 52), nil, 6)
local asker = Kit.text(card, { Text = "", Size = 46, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(122, 16), Box = UDim2.fromOffset(420, 76), Z = 6 })
local from, turn = 0, 0
local function away()
	from = 0
	Kit.tween(card, 0.2, { Position = UDim2.new(1, 640, 0, if Kit.Phone then 66 else 140) })
end
Kit.button(card, { W = 250, H = 92, Paint = "Lime", Text = "Trade", TextSize = 50, At = UDim2.fromOffset(20, 106), Name = "Yes", Z = 6 }, function()
	if from ~= 0 then
		Net.send("TradeYes", from)
		away()
	end
end)
Kit.button(card, { W = 250, H = 92, Paint = "Red", Text = "No", TextSize = 50, At = UDim2.fromOffset(290, 106), Name = "No", Z = 6 }, away)

function Trade.start()
	Net.on("TradeAsk", function(id: number, name: string)
		if deal then
			return
		end
		turn += 1
		local mine = turn
		from = id
		asker.Text = name .. " wants to trade"
		asker.TextSize = math.min(46, 760 / #asker.Text)
		card.Position = UDim2.new(1, 640, 0, if Kit.Phone then 66 else 140)
		Kit.tween(card, 0.3, { Position = UDim2.new(1, -16, 0, if Kit.Phone then 66 else 140) }, Enum.EasingStyle.Back)
		Audio.play("Ask")
		task.delay(18, function()
			if turn == mine and from ~= 0 then
				away()
			end
		end)
	end)
	Net.on("Trade", function(state: Deal?, why: string?, good: boolean?)
		local before = deal
		deal = state
		if state then
			since = os.clock()
			if not before then
				away()
				panel.Title("Trade")
				Audio.play("Trade")
				look()
				panel.Open()
			else
				if state.Other and not before.Other then
					Audio.play("Put", 1.2)
				end
				fill()
			end
			return
		end
		if before then
			quiet = true
			panel.Close()
			quiet = false
			Toast.say(why or "Trade cancelled", not good)
			Audio.play(if good then "Jackpot" else "No")
		end
	end)
	panel.OnClose = function()
		if deal and not quiet then
			Net.send("TradeStop")
		end
	end
	local function again()
		if panel.Shown and not deal then
			list()
		end
	end
	Players.PlayerAdded:Connect(again)
	Players.PlayerRemoving:Connect(function()
		task.defer(again)
	end)
	Store.watch(function(_, keys)
		if panel.Shown and deal and keys.Pets then
			fill()
		end
	end)
end

return Trade
