-- v30 cloud test: the admin panel. Only admins are heard and every command is cleaned; the hour setter lands on the
-- asked hour; temperature, speed and time hooks read the admin attributes; bots get their own camel, follow, ride,
-- are hunted and hurt like players, and are cleared with their camels. The panel builds and lights its buttons.
-- Run: python3 tools/cloud.py run tests/step23_admin.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Shared = ReplicatedStorage.Shared
local Admin = require(Shared.Admin)
local Panel = require(Shared.Ui.AdminPanel)
local Services = ServerScriptService.Server.Services

Workspace:SetAttribute("Mode", "Journey")
local ES = require(Services.EnemyService)
ES.manual = true
for _, name in { "WorldService", "DataService", "JourneyService", "CamelService", "CargoService", "RoadService", "WeatherService", "CampService", "LifeService", "EnemyService", "HazardService", "BotService", "AdminService" } do
	pcall(require(Services[name]).start)
end
require(Services.CamelService).manual = true
local AS = require(Services.AdminService)
local BS = require(Services.BotService)
local RS = require(Services.RoadService)
local CS = require(Services.CamelService)

-- who is an admin -----------------------------------------------------------------------------------------------------
check("the creator is an admin", Admin.isAdmin(4358217520, 4358217520, false))
check("a stranger is not", not Admin.isAdmin(12345, 4358217520, false))
check("Studio is", Admin.isAdmin(12345, 4358217520, true))
check("a guest id 0 is never the creator", not Admin.isAdmin(0, 0, false))
if game.CreatorType == Enum.CreatorType.Group then
	check("a group game never takes the group id for a user", not AS.isAdmin({ UserId = game.CreatorId } :: any), game.CreatorId)
	check("a user id alone is no longer admin in a group game", not Admin.isAdmin(4358217520, 0, false))
else
	check("the live game's creator is an admin here", AS.isAdmin({ UserId = game.CreatorId } :: any) or game.CreatorId == 0, game.CreatorId)
end

check("the group owner rank is admin", Admin.groupAdmin(255, "Owner"))
check("the Admin role is admin", Admin.groupAdmin(254, "Admin"))
check("v49: the Friends role is admin too (rank 2)", Admin.groupAdmin(2, "Friends"))
check("a role not on the list is not", not Admin.groupAdmin(254, "Moderator"))
check("members and guests are not", not Admin.groupAdmin(1, "Member") and not Admin.groupAdmin(0, "Guest"))
check("a failed lookup is not", not Admin.groupAdmin(nil, nil) and not Admin.groupAdmin(0, "Admin"))

-- commands are cleaned ------------------------------------------------------------------------------------------------
check("a known weather passes", Admin.check("weather", "Sandstorm") == "weather")
check("an unknown weather does not", Admin.check("weather", "Snow") == nil)
check("an hour out of the day does not", Admin.check("hour", 25) == nil and Admin.check("hour", -1) == nil and Admin.check("hour", 12) == "hour")
local _, t = Admin.check("temp", 99)
check("temperature is clamped", t == Admin.TEMP.max)
check("NaN temperature is refused", Admin.check("temp", 0 / 0) == nil)
check("a speed off the list is refused", Admin.check("speed", 50) == nil and Admin.check("speed", 2) == "speed")
check("an unknown enemy is refused", Admin.check("enemy", "Dragon") == nil and Admin.check("enemy", "Jackals") == "enemy")
check("junk is refused", Admin.check(42, nil) == nil and Admin.check("explode", nil) == nil and Admin.check("item", string.rep("a", 99)) == nil)
check("bot modes", Admin.check("botMode", "Ride") == "botMode" and Admin.check("botMode", "Fly") == nil)

-- a stranger's command does nothing
Workspace:SetAttribute("AdminTemp", nil)
AS.handle({ UserId = 777 } :: any, "temp", 20)
check("a non-admin cannot change the temperature", Workspace:GetAttribute("AdminTemp") == nil)

-- the clock -------------------------------------------------------------------------------------------------------------
local ok = true
local now = 1234.5
for _, h in Admin.HOURS do
	local c = Admin.clockFor(h, RS.DAY, RS.NIGHT, RS.START_HOUR, now)
	local got = RS.hourAt(c)
	if math.abs(((got - h + 12) % 24) - 12) > 0.01 or c < now then
		ok = false
	end
end
check("every hour button lands on its hour, clock moving forward", ok)

-- hooks -----------------------------------------------------------------------------------------------------------------
local attrs = {}
local stand = {
	UserId = 1,
	Character = nil,
	GetAttribute = function(_, k)
		return attrs[k]
	end,
	SetAttribute = function(_, k, v)
		attrs[k] = v
	end,
}
AS.run(stand :: any, "temp", 15)
check("temperature offset is published", Workspace:GetAttribute("AdminTemp") == 15)
AS.run(stand :: any, "temp", 0)
check("reset clears it", Workspace:GetAttribute("AdminTemp") == nil)
AS.run(stand :: any, "speed", 2)
check("walk speed goes on the player", stand:GetAttribute("AdminSpeed") == 2)
AS.run(stand :: any, "camelSpeed", 3)
check("camel speed is published", Workspace:GetAttribute("AdminCamelSpeed") == 3)
AS.run(stand :: any, "camelSpeed", 1)
AS.run(stand :: any, "timeSpeed", 0)
check("time can be stopped", RS.state.adminScale == 0)
AS.run(stand :: any, "timeSpeed", 1)
AS.run(stand :: any, "hour", 21)
check("the hour setter moves the road clock", math.abs(RS.hourAt(RS.state.clock) - 21) < 0.01, RS.hourAt(RS.state.clock))
AS.run(stand :: any, "weather", "Rain")
check("weather can be set", Workspace:GetAttribute("Weather") == "Rain")
AS.run(stand :: any, "weather", "Clear")
local function source(name)
	return (Services[name] :: any).Source
end
local okSrc, ps = pcall(source, "PlayerService")
if okSrc then
	check("the player's temperature reads AdminTemp", ps:find("AdminTemp", 1, true) ~= nil)
	check("the player's speed reads AdminSpeed", ps:find("AdminSpeed", 1, true) ~= nil)
	check("the camel reads AdminCamelSpeed", source("CamelService"):find("AdminCamelSpeed", 1, true) ~= nil)
	check("the road clock reads adminScale", source("RoadService"):find("adminScale", 1, true) ~= nil)
end

-- bots ------------------------------------------------------------------------------------------------------------------
local base = CFrame.new(2600, 300, -2600)
local floor = Instance.new("Part")
floor.Name = "AdminTestFloor"
floor.Anchored = true
floor.Size = Vector3.new(300, 2, 300)
floor.CFrame = base * CFrame.new(0, -1, 0)
floor.Parent = Workspace
local me = Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
me.Name = "AdminTester"
me:PivotTo(base * CFrame.new(0, 3, 0))
me.HumanoidRootPart.Anchored = true
me.Parent = Workspace
local owner = { Character = me, UserId = 999, DisplayName = "Tester" } :: any

local b, why = BS.spawn(owner)
check("a bot is made", b ~= nil, why)
if b then
	check("it stands in the Bots folder", b.model.Parent == Workspace:FindFirstChild("Bots"))
	check("it has its own riding camel", b.camel and CS.camels[b.camel.model] ~= nil and b.camel.kind == "Ride" and b.camel.model:GetAttribute("BotCamel") == true)
	check("enemies see bots", ES.extra ~= nil and table.find(ES.extra(), b) ~= nil)
	check("a bot answers like a player", b:GetAttribute("Bot") == true and b.UserId < 0)
	check("a bot carries a weapon", b.weapon == "Scimitar" or b.weapon == "Flintlock")
	BS.mode = "Walk"
	b.nextThink = 0
	BS.stepBot(b, 0.2, os.clock())
	check("walking, its camel keeps to its side", b.camel.drive and (b.camel.drive.point - b.root.Position).Magnitude < 8)
	BS.mode = "Auto"
	BS.stepBot(b, 0.2, os.clock())
	check("auto: on foot while the admin walks", b.root:FindFirstChild("RiderWeld") == nil)
	-- a jackal pack close by: the bot turns to fight it
	local pack = ES.spawnPack(b.root.Position, 1, owner)
	if pack and pack.members[1] then
		local j = pack.members[1]
		j.root.Anchored = true
		j.root.CFrame = CFrame.new(b.root.Position + b.root.CFrame.LookVector * 4 + Vector3.new(0, 1, 0))
		local rec = BS.threat(b, me.HumanoidRootPart)
		check("a bot sees the enemy next to it", rec == j)
		local hp = j.hum.Health
		b.weapon = "Scimitar"
		b.nextThink, b.nextHit = 0, 0
		BS.stepBot(b, 0.2, os.clock())
		task.wait(0.5)
		check("and hits it", j.hum.Health < hp, hp .. " -> " .. j.hum.Health)
		ES.clear()
	else
		check("a jackal for the bot to fight", false)
	end
	BS.mode = "Ride"
	BS.stepBot(b, 0.2, os.clock())
	check("riding, it sits welded on its camel", b.root:FindFirstChild("RiderWeld") ~= nil and b.hum.PlatformStand)
	check("riding, the camel heads for the admin", (b.camel.drive.point - me.HumanoidRootPart.Position).Magnitude < 40)
	BS.mode = "Walk"
	BS.stepBot(b, 0.2, os.clock())
	check("back on foot", b.root:FindFirstChild("RiderWeld") == nil and not b.hum.PlatformStand)
	b.hum.Health = b.hum.MaxHealth
	local before = b.hum.Health
	check("enemies hurt bots like players", ES.hurtPlayer(b, 10, "Jackal") and b.hum.Health < before and b:GetAttribute("HurtBy") == "Jackal")
	local camel = b.camel.model
	BS.clear()
	check("clearing removes bots and their camels", #BS.list() == 0 and not b.model.Parent and CS.camels[camel] == nil)
end
-- enemies an admin calls up do not run off by day
Workspace:SetAttribute("Hour", 12)
local extraWas = ES.extra
ES.extra = function()
	return { owner }
end
local _, raider = ES.spawnRaider(base.Position + Vector3.new(20, 2, 0), { target = base.Position, gun = false, thief = false })
if raider then
	raider.forced = true
	raider.mode = "fight"
	pcall(ES.stepRaider, raider, 0.2, true)
	check("a called-up raider fights at noon", raider.mode ~= "leave", raider.mode)
	local _, plain = ES.spawnRaider(base.Position + Vector3.new(-20, 2, 0), { target = base.Position, gun = false, thief = false })
	if plain then
		plain.mode = "fight"
		pcall(ES.stepRaider, plain, 0.2, true)
		check("a night raider still leaves at dawn", plain.mode == "leave")
	end
	ES.clear()
else
	check("a raider to test", false)
end
ES.extra = extraWas
local Enemies = require(Shared.Enemies)
local j0, r0 = Enemies.budget(0, 0.5, 1, 0, 1)
check("the first night brings jackals even at the start of the road", j0 >= 2 and r0 == 0, j0)

-- camel wounds
local Needs = require(Shared.Needs)
local HZ = require(Services.HazardService)
local camelSt = CS.spawn("Ride", base * CFrame.new(30, 3, 30), nil, { name = "Wound test" })
local cm = camelSt.model
cm:SetAttribute("Wound", Needs.THORN_MAX - 2)
cm.Root.AssemblyLinearVelocity = Vector3.new(10, 0, 0)
local here = Vector3.new(cm.Root.Position.X, 0, cm.Root.Position.Z)
HZ.checkCamel(cm, { { pos = here, r = 5 } }, os.clock())
HZ.checkCamel(cm, { { pos = here + Vector3.new(0.1, 0, 0), r = 5 } }, os.clock() + 10)
check("thorns alone never lay a camel down", (cm:GetAttribute("Wound") or 0) <= Needs.THORN_MAX and cm:GetAttribute("Down") ~= true, cm:GetAttribute("Wound"))
check("wounds heal on their own", Needs.WOUND_HEAL > 0)
CS.despawn(cm)

-- forged calls
local fake = { UserId = 31337 }
for _ = 1, 5 do
	AS.handle(fake :: any, "addBot", nil)
end
check("a forged admin call does nothing", #BS.list() == 0)

check("bots are capped", Admin.BOTS.max >= 2 and Admin.BOTS.max <= 10)

-- panel -----------------------------------------------------------------------------------------------------------------
local holder = Instance.new("ScreenGui")
local refs = Panel.build(holder, {
	{ title = "World", rows = { { name = "Weather", group = "weather", cols = 5, items = { { "Clear", "weather", "Clear" }, { "Rain", "weather", "Rain" } } } } },
	{ title = "Bots", rows = { { cols = 2, items = { { "Add bot", "addBot" }, { "Remove", "clearBots" } } } } },
})
check("the panel builds its buttons", #refs.buttons == 4 and refs.buttons[1]:GetAttribute("Cmd") == "weather")
Panel.light(refs, "weather", "Rain")
check("the current value is lit", refs.groups.weather[2]:FindFirstChildOfClass("UIGradient") ~= nil)
check("the list scrolls to fit", refs.list.CanvasSize.Y.Offset > 100)
holder:Destroy()
me:Destroy()
floor:Destroy()

-- v46 JOIN a player: only a clean user name passes
check("JOIN: a user name passes, trimmed and without @", select(2, Admin.check("join", "  @Farx_01 ")) == "Farx_01" and Admin.check("join", "Farx_01") == "join")
check("JOIN: junk names are refused", Admin.check("join", "ab") == nil and Admin.check("join", "a b c") == nil and Admin.check("join", string.rep("x", 21)) == nil and Admin.check("join", 42) == nil and Admin.check("join", "x;drop") == nil)

print(table.concat(results, "\n"))
print(string.format("%d checks, %d failed", #results, failed))
return string.format("%d checks, %d failed", #results, failed)
