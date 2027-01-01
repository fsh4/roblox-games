--!strict
local DataStoreService = game:GetService("DataStoreService")
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Bubbles = require(Shared.Bubbles)
local Catch = require(Shared.Catch)
local Config = require(Shared.Config)
local Gloves = require(Shared.Gloves)
local Herd = require(Shared.Herd)
local Layout = require(Shared.Pens)
local Bottles = require(Shared.Potions)
local Powers = require(Shared.Powers)
local Rebirth = require(Shared.Rebirth)
local Stampede = require(Shared.Stampede)
local Worlds = require(Shared.Worlds)
local Boards = require(script.Parent.Boards)
local Calls = require(script.Parent.Calls)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Naps = require(script.Parent.Naps)
local Pens = require(script.Parent.Pens)
local Perks = require(script.Parent.Perks)
local Potions = require(script.Parent.Potions)
local Runs = require(script.Parent.Runs)
local Tell = require(script.Parent.Tell)
local Train = require(script.Parent.Train)

type Act = { All: boolean?, Do: (Player, Player, any, any, any) -> any }

local Admin = {}
local LOOSE = { 2, 5, 3 }
local AGAIN, KEEP, STRIKES, FAST = 120, 300, 3, 8
local trusted: { [Player]: number } = {}
local strikes: { [Player]: number } = {}
local known: { [Player]: boolean } = {}
local spent: { [Player]: { At: number, Count: number } } = {}
local history: { string } = {}
local unsaved: { string } = {}
local serial = 100000

local function rank(player: Player): number
	if player.UserId <= 0 then
		return 0
	end
	local ok, groups = pcall(function()
		return GroupService:GetGroupsAsync(player.UserId)
	end)
	if ok and type(groups) == "table" then
		for _, row in groups do
			if row.Id == Powers.Group then
				return row.Rank
			end
		end
	end
	return 0
end
Admin.rank = rank

local function check(player: Player)
	local allowed = rank(player) >= Powers.Rank
	if not player.Parent then
		return
	end
	trusted[player] = if allowed then os.clock() else nil
	known[player] = known[player] or allowed
end

local function may(player: Player): boolean
	local at = trusted[player]
	return at ~= nil and os.clock() - at < AGAIN * 2.5 and player.Parent == Players
end

local function whole(value: any, low: number, high: number): number?
	if type(value) ~= "number" or value ~= value or value < low or value > high then
		return nil
	end
	return math.floor(value)
end

local function log(player: Player, text: string)
	local line = os.date("!%m-%d %H:%M ", os.time()) .. player.Name .. ": " .. text
	table.insert(history, 1, line)
	history[61] = nil
	table.insert(unsaved, os.time() .. " " .. player.UserId .. " " .. player.Name .. " " .. text)
	print("[Admin] " .. line)
end

local function save()
	if #unsaved == 0 then
		return
	end
	local batch = unsaved
	unsaved = {}
	local ok = pcall(function()
		DataStoreService:GetDataStore("AdminLog"):UpdateAsync("log", function(old: any)
			local list = if type(old) == "table" then old else {}
			for _, line in batch do
				table.insert(list, line)
			end
			while #list > KEEP do
				table.remove(list, 1)
			end
			return list
		end)
	end)
	if not ok then
		for _, line in unsaved do
			table.insert(batch, line)
		end
		unsaved = batch
	end
end

local function kind(name: any, variant: any): (string?, number)
	if type(name) ~= "string" or not Animals.ByName[name] or Animals.hidden(name) then
		return nil, 1
	end
	return name, whole(variant, 1, #Animals.Variants) or 1
end

local function refresh(player: Player, more: { [string]: any }?)
	local patch = more or {}
	patch.Max = Runs.max(player)
	Pens.changed(player, patch)
	Runs.stats(player)
end

local acts: { [string]: Act } = {}

acts.Luck = { All = true, Do = function(_, who, times, minutes): any
	local x, m = whole(times, 1, Powers.Most), whole(minutes, 1, 120)
	if not x or not m then
		return nil
	end
	x = math.min(x, 100)
	Perks.lift(who, x, m * 60)
	return "luck x" .. x .. " for " .. m .. " min"
end }

acts.Coins = { All = true, Do = function(_, who, amount): any
	local value = whole(amount, 1, Powers.Most)
	if not value then
		return nil
	end
	Money.add(who, value, "Admin")
	Money.tell(who)
	return "+" .. value .. " coins"
end }

acts.SetCoins = { Do = function(_, who, amount): any
	local value, profile = whole(amount, 0, Powers.Most), Data.get(who)
	if not value or not profile then
		return nil
	end
	Money.settle(who)
	profile.Coins = value
	Money.tell(who)
	return "coins = " .. value
end }

acts.SetGrip = { Do = function(_, who, amount): any
	local value, profile = whole(amount, 0, 1e9), Data.get(who)
	if not value or not profile then
		return nil
	end
	profile.Trained = value
	refresh(who, { Trained = value })
	return "trained grip = " .. value
end }

acts.SetBest = { Do = function(_, who, amount): any
	local value, profile = whole(amount, 0, 500000), Data.get(who)
	if not value or not profile then
		return nil
	end
	profile.Best = value
	refresh(who, { Best = value })
	Runs.offer(who)
	return "best = " .. value .. " m"
end }

acts.SetRebirths = { Do = function(_, who, amount): any
	local value, profile = whole(amount, 0, Rebirth.Most), Data.get(who)
	if not value or not profile then
		return nil
	end
	Money.settle(who)
	profile.Rebirths = value
	who:SetAttribute("Rebirths", value)
	refresh(who, { Rebirths = value })
	return "rebirths = " .. value
end }

acts.SetSlots = { Do = function(_, who, amount): any
	local value, profile = whole(amount, Config.Pen.First, 60), Data.get(who)
	if not value or not profile then
		return nil
	end
	value = math.max(value, Layout.placed(profile.Pets))
	local slots = Config.Pen.First
	while slots < value and Layout.price(slots) do
		slots = Layout.grow(slots)
	end
	profile.Slots = slots
	refresh(who, { Built = slots })
	return "pen slots = " .. slots
end }

acts.SetBar = { Do = function(_, who, amount): any
	local value, profile = whole(amount, 1, #Config.Train.Gain), Data.get(who)
	if not value or not profile then
		return nil
	end
	profile.Bar = value
	who:SetAttribute("Bar", value)
	Money.tell(who, { Bar = value })
	return "train bar = " .. value
end }

acts.Gloves = { Do = function(_, who): any
	local profile = Data.get(who)
	if not profile then
		return nil
	end
	for _, glove in Gloves.List do
		profile.Gloves[glove.Id] = true
	end
	Money.tell(who, { Gloves = profile.Gloves })
	return "all gloves"
end }

acts.Boost = { All = true, Do = function(_, who, name, minutes): any
	local m = whole(minutes, 1, 360)
	if (name ~= "Luck" and name ~= "Coins") or not m then
		return nil
	end
	Perks.give(who, name, m)
	Money.tell(who)
	return "2x " .. name .. " for " .. m .. " min"
end }

local function secret(who: Player): any
	local profile = Data.get(who)
	if not profile or profile.Held then
		return nil
	end
	local info = Animals.Secret
	for _, pet in profile.Pets do
		if pet.Name == info.Name then
			return nil
		end
	end
	local best, caught = profile.Luckiest, profile.Caught
	Pens.add(who, { Id = profile.NextId, Name = info.Name, Variant = 1, Size = 1, Odds = 2 })
	profile.Luckiest, profile.Caught = best, caught
	profile.NextId += 1
	refresh(who)
	Tell.to(who, "Toast", "You got a " .. info.Show .. "!")
	return "pet " .. info.Name
end

acts.Pet = { All = true, Do = function(_, who, name, variant, size): any
	if name == Animals.Secret.Name then
		return secret(who)
	end
	local animal, skin = kind(name, variant)
	local big, profile = whole(size, 1, #Catch.Sizes), Data.get(who)
	if not animal or not big or not profile then
		return nil
	end
	local best = profile.Luckiest
	Pens.add(who, { Id = profile.NextId, Name = animal, Variant = skin, Size = big, Odds = Catch.odds(animal, skin, big, math.max(1, Worlds.Index[Animals.ByName[animal].World] or 1)) })
	profile.Luckiest = best
	profile.NextId += 1
	profile.Tails[animal] = bit32.bor(profile.Tails[animal] or 0, bit32.lshift(1, skin - 1))
	refresh(who, { Tails = profile.Tails })
	Tell.to(who, "Toast", "You got a " .. Animals.title(animal, skin) .. "!")
	return "pet " .. Animals.title(animal, skin) .. " size " .. big
end }

acts.Potion = { All = true, Do = function(_, who, key, count): any
	local many, profile = whole(count, 1, Bottles.Most), Data.get(who)
	if type(key) ~= "string" or not Bottles.ByKey[key] or not many or not profile or profile.Held then
		return nil
	end
	local fits = math.min(many, Bottles.Most - Bottles.count(profile, key))
	if not Potions.add(profile, key, fits) then
		return nil
	end
	Potions.send(who)
	Tell.to(who, "Toast", "You got " .. fits .. " " .. Bottles.ByKey[key].Name .. " Potion" .. (if fits == 1 then "!" else "s!"))
	return "potion " .. key .. " x" .. fits
end }

acts.Start = { All = true, Do = function(_, who, name, variant): any
	local animal, skin = kind(name, variant)
	local list = Runs.Offers[who]
	if not animal or not list or Runs.Live[who] then
		return nil
	end
	list[1].Name, list[1].Variant = animal, skin
	Tell.to(who, "Offer", list)
	return "start animal " .. Animals.title(animal, skin)
end }

acts.Road = { All = true, Do = function(_, who, name, variant): any
	local animal, skin = kind(name, variant)
	local run = Runs.Live[who]
	if not animal or not run or run.Lead or run.Over then
		return nil
	end
	serial += 1
	run.Extra[serial] = { Name = animal, Variant = skin }
	Tell.to(who, "Spawn", serial, animal, skin)
	return "road animal " .. Animals.title(animal, skin)
end }

acts.Bubble = { All = true, Do = function(_, who, step): any
	local index = whole(step, 1, #Bubbles.Kinds)
	return if index and Train.bubble(who, index) then "bubble x" .. Bubbles.Kinds[index].Times else nil
end }

acts.Steady = { Do = function(_, who, on): any
	who:SetAttribute("Steady", if on == true then true else nil)
	return "endless grip " .. (if on == true then "on" else "off")
end }

acts.Kick = { Do = function(player, who): any
	if who == player or may(who) then
		return nil
	end
	who:Kick("An admin removed you from this server.")
	return "kick"
end }

acts.Wipe = { Do = function(player, who, word): any
	if word ~= "RESET" or (may(who) and who ~= player) then
		return nil
	end
	if not Runs.drop(who) then
		return nil
	end
	local id, name = who.UserId, who.Name
	if not Data.reset(who) then
		who:Kick("The data reset did not finish. Please rejoin.")
		return nil
	end
	who:Kick("Your data was reset. Rejoin to start from the beginning.")
	task.spawn(Boards.forget, id)
	return string.format("FULL DATA RESET %s (%d)", name, id)
end }

local server: { [string]: (Player, any, any, any) -> any } = {}

function server.Event(_, which, seconds, wide): any
	local index, span = whole(which, 1, #Stampede.Kinds), whole(seconds, 30, 1800)
	if not index or not span or type(wide) ~= "boolean" or not Calls.begin(index, span, wide) then
		return nil
	end
	return Stampede.Kinds[index].Name .. " for " .. span .. " s" .. (if wide then " in all servers" else "")
end

function server.EventStop(_, which, wide): any
	local index = whole(which, 1, #Stampede.Kinds)
	if not index or type(wide) ~= "boolean" or not Calls.stop(index, wide) then
		return nil
	end
	return Stampede.Kinds[index].Name .. " stopped" .. (if wide then " in all servers" else "")
end

function server.Quiet(_, wide): any
	return if type(wide) == "boolean" and Calls.quiet(wide) then "no events for 15 min" .. (if wide then " in all servers" else "") else nil
end

function server.Clear(_, wide): any
	return if type(wide) == "boolean" and Calls.normal(wide) then "events back to the calendar" .. (if wide then " in all servers" else "") else nil
end

function server.AllLuck(_, times, minutes): any
	local x, m = whole(times, 1, 100), whole(minutes, 1, 120)
	if not x or not m then
		return nil
	end
	Perks.lift(nil, x, m * 60)
	Tell.all("Toast", if x > 1 then "Server luck x" .. x .. " for " .. m .. " min!" else "Server luck is back to normal")
	return "server luck x" .. x .. " for " .. m .. " min"
end

function server.Release(_): any
	local loose: number = 0
	for rider, run in Runs.Live do
		if run.Lead or run.Over then
			continue
		end
		local pool = Herd.Pools[Worlds.at(run.S)]
		for _ = 1, 3 do
			local entry = pool[math.random(1, #pool)]
			local variant = LOOSE[math.random(1, #LOOSE)]
			serial += 1
			run.Extra[serial] = { Name = entry.Name, Variant = variant }
			Tell.to(rider, "Spawn", serial, entry.Name, variant)
			loose = loose + 1
		end
	end
	return if loose > 0 then string.format("released %d animals", loose :: number) else nil
end

function server.Nap(_): any
	return if Naps.now() then "sleeping animal placed" else nil
end

function server.Say(player, text): any
	if type(text) ~= "string" or #text < 1 or #text > 160 or not utf8.len(text) then
		return nil
	end
	local ok, clean = pcall(function()
		return TextService:FilterStringAsync(text, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	if not ok or type(clean) ~= "string" then
		return nil
	end
	Tell.all("Say", clean, player.UserId, player.DisplayName)
	return "said " .. clean
end

local function quick(player: Player): boolean
	local now = os.clock()
	local row = spent[player]
	if not row or now - row.At > 1 then
		row = { At = now, Count = 0 }
		spent[player] = row
	end
	row.Count += 1
	return row.Count <= FAST
end

local function view(player: Player)
	local rows = {}
	for _, other in Players:GetPlayers() do
		local profile = Data.get(other)
		if profile then
			table.insert(rows, {
				Id = other.UserId, Name = other.DisplayName, Coins = profile.Coins, Trained = math.floor(profile.Trained), Best = profile.Best, Rebirths = profile.Rebirths, Slots = profile.Slots, Bar = profile.Bar,
				Luck = Perks.luck(other), Pets = #profile.Pets, Riding = Runs.Live[other] ~= nil, Steady = other:GetAttribute("Steady") == true,
			})
		end
	end
	Tell.to(player, "Admin", { Players = rows, Log = history })
end

function Admin.act(player: Player, name: any, target: any, a: any, b: any, c: any)
	if not may(player) then
		strikes[player] = (strikes[player] or 0) + 1
		warn("[Admin] refused " .. player.Name)
		if strikes[player] >= STRIKES and not known[player] then
			player:Kick("Kicked.")
		end
		return
	end
	if type(name) ~= "string" or not quick(player) then
		return
	end
	if name == "Look" then
		view(player)
		return
	end
	local done, who = nil :: any, ""
	local wide = server[name]
	local act = acts[name]
	if wide then
		done = wide(player, a, b, c)
	elseif act then
		local list: { Player } = {}
		if target == "All" and act.All then
			list = Players:GetPlayers()
			who = "everyone"
		elseif type(target) == "number" then
			local found = Players:GetPlayerByUserId(target)
			if found then
				list = { found }
				who = found.Name
			end
		end
		for _, other in list do
			if Data.live(other) or name == "Kick" then
				done = act.Do(player, other, a, b, c) or done
			end
		end
	end
	if done then
		log(player, (if who ~= "" then who .. ": " else "") .. done)
	end
	Tell.to(player, "AdminDone", done ~= nil, done or "That did not work")
	view(player)
end

function Admin.start()
	local function join(player: Player)
		task.spawn(check, player)
	end
	for _, player in Players:GetPlayers() do
		join(player)
	end
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(function(player)
		trusted[player], strikes[player], spent[player], known[player] = nil, nil, nil, nil
	end)
	local command = Instance.new("TextChatCommand")
	command.Name = "AdminMenuCommand"
	command.PrimaryAlias = ";menu"
	command.AutocompleteVisible = false
	command.Triggered:Connect(function(source, message)
		if not source or not message:lower():match("^;menu%s*$") then
			return
		end
		local player = Players:GetPlayerByUserId(source.UserId)
		if player and may(player) then
			Tell.to(player, "OpenAdminMenu")
		end
	end)
	command.Parent = game:GetService("TextChatService")
	Tell.on("Admin", Admin.act)
	task.spawn(function()
		while true do
			task.wait(AGAIN)
			for _, player in Players:GetPlayers() do
				if known[player] then
					task.spawn(check, player)
				end
			end
			save()
		end
	end)
	game:BindToClose(save)
end

return Admin
