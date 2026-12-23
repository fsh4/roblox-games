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
try("models", function()
	local rigs, n, bad = require(Shared.Data.AnimalRigs), 0, {}
	for name, rig in rigs do
		local folder = RS.Models:FindFirstChild("A_" .. name)
		for key in rig.parts do
			n += 1
			for _, suffix in { "", "_G", "_D", "_R" } do
				local mesh = folder and folder:FindFirstChild(key .. suffix)
				if not mesh and (suffix == "" or string.sub(key, 1, 4) ~= "Eyes") then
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
	for _, name in { "Data", "Badges", "Tell", "Runs", "Shop", "Hub", "Boards", "Characters", "Track" } do
		require(SSS.Server[name])
	end
	return "loaded"
end)
try("hub floor", function()
	require(SSS.Server.Hub).start()
	return #workspace.Walk:GetChildren()
end)
try("r6 body", function()
	local Players = game:GetService("Players")
	local look = Players:GetHumanoidDescriptionFromUserIdAsync(232083112)
	local model = Players:CreateHumanoidModelFromDescriptionAsync(look, Enum.HumanoidRigType.R6)
	local names = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			table.insert(names, item.ClassName .. ":" .. item.Name .. "@" .. item.Parent.Name)
		end
	end
	table.sort(names)
	return table.concat(names, " ")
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
	local sim = Sim.new({ Road = road, Seed = seed * 17 + 3, Start = start, Name = if start < 0 then "Pig" else Herd.Pools[Worlds.at(start)][1], Variant = 1, Max = Grip.max(trained, {}, false), Glove = "Bare", Luck = { Boost = 1, First = first }, Tails = {} })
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
for _, row in { { 0.3, -34, 0, true }, { 0.5, -34, 0, true }, { 0.7, -34, 0, true }, { 0.6, 2512, 1500 }, { 0.6, 7012, 6000 }, { 0.6, 13512, 20000 }, { 0.6, 22012, 60000 }, { 0.6, 33012, 170000 } } do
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
