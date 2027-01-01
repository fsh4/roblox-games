local out = {}
local function say(...)
	table.insert(out, table.concat({ ... }, " "))
end
local function try(name, fn)
	local ok, result = pcall(fn)
	say((if ok then "ok   " else "FAIL ") .. name .. ": " .. tostring(result))
end
local RS, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local Shared = RS.Shared
try("potions", function()
	local Potions = require(Shared.Potions)
	local tally = {}
	for _, kind in Potions.List do
		local sum = 0
		for _, row in kind.Rows do
			sum += row.Odds
		end
		assert(math.abs(sum - 1) < 1e-6, kind.Key .. " odds " .. sum)
		for _ = 1, 2000 do
			assert(Potions.roll(kind, math.random()) > 1, kind.Key)
		end
		table.insert(tally, kind.Key)
	end
	return table.concat(tally, " ")
end)
try("bubble bath", function()
	local Stampede, Mutate, Rift, Potions = require(Shared.Stampede), require(Shared.Mutate), require(Shared.Rift), require(Shared.Potions)
	assert(Stampede.Kinds[Stampede.Bath].Name == "Bubble Bath")
	assert(Mutate.tries(1, Mutate.Rich) == 1 and Mutate.tries(1e6, Mutate.Rich) == 7)
	local name = Rift.call(Random.new(1), 5, Rift.From + 9000, 60, 100)
	assert(name == Rift.Pet, "sure star")
	local Story = require(Shared.Story)
	local told = Story.call(Random.new(1), Story.Star, Story.Need, Story.Sure, 1)
	assert(told == Story.Pet, "sure last page")
	assert(Story.passed(Story.place(1)) == 1, "first page")
	assert(Potions.gap(0.5) > 0)
	return name
end)
try("shared counter", function()
	local store = game:GetService("DataStoreService"):GetDataStore("ExistTest")
	local after = store:UpdateAsync("s1", function(old)
		local book = if type(old) == "table" then old else {}
		book["1.1.1"] = (book["1.1.1"] or 0) + 1
		return book
	end)
	assert(store:GetAsync("s1")["1.1.1"] == after["1.1.1"], "read back")
	return after["1.1.1"]
end)
try("models", function()
	local rigs, n, bad = require(Shared.Data.AnimalRigs), 0, {}
	local Animals = require(Shared.Animals)
	for name, rig in rigs do
		local folder = RS.Models:FindFirstChild("A_" .. name)
		for key in rig.parts do
			n += 1
			for _, suffix in { "", "_G", "_D", "_R", "_C", "_L", "_X" } do
				local mesh = folder and folder:FindFirstChild(key .. suffix)
				if not mesh and (suffix == "" or string.sub(key, 1, 4) ~= "Eyes" and not Animals.hidden(name)) then
					table.insert(bad, name .. "." .. key .. suffix)
				end
			end
		end
	end
	assert(#bad == 0, table.concat(bad, ", "))
	return n .. " parts"
end)
try("mesh ids", function()
	local n, empty = 0, 0
	for _, item in game:GetDescendants() do
		if item:IsA("MeshPart") then
			n += 1
			if item.MeshId == "" then
				empty += 1
			end
		end
	end
	assert(empty == 0, empty .. " empty")
	return n .. " mesh parts"
end)
try("server modules", function()
	for _, name in { "ProfileStore", "Ledger", "Perks", "Social", "Quests", "Rebirths", "Codes", "Trade", "Notify", "Admin", "Data", "Badges", "Tell", "Money", "Pens", "Runs", "Shop", "Hub", "Boards", "Characters", "Track" } do
		require(SSS.Server[name])
	end
	return "loaded"
end)
try("real save sessions", function()
	local Saves = require(SSS.Server.ProfileStore)
	local store = Saves.New("probe_v16", { Coins = 0 })
	local key = "probe" .. math.random(1, 1e9)
	local box = store:StartSessionAsync(key)
	assert(box and box:IsActive(), "no session")
	box.Data.Coins = 77
	box:EndSession()
	local waited = os.clock()
	local again = store:StartSessionAsync(key)
	assert(again and again.Data.Coins == 77, "coins lost")
	again:EndSession()
	task.wait(3)
	store:RemoveAsync(key)
	return string.format("saved, reopened in %.1fs", os.clock() - waited - 3)
end)
try("hub floor", function()
	require(SSS.Server.Hub).start()
	return #workspace.Walk:GetChildren()
end)
try("everyone keeps their own body", function()
	local Players = game:GetService("Players")
	local Characters = require(SSS.Server.Characters)
	local Pose = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Pose)
	local sizes = {}
	for _, id in { 232083112, 1, 156, 261, 4358217520, 2, 1000001 } do
		local ok, look = pcall(Players.GetHumanoidDescriptionFromUserIdAsync, Players, id)
		if not ok then
			table.insert(sizes, id .. " no look")
			continue
		end
		local wide = look.WidthScale
		local model = Players:CreateHumanoidModelFromDescriptionAsync(Characters.fit(look), Enum.HumanoidRigType.R15)
		local box = model:GetExtentsSize()
		local joints = Pose.joints(model)
		local own = Pose.own(joints)
		assert(own and #own == 15, id .. " joints")
		local pose = Pose.hang(0, 0)
		local hold, foot = Pose.shift(pose, own, true), Pose.shift(pose, own, false)
		assert(hold.Magnitude < 1.6 and foot.Magnitude < 1.6, id .. " shift " .. tostring(hold) .. tostring(foot))
		table.insert(sizes, string.format("%d %s w%.2f box %.1f %.1f %.1f torso %.2f %s hold %.2f %.2f %.2f foot %.2f", id, joints.Waist.ClassName, wide, box.X, box.Y, box.Z, model.UpperTorso.Size.X, "own", hold.X, hold.Y, hold.Z, foot.Y))
	end
	return table.concat(sizes, " | ")
end)
try("sounds and pictures", function()
	local Market = game:GetService("MarketplaceService")
	local list, bad, n = {}, {}, 0
	local function add(value)
		if type(value) == "table" then
			for key, inner in value do
				if key == "Id" and type(inner) == "number" then
					table.insert(list, inner)
				else
					add(inner)
				end
			end
		elseif type(value) == "string" and string.match(value, "^rbxassetid://%d+$") then
			table.insert(list, tonumber(string.match(value, "%d+")))
		end
	end
	local scripts = game:GetService("StarterPlayer").StarterPlayerScripts:GetDescendants()
	for _, item in scripts do
		if (item.Name == "Assets" or item.Name == "Recordings") and item:IsA("ModuleScript") then
			add(require(item))
		end
	end
	for index, id in list do
		task.spawn(function()
			local ok, info
			for try = 1, 4 do
				ok, info = pcall(Market.GetProductInfoAsync, Market, id)
				if ok or not string.find(tostring(info), "requests/minute", 1, true) then
					break
				end
				task.wait(15)
			end
			if not ok or not info then
				table.insert(bad, id .. " " .. tostring(info))
			end
			n += 1
		end)
		if index % 20 == 0 then
			task.wait(0.2)
		end
	end
	local limit = os.clock() + 75
	while n < #list and os.clock() < limit do
		task.wait(0.1)
	end
	assert(#bad == 0 and n == #list and n > 40, n .. " of " .. #list .. " read, " .. table.concat(bad, ", "))
	return n .. " assets answer"
end)
try("sound engine", function()
	local folder = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("Sound", true).Parent
	local Audio, Voices, Animals = require(folder.Sound), require(folder.Voices), require(Shared.Animals)
	Audio.warm({ "Swing", "Yank", "Boost", "Latch", "Chain", "Quack" })
	Audio.play("Boost")
	Audio.chain(4)
	Audio.loop("Wind", 0.5)
	Audio.song("Meadow", 0.5)
	Audio.muffle(1, 0.2)
	local n = 0
	for _, info in Animals.List do
		assert(Voices[info.Name] or (Voices.List and Voices.List[info.Name]) or pcall(Audio.voice, info.Name, 1), info.Name)
		Audio.voice(info.Name, 1)
		n += 1
	end
	task.wait(1)
	local groups = {}
	for _, item in game:GetService("SoundService"):GetDescendants() do
		if item:IsA("CompressorSoundEffect") or item:IsA("EqualizerSoundEffect") then
			table.insert(groups, item.ClassName .. " on " .. item.Parent.Name)
		end
	end
	assert(#groups >= 3, table.concat(groups, ", "))
	return n .. " voices, " .. table.concat(groups, ", ")
end)
try("swing", function()
	local Swing = require(Shared.Swing)
	local found = {}
	for step = 0, 430 do
		local how, level = Swing.judge(step / 100, false)
		found[how .. level] = (found[how .. level] or 0) + 1
	end
	assert(found.Perfect1 and found.Perfect2 and found.Perfect3 and found.Slip1, "windows")
	return "perfect " .. found.Perfect1 .. "/" .. found.Perfect2 .. "/" .. found.Perfect3
end)
try("catch odds", function()
	local Catch, Animals = require(Shared.Catch), require(Shared.Animals)
	local rng, sizes, skins = Random.new(7), table.create(#Catch.Sizes, 0), table.create(#Animals.Variants, 0)
	for id = 1, 100000 do
		local pet = Catch.open(rng, id, "Pig", 1, 10, 1)
		sizes[pet.Size] += 1
		skins[pet.Variant] += 1
	end
	for step, share in Catch.chances(false, 1, 10) do
		local want, got = share * 1e5, sizes[step]
		assert(math.abs(got - want) < 5 * math.sqrt(want), "size " .. step .. " " .. got .. " not " .. want)
	end
	for step, share in Catch.chances(true, 1, 10) do
		local want, got = share * 1e5, skins[Animals.Ladder[step]]
		assert(math.abs(got - want) < 5 * math.sqrt(want), "skin " .. step .. " " .. got .. " not " .. want)
	end
	return "sizes " .. table.concat(sizes, "/") .. " skins " .. table.concat(skins, "/")
end)
try("data store", function()
	local store = game:GetService("DataStoreService"):GetDataStore("tails_check")
	local result = store:UpdateAsync("probe", function()
		return { A = 1 }
	end)
	local value = store:GetAsync("probe")
	store:RemoveAsync("probe")
	return result.A == 1 and value.A == 1
end)
try("products", function()
	local Market = game:GetService("MarketplaceService")
	local list, found = require(Shared.Products), {}
	for _, pass in list.Passes do
		local info = Market:GetProductInfoAsync(pass.Id, Enum.InfoType.GamePass)
		assert(info.IsForSale and info.PriceInRobux == pass.Price, pass.Key)
		table.insert(found, pass.Key)
	end
	for _, item in list.Items do
		local info = Market:GetProductInfoAsync(item.Id, Enum.InfoType.Product)
		assert(info.PriceInRobux == item.Price, item.Key)
		table.insert(found, item.Key)
	end
	for _, badge in require(Shared.Badges) do
		local info = game:GetService("BadgeService"):GetBadgeInfoAsync(badge.Id)
		assert(info.IsEnabled, badge.Key)
		table.insert(found, badge.Key)
	end
	return table.concat(found, " ")
end)
local Sim, Road, Herd, Grip, Worlds = require(Shared.Sim), require(Shared.Road), require(Shared.Herd), require(Shared.Grip), require(Shared.Worlds)
local function play(seed, start, trained, skill, first)
	local road = Road.new(seed)
	local sim = Sim.new({ Road = road, Seed = seed * 17 + 3, Start = start, Name = if start < 0 then "Pig" else Herd.Pools[Worlds.at(start)][1].Name, Variant = 1, Max = Grip.max(trained, {}, false), Glove = "Bare", Luck = { Boost = 1, First = first }, Tails = {} })
	local rng = Random.new(seed)
	local react, steer, why = 0, 0, ""
	while sim.Clock < 400 do
		react -= 1 / 30
		if react <= 0 then
			react = 0.12 + (1 - skill) * 0.5 * rng:NextNumber()
			local u = if sim.Phase == "Drag" then sim.Mount.U else sim.U
			local want = 0
			if sim.Phase == "Drag" then
				local target
				for _, other in sim.Herd do
					if not other.Free and other.S > sim.Mount.S + 6 and (not target or other.S < target.S) then
						target = other
					end
				end
				local best = -1e9
				for goal = -15, 15, 3 do
					local value = -math.abs(goal - u) * 0.05 - (if target then math.abs(goal - target.U) * 0.16 else 0)
					for i = 0, 1 do
						for _, item in road:items(math.max(0, sim.S // 200 + i)) do
							local ahead = item.S - sim.S
							if item.Kind == "Rock" and not sim.Taken[item.Key] and ahead > -2 and ahead < 75 and math.abs(item.U - goal) < item.Half + 2 then
								value -= 5 * skill * (1.2 - ahead / 75)
							end
						end
					end
					if value > best then
						best, want = value, goal
					end
				end
			elseif sim.Lock then
				want = sim.Lock.U
			end
			want += (rng:NextNumber() - 0.5) * 10 * (1 - skill)
			steer = math.clamp((want - u) / 4, -1, 1)
		end
		if sim.Phase == "Aim" and sim.T > 0.6 and math.abs(sim.Swing) < 0.9 - skill * 0.6 and rng:NextNumber() < (0.8 + skill * 4) / 30 then
			sim:tap()
		end
		if sim.Phase == "Drag" and sim.Lock and rng:NextNumber() < (1.2 + skill * 5) / 30 * (if sim.Mount.Age > 2.5 or sim.Grip < sim.Max * 0.6 then 1 else 0.15) and math.abs(sim.Lock.U - sim.U) < 14 * skill + 4 then
			sim:tap()
		elseif sim.Phase == "Tumble" and sim.Lock and rng:NextNumber() < (3 + skill * 6) / 30 then
			sim:tap()
		end
		sim:step(1 / 30, steer)
		table.clear(sim.Events)
		if sim.Phase == "Over" then
			break
		end
	end
	return sim
end
for _, row in { { 0.3, -34, 0, true }, { 0.5, -34, 0, true }, { 0.7, -34, 0, true }, { 0.6, 6512, 1600 }, { 0.6, 11012, 7000 }, { 0.6, 16512, 28000 }, { 0.6, 30512, 340000 }, { 0.6, 39012, 1200000 }, { 0.6, 59012, 11000000 } } do
	try("skill " .. row[1] .. " from " .. row[2], function()
		local tops, clocks, leaps, coins = {}, {}, {}, {}
		for seed = 1, 9 do
			local sim = play(seed * 7919, row[2], row[3], row[1], row[4])
			table.insert(tops, math.floor(sim.Top))
			table.insert(clocks, math.floor(sim.Clock))
			table.insert(leaps, sim.Leaps)
			table.insert(coins, math.floor(sim.Coins))
		end
		for _, list in { tops, clocks, leaps, coins } do
			table.sort(list)
		end
		return string.format("top %d (%d-%d) time %ds leaps %d coins %d", tops[5], tops[1], tops[9], clocks[5], leaps[5], coins[5])
	end)
end
return table.concat(out, "\n")
