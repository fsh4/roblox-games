--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Config = require(Shared.Config)
local EggRules = require(Shared.Eggs)
local Rules = require(Shared.Heist)
local Intro = require(Shared.Intro)
local Stampede = require(Shared.Stampede)
local Util = require(Shared.Util)
local Data = require(script.Parent.Data)
local Eggs = require(script.Parent.Eggs)
local Money = require(script.Parent.Money)
local Perks = require(script.Parent.Perks)
local Tell = require(script.Parent.Tell)

type Thief = { Egg: boolean, Far: number, Spot: Vector3?, Turn: number, Caught: number, In: number, Last: Vector3?, At: number }

local Heist = {}
local STEP, SLACK, LEAP = 0.1, 1.35, 9
local FLAT = Vector3.new(1, 0, 1)
local BUSY = { "PetThrow", "JarThrow", "Running", "Training", "Tugging", "Racing" }
local thieves: { [Player]: Thief } = {}
local won: { [Player]: number } = {}
local dice = Random.new()
local serial: number?
local began = 0

local function now(): number
	return workspace:GetServerTimeNow()
end

local function body(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or root.Anchored then
		return nil
	end
	for _, key in BUSY do
		if player:GetAttribute(key) then
			return nil
		end
	end
	return root
end

local function drop(player: Player)
	thieves[player] = nil
	if player:GetAttribute("HeistEgg") then
		player:SetAttribute("HeistEgg", nil)
	end
end

local function home(player: Player)
	local character = player.Character
	if character then
		character:PivotTo(Rules.home(player.UserId))
	end
end

local function prize(player: Player, count: number)
	local profile = Data.get(player)
	if not profile or not Data.live(player) then
		return
	end
	if count == 1 then
		local amount = Rules.pay(Money.rate(player))
		Money.add(player, amount, "Heist")
		Money.tell(player)
		Tell.to(player, "HeistWin", count, "+" .. Util.short(amount) .. " coins")
	elseif count == 2 then
		Perks.give(player, "Luck", Rules.Minutes)
		Tell.to(player, "HeistWin", count, "2x Luck for " .. Rules.Minutes .. " minutes")
	elseif Eggs.free(player, profile) then
		local egg = EggRules.List[4]
		local name, world = EggRules.pick(dice, egg, profile.Best)
		Tell.to(player, "HeistWin", count, "It is hatching!")
		task.delay(1.6, function()
			local still = Data.get(player)
			if player.Parent == Players and still and Data.live(player) and Eggs.free(player, still) then
				Eggs.give(player, still, Catch.open(dice, still.NextId, name, 1, world, egg.Luck, false, egg.Skin), egg.Key)
			else
				Perks.give(player, "Luck", Rules.Minutes * 2)
			end
		end)
	else
		Perks.give(player, "Luck", Rules.Minutes * 2)
		Tell.to(player, "HeistWin", count, "2x Luck for " .. Rules.Minutes * 2 .. " minutes")
	end
end

local function grab(player: Player, id: any)
	local thief = thieves[player]
	local root = body(player)
	if not serial or id ~= serial or not thief or thief.Egg or not root or (won[player] or 0) >= Rules.Most or not Rules.near(root.CFrame.Position) then
		return
	end
	local need = (Rules.Nest - Rules.Reach - Rules.Line) / (Config.Sneak * SLACK)
	if os.clock() - thief.In < need or thief.Far > Rules.Line + 6 then
		drop(player)
		home(player)
		Tell.to(player, "Toast", "Start from the line!", true)
		return
	end
	thief.Egg = true
	player:SetAttribute("HeistEgg", true)
end

local function watch(player: Player, id: number)
	local root = body(player)
	if not root or (won[player] or 0) >= Rules.Most or not Intro.on(Data.get(player), "Shop") then
		drop(player)
		return
	end
	local at = root.CFrame.Position * FLAT
	local thief = thieves[player]
	local clock = os.clock()
	if not Rules.inside(at) then
		local fair = thief ~= nil and (at - (thief.Last or at)).Magnitude <= (clock - thief.At) * Config.Sneak * SLACK + LEAP
		if thief and thief.Egg and fair and at.Z < Rules.Line and at.Z > Rules.Line - 14 and math.abs(at.X) <= Rules.Half + 8 then
			drop(player)
			won[player] = (won[player] or 0) + 1
			player:SetAttribute("HeistWon", won[player])
			prize(player, won[player])
		else
			drop(player)
		end
		return
	end
	if not thief then
		thief = { Egg = false, Far = at.Z, Spot = nil, Turn = 0, Caught = 0, In = clock, Last = at, At = clock }
		thieves[player] = thief :: Thief
	end
	local me = thief :: Thief
	local last = me.Last or at
	if (at - last).Magnitude > (clock - me.At) * Config.Sneak * SLACK + LEAP then
		drop(player)
		home(player)
		return
	end
	me.Last, me.At = at, clock
	local state, since, turn = Rules.at(id, now() - began)
	if state ~= "Look" or since < Rules.Grace then
		me.Spot = nil
		return
	end
	if not me.Spot or me.Turn ~= turn then
		me.Spot, me.Turn = at, turn
	elseif (at - (me.Spot :: Vector3)).Magnitude > Rules.Budge and me.Caught ~= turn then
		me.Caught = turn
		drop(player)
		home(player)
		Tell.to(player, "HeistSeen", id)
	end
end

local function clear()
	serial = nil
	for player in table.clone(thieves) do
		drop(player)
	end
	for player in won do
		player:SetAttribute("HeistWon", nil)
	end
	table.clear(won)
	workspace:SetAttribute("HeistId", nil)
	workspace:SetAttribute("HeistFrom", nil)
end

local function open(found: Stampede.Live)
	serial, began = found.Id, now()
	workspace:SetAttribute("HeistFrom", began)
	workspace:SetAttribute("HeistId", found.Id)
	while true do
		task.wait(STEP)
		local still = Stampede.find(now(), Stampede.Heist)
		if not still or still.Id ~= found.Id then
			break
		end
		for _, player in Players:GetPlayers() do
			watch(player, found.Id)
		end
	end
	clear()
end

function Heist.start()
	Tell.on("HeistGrab", grab)
	Players.PlayerRemoving:Connect(function(player)
		thieves[player] = nil
		won[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local found = Stampede.find(now(), Stampede.Heist)
			if found and found.Left > 10 then
				local ok, problem = pcall(open, found)
				if not ok then
					warn(problem)
					clear()
				end
			end
		end
	end)
end

return Heist
