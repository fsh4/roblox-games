--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Layout = require(Shared.Pens)
local Config = require(Shared.Config)
local Intro = require(Shared.Intro)
local Potions = require(Shared.Potions)
local Util = require(Shared.Util)
local Net = require(script.Parent.Parent.Net)
local Audio = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)
local Cards = require(script.Parent.Cards)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local PetInfo = require(script.Parent.PetInfo)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

type Side = { Root: Frame, Name: TextLabel, Sum: TextLabel, Check: ImageLabel, Slots: { Frame } }
type Bag = { [string]: number }
type Deal = { Bag: Bag, Bottles: Bag, With: number, Name: string, Mine: { number }, Theirs: { Catch.Pet }, Ready: boolean, Other: boolean, Count: number?, Busy: boolean? }

local Trade = {}
local me = Players.LocalPlayer
local MOST, HOLD = Config.Trade.Most, Config.Trade.Still + 0.1
local panel = Modal.new("Trade", "Trade", "Swap", 600, 440, false, true)
local people: ScrollingFrame = Kit.scroll(panel.Body, { Name = "People" })
Kit.row(people, 10)
Kit.pad(people, 5, 6, 16, 8)
local empty = Kit.text(panel.Body, { Text = "", Size = 40, Wrap = true, Box = UDim2.fromScale(1, 0.9) })
local desk = Modal.new("Deal", "Trade", "Swap", 960, 570, false, true)
local board = desk.Body

local function side(name: string, look: string, x: number): Side
	local paint = Theme.Paint[look]
	local card = Kit.card(board, Theme.White, 16, 4, { Name = name, Size = UDim2.fromOffset(420, 258), Position = UDim2.fromOffset(x, 4) })
	Kit.fade(card, paint.Top, paint.Face)
	Kit.round(Kit.studs(card, 40, 0.82, 1), 16)
	local title = Kit.text(card, { Text = "", Size = 36, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(14, 5), Box = UDim2.fromOffset(230, 38) })
	local sum = Kit.text(card, { Text = "", Size = 34, Color = Theme.Cash, X = Enum.TextXAlignment.Right, At = UDim2.new(1, -174, 0, 5), Box = UDim2.fromOffset(160, 38) })
	local slots = {}
	for index = 1, MOST do
		slots[index] = Kit.new("Frame", { Name = "Slot" .. index, Size = UDim2.fromOffset(124, 98), Position = UDim2.fromOffset(12 + (index - 1) % 3 * 136, 48 + (index - 1) // 3 * 105), ZIndex = 3, Parent = card })
	end
	local check = Kit.icon(card, "Check", 110, UDim2.new(1, -44, 1, -40), nil, 9)
	check.Visible = false
	return { Root = card, Name = title, Sum = sum, Check = check, Slots = slots }
end
local ours, others = side("Mine", "Blue", 4), side("Theirs", "Orange", 496)
local swapIcon = Kit.icon(board, "Swap", 84, UDim2.fromOffset(460, 134), nil, 8)
local pets: ScrollingFrame = Kit.scroll(board, { Name = "Pets", Size = UDim2.fromOffset(912, 134), Position = UDim2.fromOffset(4, 270), ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X })
Kit.row(pets, 10, true)
Kit.pad(pets, 5, 5, 8, 12)

local deal: Deal? = nil
local since, quiet = 0, false
local ready: Kit.Button
ready = Kit.button(board, { W = 270, H = 92, Paint = "Lime", Text = "Ready", TextSize = 50, At = UDim2.new(1, -4, 1, 0), Anchor = Vector2.new(1, 1), Name = "Ready" }, function()
	local now = deal
	if now and now.Busy then
		return
	elseif now and (now.Ready or os.clock() - since > HOLD) then
		Net.send("TradeReady", not now.Ready)
	else
		Audio.play("No")
	end
end)
Kit.button(board, { W = 210, H = 92, Paint = "Red", Text = "Cancel", TextSize = 42, At = UDim2.new(0, 4, 1, 0), Anchor = Vector2.new(0, 1), Name = "Stop" }, function()
	desk.Close()
end)
local note = Kit.text(board, { Text = "", Size = 38, Color = Theme.Gold, At = UDim2.new(0, 222, 1, -92), Box = UDim2.fromOffset(410, 92) })

local function chip(parent: Instance, pet: Catch.Pet, size: UDim2, press: (() -> ())?)
	local spot = Kit.new("TextButton", { Name = "Pet" .. pet.Id, Text = "", AutoButtonColor = false, Size = size, ZIndex = 4, Parent = parent })
	local plate = Cards.plate(spot, Cards.rank(pet.Name), 12, { Size = UDim2.fromScale(1, 1), Lip = 5 })
	Cards.animal(plate, pet.Name, pet.Variant, 88, UDim2.new(0.5, 0, 0, 40), true, 4)
	if pet.Size > 1 then
		local kind = Catch.Sizes[pet.Size]
		Kit.text(plate, { Text = kind.Name, Size = 24, Color = Util.hex(kind.Color), X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(6, 1), Box = UDim2.new(1, -8, 0, 26), Z = 6 })
	end
	Kit.text(plate, { Text = Cards.rate(Catch.income(pet)), Size = 29, Color = Theme.Cash, At = UDim2.new(0, 0, 1, -37), Box = UDim2.new(1, 0, 0, 30), Z = 5 })
	PetInfo.hold(spot, pet, press)
	return spot
end

local function vial(parent: Instance, kind: Potions.Kind, count: number, size: UDim2, press: (() -> ())?): TextButton
	local spot = Kit.new("TextButton", { Name = "Potion" .. kind.Key, Text = "", AutoButtonColor = false, Size = size, ZIndex = 4, Parent = parent })
	local plate = Kit.card(spot, Theme.White, 12, 5, { Size = UDim2.fromScale(1, 1), ZIndex = 4 })
	local tone = Util.hex(kind.Color)
	Kit.fade(plate, tone, tone:Lerp(Theme.Ink, 0.35))
	Kit.icon(plate, kind.Icon, 84, UDim2.new(0.5, 0, 0, 42), nil, 5)
	Kit.text(plate, { Text = "x" .. count, Size = 32, At = UDim2.new(0, 0, 1, -38), Box = UDim2.new(1, -8, 0, 32), X = Enum.TextXAlignment.Right, Z = 6 })
	if press then
		spot.Activated:Connect(press)
	end
	return spot
end

local function pour(key: string, count: number)
	Net.send("TradeBottle", key, count)
	Audio.play("Bubble")
end

local function put(id: number)
	Net.send("TradePut", id)
	Audio.play("Put")
end

local function lay(item: Side, rows: { Catch.Pet }, bag: Bag, mine: boolean)
	local sum, after = 0, #rows
	local drinks: { [number]: Potions.Kind } = {}
	for _, kind in Potions.List do
		if bag[kind.Key] then
			after += 1
			drinks[after] = kind
		end
	end
	for index, slot in item.Slots do
		Kit.clear(slot)
		local pet = rows[index]
		if pet then
			sum += Catch.income(pet)
			chip(slot, pet, UDim2.fromScale(1, 1), if mine then function()
				put(pet.Id)
			end else nil)
		elseif drinks[index] then
			local kind = drinks[index]
			vial(slot, kind, bag[kind.Key], UDim2.fromScale(1, 1), if mine then function()
				pour(kind.Key, bag[kind.Key] - 1)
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
	others.Name.TextSize = math.min(36, 400 / math.max(#now.Name, 1))
	lay(ours, mine, now.Bag, true)
	lay(others, now.Theirs, now.Bottles, false)
	local used = #now.Mine
	for _ in now.Bag do
		used += 1
	end
	ours.Check.Visible, others.Check.Visible = now.Ready, now.Other
	Kit.clear(pets)
	local rows = Layout.known(profile.Pets)
	table.sort(rows, function(a, b)
		return Catch.income(a) > Catch.income(b)
	end)
	for index, kind in Potions.List do
		local left = Potions.count(profile, kind.Key) - (now.Bag[kind.Key] or 0)
		if left > 0 then
			vial(pets, kind, left, UDim2.fromOffset(124, 112), function()
				if used >= MOST and not now.Bag[kind.Key] then
					Audio.play("No")
				else
					pour(kind.Key, (now.Bag[kind.Key] or 0) + 1)
				end
			end).LayoutOrder = index - 10
		end
	end
	for index, pet in rows do
		if not table.find(now.Mine, pet.Id) then
			chip(pets, pet, UDim2.fromOffset(124, 112), function()
				if used >= MOST then
					Audio.play("No")
				else
					put(pet.Id)
				end
			end).LayoutOrder = index
		end
	end
	ready.Say(if now.Ready then "Wait" else "Ready")
	ready.Paint(if now.Ready then "Orange" else "Lime")
	swapIcon.Rotation = 0
	if now.Count then
		Kit.tween(swapIcon, now.Count, { Rotation = 360 * now.Count }, Enum.EasingStyle.Linear)
	end
	note.Text = if now.Busy then "Saving the trade..." elseif now.Count then "Trading in " .. now.Count .. "..." elseif now.Ready then "Waiting for them" elseif now.Other then "They are ready!" elseif #now.Mine + #now.Theirs == 0 then "Tap a pet to add it" else ""
end

local function list()
	Kit.clear(people)
	local count = 0
	for _, player in Players:GetPlayers() do
		if player ~= me then
			count += 1
			local can = player:GetAttribute("CanTrade") == true
			local strong = player:GetAttribute("TradeOpen") == true
			can = can and strong
			local root = Kit.card(people, Theme.White, 16, 4, { Name = "Player" .. player.UserId, Size = UDim2.new(1, 0, 0, 92), LayoutOrder = if can then count else count + 100 })
			Kit.fade(root, Theme.Paint.Blue.Top, Theme.Paint.Blue.Face)
			Kit.round(Kit.studs(root, 40, 0.78, 1), 16)
			local face = Kit.card(root, Theme.Soft, 14, 4, { Name = "Face", Size = UDim2.fromOffset(70, 70), Position = UDim2.new(0, 11, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), ZIndex = 3 })
			Kit.round(Kit.new("ImageLabel", { Name = "Head", Size = UDim2.fromScale(1, 1), Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150", ZIndex = 4, Parent = face }), 14)
			local name = player.DisplayName
			Kit.text(root, { Text = name, Size = math.min(38, 420 / math.max(#name, 1)), X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(96, 0), Box = UDim2.new(0, 260, 1, 0) })
			Kit.button(root, { W = 158, H = 72, Paint = if can then "Lime" else "Grey", Text = if can then "Trade" elseif not strong then tostring(Intro.births("Trade")) else "Off", TextSize = 38, Icon = if can then nil else (if strong then nil else "Crown"), IconSize = 50, IconAt = UDim2.fromOffset(32, 32), TextAt = if can or strong then nil else UDim2.fromOffset(46, -1), TextBox = if can or strong then nil else UDim2.new(1, -52, 1, 0), At = UDim2.new(1, -11, 0.5, 0), Anchor = Vector2.new(1, 0.5), Name = "Ask" }, function()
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

function Trade.open()
	if me:GetAttribute("TradeOpen") ~= true then
		Audio.play("No")
		Toast.say("Trading opens at Rebirth " .. Intro.births("Trade"), true)
		return
	end
	list()
	panel.Open()
end

local card = Kit.group("TradeAsk", Vector2.new(1, 0), UDim2.new(1, 460, 0, 0), 390, 150, "Hud", Kit.Top)
card.ZIndex = 38
local sheet = Kit.card(card, Theme.White, 22, 6, { Size = UDim2.fromScale(1, 1) })
Kit.fade(sheet, Theme.Paint.Blue.Top, Theme.Paint.Blue.Face)
Kit.round(Kit.studs(sheet, 40, 0.8, 1), 22)
Kit.icon(card, "Swap", 72, UDim2.fromOffset(38, 34), nil, 6)
local asker = Kit.text(card, { Text = "", Size = 34, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(78, 8), Box = UDim2.fromOffset(302, 50), Z = 6 })
local from, turn = 0, 0
local function away()
	from = 0
	Kit.tween(card, 0.2, { Position = UDim2.new(1, 460, 0, if Kit.Phone then 66 else 140) })
end
Kit.button(card, { W = 178, H = 74, Paint = "Lime", Text = "Trade", TextSize = 38, At = UDim2.fromOffset(12, 64), Name = "Yes", Z = 6 }, function()
	if from ~= 0 then
		Net.send("TradeYes", from)
		away()
	end
end)
Kit.button(card, { W = 178, H = 74, Paint = "Red", Text = "No", TextSize = 38, At = UDim2.fromOffset(200, 64), Name = "No", Z = 6 }, away)

function Trade.start()
	Net.on("TradeAsk", function(id: number, name: string)
		if deal then
			return
		end
		turn += 1
		local mine = turn
		from = id
		asker.Text = name .. " wants to trade"
		asker.TextSize = math.min(34, 560 / #asker.Text)
		card.Position = UDim2.new(1, 460, 0, if Kit.Phone then 66 else 140)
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
				Audio.play("Trade")
				fill()
				desk.Open()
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
			desk.Close()
			quiet = false
			Toast.say(why or "Trade cancelled", not good)
			Audio.play(if good then "Jackpot" else "No")
		end
	end)
	desk.OnClose = function()
		if deal and not quiet then
			Net.send("TradeStop")
		end
	end
	local function again()
		if panel.Shown then
			list()
		end
	end
	Players.PlayerAdded:Connect(again)
	Players.PlayerRemoving:Connect(function()
		task.defer(again)
	end)
	Store.watch(function(_, keys)
		if desk.Shown and deal and (keys.Pets or keys.Potions) then
			fill()
		end
	end)
end

return Trade
