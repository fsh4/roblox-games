--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Intro = require(Shared.Intro)
local Rebirth = require(Shared.Rebirth)
local Rules = require(Shared.Goals)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Shine = require(script.Parent.Shine)
local Spray = require(script.Parent.Spray)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Goal = {}
Goal.Go = nil :: ((string) -> ())?
local WIDE, HIGH, ART = 470, 112, 104
local REST, HOLD, AGAIN = 1.1, 1.5, 3

local root = Kit.group("Goal", Vector2.new(1, 0), UDim2.new(1, -14, 0, if Kit.Phone then 66 else 74), WIDE, HIGH)
root.Visible = false
Goal.Root = root
local art = Kit.icon(root, "Hand", ART, UDim2.new(1, -ART / 2, 0.5, 0), nil, 4)
local title = Kit.text(root, { Text = "", Size = 42, X = Enum.TextXAlignment.Right, At = UDim2.fromOffset(-140, 0), Box = UDim2.fromOffset(WIDE - ART + 128, 46), Z = 4, Name = "Title" })
local bar = Kit.bar(root, 220, 38, UDim2.new(1, -ART - 232, 0, 54), Theme.Cash)
local count = Kit.text(bar.Root, { Text = "", Size = 32, Z = 6, Name = "Count" })
local prize = Kit.text(root, { Text = "", Size = 38, Color = Theme.Gold, X = Enum.TextXAlignment.Right, At = UDim2.fromOffset(-164, 52), Box = UDim2.fromOffset(WIDE - ART - 232 + 118, 42), Z = 4, Name = "Prize" })
prize.AnchorPoint, prize.Position = Vector2.new(1, 0), UDim2.new(1, -ART - 246, 0, 52)
prize.Size, prize.AutomaticSize = UDim2.fromOffset(0, 42), Enum.AutomaticSize.X
Kit.icon(prize, "Coin", 44, UDim2.new(0, -28, 0.5, 0), nil, 4)
local press = Kit.new("TextButton", { Name = "Press", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = root })
press.Activated:Connect(function()
	local goal = Rules.List[(Store.Profile and Store.Profile.Goal) or 0]
	if goal and Goal.Go then
		Goal.Go(goal.Kind)
	end
end)

local shown, open, line = 0, false, ""
local wait, busy, asked = 0, 0, 0

local function short(value: number): string
	return if value >= 10000 then Util.short(value) else Util.comma(value)
end

local function face(profile: any, goal: Rules.Goal): (string, number, number)
	local step = if goal.Kind == "Rebirths" then Rebirth.step(profile.Rebirths) else nil
	if not step or profile.Rebirths >= goal.Need then
		return goal.Text, math.min(profile.Have or 0, goal.Need), goal.Need
	end
	local world, coins = Worlds.List[step.World], Store.coins()
	if profile.Best < world.From then
		return "Reach " .. world.Show, math.floor(profile.Best), world.From
	elseif coins < step.Coins then
		return "Save " .. Util.short(step.Coins) .. " coins", math.floor(coins), step.Coins
	end
	return "You can Rebirth now!", 1, 1
end

local function draw(profile: any)
	local goal = Rules.List[profile.Goal or 0]
	if not goal then
		return
	end
	local text, have, need = face(profile, goal)
	if shown ~= profile.Goal or line ~= text then
		shown, line = profile.Goal, text
		Icons.set(art, goal.Icon)
		title.Text = text
		title.TextColor3 = Theme.White
		bar.Set(have / need)
		if root.Visible then
			Kit.pop(root, 0.6)
		end
	else
		bar.Fill.Visible = have > 0
		Kit.tween(bar.Fill, 0.4, { Size = UDim2.fromScale(math.max(have / need, 0.02), 1) })
	end
	count.Text = if need == 1 and goal.Kind == "Rebirths" then "Ready" else short(have) .. " / " .. short(need)
	prize.Text = "+" .. Util.short(Rules.pay(goal, profile.Income or 0))
end

local function won(row: any)
	busy = HOLD
	bar.Set(1)
	title.Text = "Done!"
	title.TextColor3 = Theme.Cash
	Kit.pop(root, 1.35, 0.5)
	Spray.coins(art)
	Audio.play("Quest")
	Audio.play("Coins", 1, 0.7)
	if row.Luck then
		Toast.calm("Goal done! 2x luck for " .. row.Luck .. " minutes")
	end
end

function Goal.show(on: boolean)
	local goal = Rules.List[(Store.Profile and Store.Profile.Goal) or 0]
	open = on and goal ~= nil and Intro.on(Store.Profile, "Goal") and (goal.Kind ~= "Hatched" or Intro.on(Store.Profile, "Nest"))
	root.Visible = open
	wait = REST
end

local beat = 0
function Goal.step(dt: number)
	local profile = Store.Profile
	if not open or not profile then
		return
	end
	beat += dt
	if beat > 1 and busy <= 0 then
		beat = 0
		local now = Rules.List[profile.Goal or 0]
		if now and now.Kind == "Rebirths" then
			draw(profile)
		end
	end
	if busy > 0 then
		busy -= dt
		if busy <= 0 then
			draw(profile)
			wait = 0.5
		end
		return
	end
	local goal = Rules.List[profile.Goal or 0]
	if not goal then
		root.Visible = false
		return
	end
	if (profile.Have or 0) >= goal.Need then
		wait -= dt
		if wait <= 0 and os.clock() - asked > AGAIN then
			asked = os.clock()
			Net.send("Goal")
		end
	end
end

function Goal.start()
	Shine.wag(art, function()
		return busy > 0
	end, 0)
	Store.watch(function(profile, keys)
		if keys.GoalWon then
			asked = 0
			won(profile.GoalWon)
		elseif busy <= 0 then
			draw(profile)
		end
	end)
end

return Goal
