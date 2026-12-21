-- session-locked player profiles (J2): one server owns a profile at a time
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Progress = require(ReplicatedStorage.Shared.Progress)

local DataService = {}

local profiles = {}
local loaded = Instance.new("BindableEvent")
DataService.Loaded = loaded.Event
local store = nil
local jobId = game.JobId ~= "" and game.JobId or ("local-" .. tostring(math.random(1, 1e9)))

function DataService.setStore(s)
	store = s
end

function DataService.setJobId(id)
	jobId = id
end

function DataService.defaultProfile()
	local d = {
		v = Config.DATA_VERSION,
		Silver = Config.START_SILVER,
		Merit = 0,
		Settings = Config.defaultSettings(),
		Stats = { Joins = 0, PlayTime = 0, Runs = 0, Delivered = 0, BestKm = 0, Arrivals = 0, Nights = 0, Fires = 0, Revives = 0, Deaths = 0, Earned = 0 },
		Supplies = {},
		Tutorial = false,
		NightGuide = false,
		GroupReward = false,
		GroupSeen = false,
		WelcomeGift = false,
		DailyDay = 0,
		DailyCount = 0,
		BonusDay = 0,
		ReviveCredits = 0,
		Receipts = {},
		Created = os.time(),
	}
	for k, v in Progress.defaults() do
		d[k] = v
	end
	return d
end

-- fill missing keys from defaults and drop settings that are no longer valid
function DataService.reconcile(data)
	local base = DataService.defaultProfile()
	if type(data) ~= "table" then
		return base
	end
	for k, v in base do
		if data[k] == nil or type(data[k]) ~= type(v) then
			data[k] = v
		end
	end
	local clean = Config.defaultSettings()
	for k, v in data.Settings do
		local ok = Config.validateSetting(k, v)
		if ok ~= nil then
			clean[k] = ok
		end
	end
	data.Settings = clean
	local sup = {}
	for k, v in data.Supplies do
		local back = Shop.RETIRED[k]
		if back and type(v) == "number" and v >= 1 and type(data.Silver) == "number" then
			data.Silver += math.min(math.floor(v), Shop.MAX_EACH) * back
		end
	end
	for k, v in data.Supplies do
		if Shop.BY_ID[k] and type(v) == "number" and v >= 1 then
			sup[k] = math.min(math.floor(v), Shop.MAX_EACH)
		end
	end
	data.Supplies = sup
	for k, v in base.Stats do
		if type(data.Stats[k]) ~= "number" then
			data.Stats[k] = v
		end
	end
	Progress.clean(data)
	data.v = Config.DATA_VERSION
	return data
end

local function key(userId)
	return "u_" .. tostring(userId)
end

-- one locking attempt; returns data on success, nil + reason when another live server holds the lock
function DataService.tryAcquire(userId, now)
	now = now or os.time()
	local blocked = false
	local result = store:UpdateAsync(key(userId), function(old)
		old = old or {}
		local lock = old.lock
		if lock and lock.job ~= jobId and now - (lock.t or 0) < Config.LOCK_TIMEOUT then
			blocked = true
			return nil
		end
		old.data = DataService.reconcile(old.data)
		old.lock = { job = jobId, t = now }
		return old
	end)
	if blocked then
		return nil, "locked"
	end
	return result and result.data, nil
end

-- writes only while this server still owns the lock; release clears it
function DataService.write(userId, data, release, now)
	now = now or os.time()
	local wrote = false
	store:UpdateAsync(key(userId), function(old)
		old = old or {}
		if old.lock and old.lock.job ~= jobId then
			return nil
		end
		old.data = data
		old.lock = (not release) and { job = jobId, t = now } or nil
		wrote = true
		return old
	end)
	return wrote
end

local function publish(player, data)
	player:SetAttribute("Silver", data.Silver)
	player:SetAttribute("Merit", data.Merit)
	player:SetAttribute("Rank", (Progress.rank(data.Merit)))
	player:SetAttribute("Class", data.Class)
	player:SetAttribute("CamelBreed", data.Camel)
	player:SetAttribute("ReviveCredits", data.ReviveCredits)
	player:SetAttribute("GroupClaimed", data.GroupReward == true)
	player:SetAttribute("GroupSeen", data.GroupSeen == true)
	for kind in Progress.KINDS do
		local ids = {}
		for id in data.Owned[kind] do
			table.insert(ids, id)
		end
		table.sort(ids)
		player:SetAttribute("Owned" .. kind, table.concat(ids, ","))
	end
	local ach = {}
	for id in data.Achieved do
		table.insert(ach, id)
	end
	table.sort(ach)
	player:SetAttribute("Achieved", table.concat(ach, ","))
	for id, n in data.Supplies do
		player:SetAttribute("Has_" .. id, n)
	end
end

function DataService.get(player)
	local p = profiles[player]
	return p and p.data
end

function DataService.isLoaded(player)
	return profiles[player] ~= nil
end

function DataService.change(player, fn)
	local p = profiles[player]
	if not p then
		return false
	end
	fn(p.data)
	publish(player, p.data)
	return true
end

local function load(player)
	if not store then
		local data = DataService.defaultProfile()
		profiles[player] = { data = data, memory = true, joined = os.clock() }
		player:SetAttribute("DataMode", "Memory")
		publish(player, data)
		loaded:Fire(player, data)
		return
	end
	for attempt = 1, Config.LOCK_RETRIES do
		local ok, data, reason = pcall(DataService.tryAcquire, player.UserId)
		if not player.Parent then
			if ok and data then
				pcall(DataService.write, player.UserId, data, true)
			end
			return
		end
		if ok and data then
			data.Stats.Joins += 1
			profiles[player] = { data = data, joined = os.clock() }
			player:SetAttribute("DataMode", "Saved")
			publish(player, data)
			loaded:Fire(player, data)
			return
		end
		if attempt < Config.LOCK_RETRIES then
			task.wait(Config.LOCK_RETRY_WAIT)
		elseif ok and reason == "locked" then
			player:Kick("Your caravan data is still open on another server. Please rejoin in a minute.")
			return
		end
	end
	-- the store keeps failing: play on with a temporary profile, never overwrite the real one
	local data = DataService.defaultProfile()
	profiles[player] = { data = data, memory = true, joined = os.clock() }
	player:SetAttribute("DataMode", "Memory")
	publish(player, data)
	loaded:Fire(player, data)
end

local function save(player, release)
	local p = profiles[player]
	if not p or p.memory then
		return true
	end
	p.data.Stats.PlayTime += math.floor(os.clock() - p.joined)
	p.joined = os.clock()
	local ok, wrote = pcall(DataService.write, player.UserId, p.data, release)
	return ok and wrote
end
DataService.save = save
DataService.load = load

-- a memory-only profile (tests and fake players)
function DataService.attach(player, data)
	data = DataService.reconcile(data or DataService.defaultProfile())
	profiles[player] = { data = data, memory = true, joined = os.clock() }
	publish(player, data)
	return data
end

function DataService.start()
	if not store then
		local ok, s = pcall(function()
			return DataStoreService:GetDataStore(Config.STORE_NAME)
		end)
		if ok then
			store = s
		end
	end
	Players.PlayerAdded:Connect(function(player)
		task.spawn(load, player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		save(player, true)
		profiles[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(Config.AUTOSAVE_INTERVAL)
			for player in profiles do
				task.spawn(save, player, false)
			end
		end
	end)
	game:BindToClose(function()
		if RunService:IsStudio() then
			task.wait(1)
		end
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				save(player, true)
				pending -= 1
			end)
		end
		local t = os.clock()
		while pending > 0 and os.clock() - t < 25 do
			task.wait(0.1)
		end
	end)
end

return DataService
