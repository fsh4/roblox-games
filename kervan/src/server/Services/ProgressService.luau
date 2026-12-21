-- What a traveller keeps (step 8d). In the Han: Yusuf sells classes, camels and camel gear for silver (rank gates
-- the better ones) and you pick the class and camel you take on the road. On the road: your class and camel are
-- fitted when you arrive (health, breath, speed, cold, bandages; the camel's breed and gear), the class start items
-- go onto your camel, and achievements pay merit (and a Roblox badge once BADGES holds its id).
local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Shop = require(ReplicatedStorage.Shared.Shop)
local DataService = require(script.Parent.DataService)
local Metrics = require(script.Parent.Metrics)

local ProgressService = {}

-- achievement id -> Roblox badge id. Made through Open Cloud (legacy badges API); 5 are free per day, the rest follow
ProgressService.BADGES = {
	FirstSteps = 4253374494199325,
	NightOwl = 1906912290871871,
	Firekeeper = 1132874144013137,
	GoodFriend = 3702322111754152,
	BlueDome = 1238870003701829,
	Apprentice = 1557666462622974,
	OasisHopper = 1755196353660205,
	Trader = 4284177312867367,
	Stormwalker = 789867156366166,
	LoneRider = 1829058007333965,
	RichCaravan = 1808400251877140,
	NoOneBehind = 3190060602352546,
	Veteran = 409939123226772,
	Drummer = 238626661829280,
	LuckyMeeting = 3255932224445629,
	TombRaider = 1956448990074960,
	Mirage = 1144631919806695,
	JackalHunter = 3598070117106861,
}
ProgressService.COOLDOWN = 0.3

local remotes
local last = {}
local station

local function near(player)
	if not station then
		return true
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and (root.Position - station.Position).Magnitude <= Shop.BUY_RANGE
end

local function busy(player)
	local now = os.clock()
	if last[player] and now - last[player] < ProgressService.COOLDOWN then
		return true
	end
	last[player] = now
	return false
end

-- returns ok, reason
function ProgressService.buy(player, kind, id)
	if busy(player) then
		return false, "busy"
	end
	if not near(player) then
		return false, "far"
	end
	local d = DataService.get(player)
	if not d then
		return false, "data"
	end
	local ok, res = Progress.canBuy(d, kind, id)
	if not ok then
		return false, res
	end
	DataService.change(player, function(p)
		p.Silver -= res.price
		p.Owned[kind][res.id] = true
		if kind == "Classes" then
			p.Class = res.id
		elseif kind == "Camels" then
			p.Camel = res.id
		end
	end)
	Metrics.silver(player, -res.price, d.Silver, Enum.AnalyticsEconomyTransactionType.Shop.Name, kind .. ":" .. tostring(res.id))
	return true, nil
end

function ProgressService.pick(player, kind, id)
	if busy(player) then
		return false, "busy"
	end
	local d = DataService.get(player)
	if not d or not Progress.canPick(d, kind, id) then
		return false, "item"
	end
	DataService.change(player, function(p)
		if kind == "Classes" then
			p.Class = id
		else
			p.Camel = id
		end
	end)
	return true, nil
end

-- achievements: save, pay merit, tell the player, award the badge
function ProgressService.award(player, ids)
	local fresh = {}
	DataService.change(player, function(d)
		for _, id in ids do
			local a = Progress.ACH_BY[id]
			if a and not d.Achieved[id] then
				d.Achieved[id] = os.time()
				d.Merit += a.merit
				table.insert(fresh, a)
			end
		end
	end)
	for _, a in fresh do
		if remotes and typeof(player) == "Instance" and player.Parent then
			remotes.Progress:FireClient(player, "achieved", a.id)
		end
		local badge = ProgressService.BADGES[a.id]
		if badge and typeof(player) == "Instance" then
			task.spawn(pcall, BadgeService.AwardBadgeAsync, BadgeService, player.UserId, badge)
		end
	end
	return #fresh
end

-- the road: put the class on the player
function ProgressService.fitPlayer(player)
	local d = DataService.get(player)
	if not d then
		return nil
	end
	local lo = Progress.loadout(d)
	player:SetAttribute("Class", lo.class)
	player:SetAttribute("MaxHealth", lo.health)
	player:SetAttribute("StaminaMul", lo.stamina)
	player:SetAttribute("SpeedMul", lo.speed)
	player:SetAttribute("ChillMul", lo.chill)
	player:SetAttribute("BandageMul", lo.bandage)
	player:SetAttribute("FreeRevive", lo.freeRevive)
	player:SetAttribute("SellMul", lo.sell)
	player:SetAttribute("ReloadMul", lo.reload)
	player:SetAttribute("PouchBonus", lo.pouch)
	local hum = typeof(player) == "Instance" and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		local share = hum.Health / hum.MaxHealth
		hum.MaxHealth = lo.health
		hum.Health = lo.health * share
	end
	return lo
end

-- UserId -> rounds a gun class still has in this caravan. Its gun drops where the player leaves, so coming back gives
-- the rounds they left with and never a second gun.
local gunKits: { [number]: number } = {}

function ProgressService.leaveKit(player)
	if gunKits[player.UserId] then
		gunKits[player.UserId] = player:GetAttribute("Rounds") or 0
	end
end

-- the class start items ride on the camel; a gun goes into the bag, ready to draw, with its rounds
function ProgressService.startKit(player, model, lo)
	local CargoService = require(script.Parent.CargoService)
	if lo.rounds > 0 and gunKits[player.UserId] then
		CargoService.addRounds(player, gunKits[player.UserId])
		return
	end
	for _, id in lo.start do
		if not (lo.rounds > 0 and id == "Flintlock" and CargoService.add(player, "Bag", id)) then
			CargoService.addToCamel(model, id)
		end
	end
	if lo.rounds > 0 then
		gunKits[player.UserId] = lo.rounds
		CargoService.addRounds(player, lo.rounds)
	end
end

local function startJourney()
	local CamelService = require(script.Parent.CamelService)
	CamelService.fitFor = function(player)
		local d = DataService.get(player)
		return d and Progress.loadout(d).camel or nil
	end
	local given = CamelService.onCamelGiven
	CamelService.onCamelGiven = function(player, model)
		if given then
			given(player, model)
		end
		local lo = ProgressService.fitPlayer(player)
		if lo then
			ProgressService.startKit(player, model, lo)
		end
	end
	Players.PlayerRemoving:Connect(ProgressService.leaveKit)
	DataService.Loaded:Connect(ProgressService.fitPlayer)
	for _, p in Players:GetPlayers() do
		if DataService.isLoaded(p) then
			ProgressService.fitPlayer(p)
		end
	end
end

local function startLobby()
	local lobby = Workspace:FindFirstChild("Lobby")
	if lobby then
		for _, d in lobby:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "Station" and d:GetAttribute("Station") == "Shop" then
				station = d
			end
		end
	end
	remotes.Progress.OnServerEvent:Connect(function(player, action, kind, id)
		if type(kind) ~= "string" or not Progress.KINDS[kind] then
			return
		end
		local ok, why
		if action == "buy" then
			ok, why = ProgressService.buy(player, kind, id)
		elseif action == "pick" then
			ok, why = ProgressService.pick(player, kind, id)
		else
			return
		end
		remotes.Progress:FireClient(player, "result", action, kind, if type(id) == "string" then id else "", ok, why or "ok")
	end)
end

function ProgressService.start()
	remotes = Net.server()
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
	if Config.isJourney() then
		startJourney()
	else
		startLobby()
	end
end

return ProgressService
