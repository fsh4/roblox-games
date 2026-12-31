--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Layout = require(Shared.Pens)
local Intro = require(Shared.Intro)
local Rules = require(Shared.Potions)
local Util = require(Shared.Util)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Cards = require(script.Parent.Cards)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local PetInfo = require(script.Parent.PetInfo)
local Shine = require(script.Parent.Shine)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

type Answer = { Key: string, Look: number, Good: boolean, Id: number }
type Bottle = { Root: TextButton, Ring: UIStroke, Icon: ImageLabel, Count: TextLabel, Brew: Kit.Button }
type Line = { Root: Frame, Ring: UIStroke, Icon: ImageLabel, Name: TextLabel, Odds: TextLabel }

local Lab = {}
local panel = Modal.new("Lab", "Potion Lab", "Cauldron", 1240, 736)
local body = panel.Body
local LONG, WAIT, REST, MANY = 2.1, 3, 1.5, 60
local picked, chosen = Rules.List[1].Key, 0
local asked, turn, busy = 0, 0, false

local bottles: { [string]: Bottle } = {}
local lines: { Line } = {}
local fill: () -> ()

local middle = Kit.new("Frame", { Name = "Pet", Position = UDim2.fromOffset(330, 4), Size = UDim2.fromOffset(424, 356), ZIndex = 4, Parent = body })
local strip: ScrollingFrame = Kit.scroll(body, { Name = "Strip", Position = UDim2.fromOffset(326, 372), Size = UDim2.fromOffset(432, 142), ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X })
Kit.row(strip, 10, true)
Kit.pad(strip, 6, 6, 8, 14)
local odds = Kit.card(body, Theme.White, 20, 5, { Name = "Odds", Position = UDim2.fromOffset(774, 4), Size = UDim2.fromOffset(406, 626) })
Kit.fade(odds, Theme.Paint.Purple.Top, Theme.Paint.Purple.Face)
Kit.round(Kit.studs(odds, 40, 0.84, 1), 20)
local better = Kit.text(odds, { Text = "", Size = 50, At = UDim2.fromOffset(6, 8), Box = UDim2.new(1, -12, 0, 56), Z = 5 })
for index = 1, 7 do
	local root = Kit.card(odds, Theme.White, 14, 0, { Name = "Line" .. index, Position = UDim2.fromOffset(16, 72 + (index - 1) * 78), Size = UDim2.new(1, -32, 0, 70), ZIndex = 4 })
	lines[index] = {
		Root = root,
		Ring = Kit.stroke(root, 8, Theme.White, true),
		Icon = Kit.icon(root, "Pig:N", 66, UDim2.new(0, 42, 0.5, 0), nil, 5),
		Name = Kit.text(root, { Text = "", Size = 40, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(84, 0), Box = UDim2.new(0, 170, 1, 0), Z = 5 }),
		Odds = Kit.text(root, { Text = "", Size = 40, X = Enum.TextXAlignment.Right, Box = UDim2.new(1, -14, 1, 0), Z = 5 }),
	}
end

local function percent(value: number): string
	local hundred = value * 100
	return string.format(if hundred < 1 then "%.2g%%" elseif hundred % 1 > 0.01 and hundred < 99.95 then "%.1f%%" else "%.0f%%", hundred)
end

local function pet(): Catch.Pet?
	for _, item in Store.Profile.Pets do
		if item.Id == chosen then
			return item
		end
	end
	return nil
end

local go: Kit.Button
go = Kit.button(body, { W = 424, H = 104, Paint = "Lime", Text = "", TextSize = 54, At = UDim2.fromOffset(330, 526), Name = "Use" }, function()
	local item, kind = pet(), Rules.ByKey[picked]
	if busy or os.clock() - asked < WAIT then
		return
	elseif Rules.count(Store.Profile, picked) == 0 then
		Audio.play("No")
		Toast.say("Bring animals home safe to find potions", true)
	elseif not item then
		Audio.play("No")
		Toast.say("Pick a pet", true)
	elseif Rules.chance(kind, item.Variant) <= 0 then
		Audio.play("No")
		Toast.say("This pet needs a stronger potion", true)
	else
		asked = os.clock()
		Audio.play("Bubble")
		Net.send("Potion", picked, item.Id)
	end
end)

local function card(item: Catch.Pet?, say: string?, color: Color3?)
	Kit.clear(middle)
	if not item then
		local empty = Kit.card(middle, Theme.White, 20, 5, { Size = UDim2.fromScale(1, 1) })
		Kit.fade(empty, Theme.Paint.Grey.Top, Theme.Paint.Grey.Face)
		Kit.icon(empty, "Paw", 190, UDim2.new(0.5, 0, 0, 140))
		Kit.text(empty, { Text = "Go for a ride first!", Size = 42, At = UDim2.fromOffset(10, 256), Box = UDim2.new(1, -20, 0, 60) })
		return
	end
	local plate = Cards.plate(middle, Cards.rank(item.Name), 20, { Size = UDim2.fromScale(1, 1) })
	Shine.spin(Kit.art(plate, "Rays", 330, UDim2.new(0.5, 0, 0, 132), Theme.White, 0.5, 2), 0)
	local art = Cards.animal(plate, item.Name, item.Variant, 220, UDim2.new(0.5, 0, 0, 122), true, 4)
	local title = Catch.title(item)
	Cards.title(plate, item, math.min(50, 700 / #title), UDim2.fromOffset(6, 232), UDim2.new(1, -12, 0, 54), nil, 5)
	Kit.text(plate, { Text = say or Cards.rate(Catch.income(item)), Size = 50, Color = color or Theme.Cash, At = UDim2.fromOffset(6, 288), Box = UDim2.new(1, -12, 0, 54), Z = 5 })
	if say then
		Kit.pop(art, 1.4, 0.4)
	end
end

local function chip(item: Catch.Pet, order: number)
	local spot = Kit.new("TextButton", { Name = "Pet" .. item.Id, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(108, 108), LayoutOrder = order, ZIndex = 4, Parent = strip })
	local plate = Cards.plate(spot, Cards.rank(item.Name), 14, { Size = UDim2.fromScale(1, 1), Lip = 5 })
	Kit.round(spot, 14)
	Cards.animal(plate, item.Name, item.Variant, 98, UDim2.fromScale(0.5, 0.48), true, 4)
	Kit.stroke(spot, 9, Theme.Gold, true).Enabled = item.Id == chosen
	PetInfo.hold(spot, item, function()
		if not busy then
			chosen = item.Id
			Audio.play("Click")
			fill()
		end
	end)
end

local function table_(item: Catch.Pet?)
	local kind = Rules.ByKey[picked]
	for index, line in lines do
		local row = kind.Rows[index]
		line.Root.Visible = row ~= nil
		if row then
			local look = Animals.Variants[row.Look]
			local good = item == nil or Rules.up(item.Variant, row.Look)
			line.Root.BackgroundColor3 = if good then Util.hex(look.Color) else Theme.Empty
			line.Ring.Enabled = false
			line.Name.Text = look.Name
			line.Odds.Text = percent(row.Odds)
			line.Name.TextTransparency, line.Odds.TextTransparency = if good then 0 else 0.45, if good then 0 else 0.45
			Icons.set(line.Icon, Icons.animal(if item then item.Name else "Pig", row.Look))
		end
	end
	better.Text = if item then "Better look " .. percent(Rules.chance(kind, item.Variant)) else kind.Name .. " Potion"
end

fill = function()
	if busy then
		return
	end
	local profile = Store.Profile
	for _, kind in Rules.List do
		local item = bottles[kind.Key]
		local count = Rules.count(profile, kind.Key)
		item.Ring.Enabled = kind.Key == picked
		item.Count.Text = "x" .. count
		item.Count.TextColor3 = if count > 0 then Theme.Cash else Theme.Soft
		item.Icon.ImageTransparency = if count > 0 then 0 else 0.35
		item.Brew.Root.Visible = Rules.next(kind.Key) ~= nil
		item.Brew.Paint(if count >= Rules.Need then "Yellow" else "Grey")
	end
	local rows: { any } = Layout.known(profile.Pets)
	table.sort(rows, function(a: any, b: any): boolean
		local x: number, y: number = Catch.income(a), Catch.income(b)
		return if x == y then (a.Id :: number) < (b.Id :: number) else x > y
	end)
	if not pet() then
		chosen = if rows[1] then rows[1].Id else 0
	end
	Kit.clear(strip)
	for index, item in rows do
		if index > MANY then
			break
		end
		chip(item, index)
	end
	local item = pet()
	card(item)
	table_(item)
	local able = item ~= nil and Rules.count(profile, picked) > 0 and Rules.chance(Rules.ByKey[picked], item.Variant) > 0
	go.Say(if Rules.count(profile, picked) == 0 then "None yet" elseif able then "Use 1" else "Too weak")
	go.Paint(if able then "Lime" else "Grey")
end

local function light(index: number)
	for place, line in lines do
		line.Ring.Enabled = place == index
	end
end

local function reveal(answer: Answer)
	asked = 0
	turn += 1
	local mine = turn
	local kind = Rules.ByKey[answer.Key]
	local goal = 1
	for index, row in kind.Rows do
		goal = if row.Look == answer.Look then index else goal
	end
	picked, busy = answer.Key, true
	table_(pet())
	go.Say("...")
	go.Paint("Grey")
	local count = #kind.Rows
	local beats = count * 3 + goal
	for beat = 1, beats do
		if not panel.Shown or turn ~= mine then
			break
		end
		light((beat - 1) % count + 1)
		Audio.play("Reel", 0.9 + 0.5 * beat / beats, 0.8)
		task.wait(LONG * 2 * beat / (beats * (beats + 1)))
	end
	if turn ~= mine then
		return
	end
	light(goal)
	chosen = answer.Id
	if panel.Shown then
		card(pet(), if answer.Good then "New look!" else "Kept its look", if answer.Good then Theme.Gold else Theme.Soft)
		Kit.pop(lines[goal].Root, 1.12, 0.3)
		Audio.play(if answer.Good then "Jackpot" else "Put")
		task.wait(REST)
	elseif answer.Good then
		local item = pet()
		Toast.say("New look: " .. (if item then Catch.title(item) else Animals.Variants[answer.Look].Name))
	end
	if turn == mine then
		busy = false
		fill()
	end
end

for index, kind in Rules.List do
	local root = Kit.new("TextButton", { Name = kind.Key, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(4, 4 + (index - 1) * 158), Size = UDim2.fromOffset(306, 148), ZIndex = 4, Parent = body })
	local plate = Kit.card(root, Theme.White, 18, 5, { Size = UDim2.fromScale(1, 1), ZIndex = 4 })
	local tone = Util.hex(kind.Color)
	Kit.fade(plate, tone, tone:Lerp(Theme.Ink, 0.35))
	Kit.round(root, 18)
	Kit.round(Kit.studs(plate, 40, 0.84, 4), 18)
	local ring = Kit.stroke(root, 10, Theme.Gold, true)
	local icon = Kit.icon(plate, kind.Icon, 128, UDim2.fromOffset(66, 72), nil, 6)
	Kit.text(plate, { Text = kind.Name, Size = 42, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(130, 8), Box = UDim2.fromOffset(172, 46), Z = 6 })
	local count = Kit.text(plate, { Text = "", Size = 46, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(130, 72), Box = UDim2.fromOffset(70, 60), Z = 6 })
	local after = Rules.next(kind.Key)
	local brew = Kit.button(plate, { W = 104, H = 68, Paint = "Grey", Text = Rules.Need .. ">1", TextSize = 34, TextX = Enum.TextXAlignment.Left, TextAt = UDim2.fromOffset(8, -1), Icon = if after then after.Icon else kind.Icon, IconSize = 52, IconAt = UDim2.fromOffset(80, 31), At = UDim2.fromOffset(194, 68), Name = "Brew", Z = 6 }, function()
		if busy then
			return
		elseif Rules.count(Store.Profile, kind.Key) < Rules.Need then
			Audio.play("No")
			Toast.say(Rules.Need .. " " .. kind.Name .. " make 1 " .. (if after then after.Name else kind.Name), true)
			return
		end
		Net.send("Brew", kind.Key)
	end)
	bottles[kind.Key] = { Root = root, Ring = ring, Icon = icon, Count = count, Brew = brew }
	root.Activated:Connect(function()
		if not busy then
			picked = kind.Key
			Audio.play("Click")
			fill()
		end
	end)
end

function Lab.can(): boolean
	return Intro.on(Store.Profile, "Potion")
end

function Lab.open(id: number?)
	if not Lab.can() then
		Audio.play("No")
		Toast.say("The Potion Lab opens at Rebirth " .. Rules.Births, true)
		return
	end
	chosen = id or chosen
	if Rules.count(Store.Profile, picked) == 0 then
		for _, kind in Rules.List do
			picked = if Rules.count(Store.Profile, kind.Key) > 0 then kind.Key else picked
		end
	end
	fill()
	strip.CanvasPosition = Vector2.zero
	panel.Open()
end

function Lab.start()
	Net.on("Potion", reveal)
	Net.on("Brewed", function(key: string)
		picked = key
		Audio.play("Quest")
		Toast.say("You brewed a " .. Rules.ByKey[key].Name .. " Potion!")
		fill()
		Kit.pop(bottles[key].Icon, 1.4, 0.35)
	end)
	Net.on("Bottle", function(key: string)
		Audio.play("Bubble")
		Toast.say("You found a " .. Rules.ByKey[key].Name .. " Potion!")
	end)
	Store.watch(function(_, keys)
		if panel.Shown and (keys.Pets or keys.Potions) then
			fill()
		end
	end)
end

return Lab
