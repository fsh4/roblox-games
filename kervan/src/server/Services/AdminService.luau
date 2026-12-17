-- v30: the admin panel's server side. Only admins (Admin.isAdmin: the creator, Studio, Admin.USERS) are heard;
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
local Net = require(Shared.Net)

local AdminService = {}

local remotes
local last = {} :: { [Player]: number }

local function svc(name: string): any
	return require(script.Parent:FindFirstChild(name) :: ModuleScript)
end

function AdminService.isAdmin(player: Player): boolean
	return Admin.isAdmin(player.UserId, game.CreatorId, RunService:IsStudio())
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
		if arg == "Jackals" then
			EnemyService.spawnPack(root.Position, 3, player)
		elseif arg == "Raider" then
			task.spawn(EnemyService.spawnRaider, at, { target = root.Position, gun = false, thief = false })
		elseif arg == "Gunman" then
			task.spawn(EnemyService.spawnRaider, at, { target = root.Position, gun = true })
		elseif arg == "Rider" then
			task.spawn(EnemyService.spawnRider, root.Position, false)
		elseif arg == "Scorpion" then
			EnemyService.spawnScorpion(ahead(root, 8), root.Position)
		end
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

function AdminService.handle(player: Player, cmd: any, arg: any)
	if not AdminService.isAdmin(player) then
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
		end
	end
	Players.PlayerAdded:Connect(added)
	for _, p in Players:GetPlayers() do
		added(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
end

return AdminService
