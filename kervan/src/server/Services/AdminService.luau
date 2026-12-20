-- v30: the admin panel's server side. Only admins (Admin.isAdmin / Admin.groupAdmin: Studio, the group owner, the group's Admin role) are heard;
-- every command is checked by Admin.check before it touches the game. What the panel shows comes back on the Admin
-- remote as one state table.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Admin = require(Shared.Admin)
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Journey = require(Shared.Journey)
local Net = require(Shared.Net)

local AdminService = {}

local remotes
local last = {} :: { [any]: number }
local known = {} :: { [any]: boolean }
local strikes = {} :: { [any]: number }

local function svc(name: string): any
	return require(script.Parent:FindFirstChild(name) :: ModuleScript)
end

-- the owner of a user-owned game; for a group-owned game, the group owner or an Admin role (looked up once, at join)
local function decide(player: any): boolean
	local userGame = game.CreatorType == Enum.CreatorType.User
	if Admin.isAdmin(player.UserId, if userGame then game.CreatorId else 0, RunService:IsStudio()) then
		return true
	end
	if not userGame and typeof(player) == "Instance" and player:IsA("Player") then
		local okRank, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
		local okRole, role = pcall(player.GetRoleInGroup, player, game.CreatorId)
		return okRank and Admin.groupAdmin(rank, if okRole then role else nil)
	end
	return false
end

-- decided once per session on the server; nothing the client sends or sets changes it
function AdminService.isAdmin(player: any): boolean
	local v = known[player]
	if v == nil then
		v = decide(player)
		known[player] = v
	end
	return v
end

local function rootOf(player: Player): BasePart?
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function tell(player: Player, kind: string, title: string, text: string?)
	if remotes then
		remotes.Notify:FireClient(player, kind, title, text or "", if kind == "bad" then "warn" else "info")
	end
end

-- a spot a few studs in front of the admin, on the ground
local function ahead(root: BasePart, dist: number): Vector3
	local p = root.Position + Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit * dist
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	local hit = Workspace:Raycast(p + Vector3.new(0, 40, 0), Vector3.new(0, -120, 0), params)
	return if hit then hit.Position else p
end

function AdminService.state(player: Player)
	local js = Config.isJourney()
	return {
		journey = js,
		weather = Workspace:GetAttribute("Weather") or "Clear",
		hour = Workspace:GetAttribute("Hour") or 12,
		timeSpeed = Workspace:GetAttribute("AdminTimeSpeed") or 1,
		temp = Workspace:GetAttribute("AdminTemp") or 0,
		speed = player:GetAttribute("AdminSpeed") or 1,
		camelSpeed = Workspace:GetAttribute("AdminCamelSpeed") or 1,
		bots = #svc("BotService").bots,
		botMode = svc("BotService").mode,
	}
end

local function needJourney(player: Player): boolean
	if Config.isJourney() then
		return true
	end
	tell(player, "bad", "Journey only", "this works on the road, not in the lobby")
	return false
end

-- run one checked command; returns true when it did something
function AdminService.run(player: Player, cmd: string, arg: any): boolean
	if cmd == "state" then
		return true
	elseif cmd == "speed" then
		player:SetAttribute("AdminSpeed", if arg == 1 then nil else arg)
		return true
	elseif cmd == "camelSpeed" then
		Workspace:SetAttribute("AdminCamelSpeed", if arg == 1 then nil else arg)
		return true
	elseif cmd == "temp" then
		Workspace:SetAttribute("AdminTemp", if arg == 0 then nil else arg)
		return true
	elseif cmd == "join" then
		task.spawn(function()
			tell(player, "info", "Looking for " .. arg)
			local ok, msg = svc("CaravanServers").follow(player, arg)
			tell(player, if ok then "good" else "bad", msg)
			if remotes and player.Parent then
				remotes.Admin:FireClient(player, "say", { group = "join", text = msg })
			end
		end)
		return true
	elseif cmd == "heal" then
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Health = hum.MaxHealth
		end
		player:SetAttribute("Thirst", 100)
		local CamelService = svc("CamelService")
		for model, st in CamelService.camels do
			if st.owner == player or model:GetAttribute("BotCamel") then
				model:SetAttribute("Wound", 0)
				CamelService.setNeeds(model, 100)
			end
		end
		return true
	end
	if not needJourney(player) then
		return false
	end
	local root = rootOf(player)
	if cmd == "weather" then
		svc("WeatherService").set(arg)
	elseif cmd == "hour" then
		local RoadService = svc("RoadService")
		local S = RoadService.state
		S.clock = Admin.clockFor(arg, RoadService.DAY, RoadService.NIGHT, RoadService.START_HOUR, S.clock or 0)
		S.lightT = 0
	elseif cmd == "timeSpeed" then
		svc("RoadService").state.adminScale = arg
		Workspace:SetAttribute("AdminTimeSpeed", if arg == 1 then nil else arg)
	elseif cmd == "item" then
		if not Items.get(arg) and arg ~= "Ammo" then
			return false
		end
		local CargoService = svc("CargoService")
		if arg == "Ammo" then
			CargoService.give(player, "Ammo")
		elseif root then
			CargoService.spawnLoose(arg, ahead(root, 5))
		end
	elseif cmd == "enemy" then
		if not root then
			return false
		end
		local EnemyService = svc("EnemyService")
		local at = ahead(root, math.random(Admin.SPAWN_RANGE[1], Admin.SPAWN_RANGE[2]))
		-- what an admin calls up fights at once, day or night, and does not run off at dawn
		local function forced(_, rec)
			if rec then
				rec.forced = true
			end
		end
		if arg == "Jackals" then
			local pack = EnemyService.spawnPack(root.Position, 3, player)
			if pack then
				pack.forced = true
				for _, r in pack.members do
					r.mode, r.modeT = "lunge", 3
				end
			end
		elseif arg == "Raider" then
			task.spawn(function()
				forced(EnemyService.spawnRaider(at, { target = root.Position, gun = false, thief = false }))
			end)
		elseif arg == "Gunman" then
			task.spawn(function()
				forced(EnemyService.spawnRaider(at, { target = root.Position, gun = true }))
			end)
		elseif arg == "Rider" then
			task.spawn(function()
				forced(EnemyService.spawnRider(root.Position, false))
			end)
		elseif arg == "Scorpion" then
			local mine = svc("CamelService").ownedBy(player)
			local camelRoot = mine and mine:FindFirstChild("Root") :: BasePart?
			local near = if camelRoot then camelRoot.Position else root.Position
			EnemyService.spawnScorpion(ahead(root, 10) + (near - root.Position) * 0.5, near)
		end
	elseif cmd == "wanderer" then
		-- v39: call Zahir now, a little way down the road ahead of the admin
		local WandererService = svc("WandererService")
		WandererService.despawn()
		local JS = svc("JourneyService")
		local here = if root then Journey.project(JS.state.sp, root.Position) else JS.state.progress
		local rig = WandererService.spawn(math.min(here + 260, JS.state.length - 300))
		if not rig then
			tell(player, "bad", "No merchant", "he could not be placed here")
			return false
		end
	elseif cmd == "clearWanderer" then
		svc("WandererService").despawn()
	elseif cmd == "yelp" then
		-- v43: try the cartoon yelp on yourself, as if the nearest other player had cracked the whip
		local by = player
		local best = math.huge
		for _, other in Players:GetPlayers() do
			local r = other ~= player and rootOf(other)
			if r and root and (r.Position - root.Position).Magnitude < best then
				best = (r.Position - root.Position).Magnitude
				by = other
			end
		end
		remotes.Cargo:FireAllClients("yelp", player, by)
	elseif cmd == "mound" then
		-- v45: a sand mound in front of you and a shovel at your feet
		if not root then
			return false
		end
		local MoundService = svc("MoundService")
		local at = ahead(root, 12)
		local m = MoundService.build(Vector3.new(at.X, root.Position.Y - 3, at.Z), 0)
		m.Parent = Workspace:FindFirstChild("Mounds") or Workspace
		table.insert(MoundService.mounds, m)
		svc("CargoService").spawnLoose("Shovel", ahead(root, 4))
	elseif cmd == "clearEnemies" then
		svc("EnemyService").clear()
	elseif cmd == "addBot" then
		local b, why = svc("BotService").spawn(player)
		if not b then
			tell(player, "bad", "No bot", why)
			return false
		end
	elseif cmd == "clearBots" then
		svc("BotService").clear()
	elseif cmd == "botMode" then
		svc("BotService").mode = arg
	end
	return true
end

function AdminService.handle(player: any, cmd: any, arg: any)
	if not AdminService.isAdmin(player) then
		-- the panel is never built for them, so this is a forged call
		strikes[player] = (strikes[player] or 0) + 1
		if strikes[player] >= Admin.STRIKES and typeof(player) == "Instance" and player:IsA("Player") then
			player:Kick("Unexpected request")
		end
		return
	end
	local now = os.clock()
	if now - (last[player] or 0) < Admin.COOLDOWN then
		return
	end
	last[player] = now
	local ok, clean = Admin.check(cmd, arg)
	if not ok then
		return
	end
	local fine, err = pcall(AdminService.run, player, ok, clean)
	if not fine then
		warn("[Kervan] admin " .. ok .. " failed: " .. tostring(err))
		tell(player, "bad", "Admin error", ok)
	end
	task.defer(function()
		if player.Parent then
			remotes.Admin:FireClient(player, "state", AdminService.state(player))
		end
	end)
end

function AdminService.start()
	remotes = Net.server()
	remotes.Admin.OnServerEvent:Connect(AdminService.handle)
	local function added(p: Player)
		if AdminService.isAdmin(p) then
			p:SetAttribute("Admin", true)
		else
			p:SetAttribute("Admin", nil)
		end
	end
	Players.PlayerAdded:Connect(added)
	for _, p in Players:GetPlayers() do
		added(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
		known[p] = nil
		strikes[p] = nil
	end)
end

return AdminService
