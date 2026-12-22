-- v53: the Marksman, the daily gift, the larger lobby.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Shared = ReplicatedStorage.Shared
local Services = ServerScriptService.Server.Services
local Controllers = StarterPlayer.StarterPlayerScripts.Client.Controllers
local Progress = require(Shared.Progress)
local Enemies = require(Shared.Enemies)
local Daily = require(Shared.Daily)
local Shop = require(Shared.Shop)
local Theme = require(Shared.Ui.Theme)
local CG = require(Services.CargoService)
local PS = require(Services.ProgressService)
local DataService = require(Services.DataService)

-- the Marksman -------------------------------------------------------------------------------------------------------
do
	local d = Progress.clean(Progress.defaults())
	d.Owned.Classes.Marksman = true
	d.Class = "Marksman"
	local lo = Progress.loadout(d)
	check("the Marksman brings a flintlock and 40 rounds", lo.rounds == 40 and table.find(lo.start, "Flintlock") ~= nil)
	local attrs = {}
	local fake = { Name = "T33", DisplayName = "T33", UserId = -33, Parent = Workspace }
	function fake:GetAttribute(k)
		return attrs[k]
	end
	function fake:SetAttribute(k, v)
		attrs[k] = v
	end
	attrs.PouchBonus = lo.pouch
	PS.startKit(fake, nil, lo)
	check("40 rounds on the player, gun in the bag", attrs.Rounds == 40 and string.find(tostring(attrs.Bag), "Flintlock") ~= nil, tostring(attrs.Rounds) .. " " .. tostring(attrs.Bag))
	local got, total = CG.addPouch(fake)
	check("a pouch gives the Marksman 9", got == 9 and total == 49)
	attrs.PouchBonus = 0
	check("and everyone else 6", (CG.addPouch(fake)) == 6)
	attrs.Rounds = 12
	PS.leaveKit(fake)
	attrs = {}
	local again = { UserId = -33, Name = "T33", DisplayName = "T33", Parent = Workspace, GetAttribute = fake.GetAttribute, SetAttribute = fake.SetAttribute }
	PS.startKit(again, nil, lo)
	check("leaving and coming back gives no second gun, only the rounds left", attrs.Rounds == 12 and not string.find(tostring(attrs.Bag), "Flintlock"), tostring(attrs.Rounds) .. " " .. tostring(attrs.Bag))
	local gun, club = Enemies.WEAPONS.Flintlock, Enemies.WEAPONS.Club
	check("the gun reloads 25% faster, a club does not change", math.abs(Enemies.cooldown(gun, lo.reload) - gun.cooldown * 0.75) < 1e-6 and Enemies.cooldown(club, lo.reload) == club.cooldown and Enemies.cooldown(gun, nil) == gun.cooldown)
	local plain = Progress.loadout(Progress.defaults())
	check("other classes start without rounds", plain.rounds == 0 and plain.reload == 1 and plain.pouch == 0)
	check("its icon exists", Theme.IMG.target ~= nil and Theme.IMG.gift ~= nil)
end

-- the daily gift -----------------------------------------------------------------------------------------------------
do
	local D = 86400
	local now = 20000 * D + 500
	local d = DataService.reconcile({ Silver = 0 })
	check("an old profile has today's gift waiting", d.DailyDay == 0 and Daily.ready(d.DailyDay, now))
	check("day 1 pays 40 silver", Daily.claim(d, now, Shop.MAX_EACH) == 1 and d.Silver == 40)
	check("the same day pays once", Daily.claim(d, now + 60, Shop.MAX_EACH) == nil and d.Silver == 40)
	check("a clock set back pays nothing", Daily.claim(d, now - D, Shop.MAX_EACH) == nil)
	check("after ten missed days the next gift is still day 2", Daily.claim(d, now + 10 * D, Shop.MAX_EACH) == 2 and d.Silver == 100)
	check("day 3 is two bandages for the road", Daily.claim(d, now + 11 * D, Shop.MAX_EACH) == 3 and d.Supplies.bandage == 2)
	d.Supplies.torch = Shop.MAX_EACH
	for i = 4, 7 do
		Daily.claim(d, now + (8 + i) * D, Shop.MAX_EACH)
	end
	check("supplies never go over the shop's limit", d.Supplies.torch == Shop.MAX_EACH)
	check("a full week pays 550 silver, then starts over", d.Silver == 550 and Daily.slot(d.DailyCount) == 1, d.Silver)
	local real = true
	for _, g in Daily.GIFTS do
		real = real and (g.silver ~= nil or Shop.BY_ID[g.item] ~= nil)
	end
	check("every gift is real", real)
	check("the wait reads well", Daily.leftText(20000 * D + D - 3 * 3600 - 60) == "3h 1m" and Daily.leftText(20000 * D + D - 300) == "5m")

	local Panel = require(Shared.Ui.DailyPanel)
	local root = Instance.new("Frame")
	local refs = Panel.build(root)
	Panel.fill(refs, 2, true, "1h")
	check("panel: two ticked, day 3 framed, CLAIM", refs.tiles[2].tick.Visible and not refs.tiles[3].tick.Visible and refs.tiles[3].rim.Color == Theme.gold and refs.claimLabel.Text == "CLAIM")
	Panel.fill(refs, 7, false, "1h")
	check("panel: a finished week stays ticked until midnight", refs.tiles[7].tick.Visible and refs.tiles[1].tick.Visible and refs.claimLabel.Text == "CLAIMED")
	Panel.fill(refs, 7, true, "1h")
	check("panel: a new week starts clean", not refs.tiles[1].tick.Visible and refs.tiles[1].rim.Color == Theme.gold)
	root:Destroy()
	check("the remote exists", require(Shared.Net).server().Daily ~= nil)
	for _, name in { "DailyController", "GroupController", "HudController", "EnemyController" } do
		local ok, err = pcall(require, Controllers[name])
		check("client module compiles: " .. name, ok, err)
	end
	check("the service compiles", pcall(require, Services.DailyService))
end

-- the lobby ----------------------------------------------------------------------------------------------------------
local lobby = Workspace:FindFirstChild("Lobby")
check("lobby present", lobby ~= nil)
if lobby then
	local spawn = lobby.LobbySpawn.Position
	local wallTop, palmLow, palms = 0, math.huge, 0
	for _, m in lobby.Walls:GetChildren() do
		if m.Name == "Wall" and m:IsA("Model") then
			local cf, size = m:GetBoundingBox()
			wallTop = math.max(wallTop, cf.Y + size.Y / 2)
		end
	end
	for _, m in lobby.Plaza:GetChildren() do
		if m.Name == "GrandPalm" then
			local cf, size = m:GetBoundingBox()
			palms += 1
			palmLow = math.min(palmLow, cf.Y + size.Y / 2)
		end
	end
	check("palms stand over the walls", palms == 2 and palmLow > wallTop, string.format("%.1f over %.1f", palmLow, wallTop))
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local west = Workspace:Raycast(Vector3.new(0, 9, 0), Vector3.new(-200, 0, 0), params)
	check("the court is wide", west ~= nil and west.Distance > 45, west and west.Distance)
	-- from behind the spawn every caravan sign and the shop can be seen
	local eye = spawn + Vector3.new(0, 7, 13)
	local hidden = {}
	for _, z in lobby.CaravanZones:GetDescendants() do
		if z:IsA("BasePart") and z.Name == "ZoneSign" then
			local hit = Workspace:Raycast(eye, (z.Position - eye) * 1.05, params)
			if not hit or not hit.Instance:IsDescendantOf(z.Parent) then
				table.insert(hidden, z.Parent.Name .. " behind " .. (if hit then hit.Instance:GetFullName() else "?"))
			end
		end
	end
	check("no palm or lamp hides a caravan sign from the spawn", #hidden == 0, table.concat(hidden, "; "))
	local station, spot
	for _, d in lobby:GetDescendants() do
		if d.Name == "Station" and d:GetAttribute("Station") == "Shop" then
			station = d
		elseif d.Name == "LobbyCamel" and d:GetAttribute("Mode") == "Wander" then
			spot = d
		end
	end
	local clear = Workspace:Raycast(Vector3.new(spawn.X, 5, spawn.Z), Vector3.new(station.Position.X, 5, station.Position.Z) - Vector3.new(spawn.X, 5, spawn.Z), params)
	check("a straight walk from the spawn to the shop", clear == nil, clear and clear.Instance:GetFullName())
	local trees = {}
	for _, m in lobby:GetDescendants() do
		if m.Name == "GrandPalm" and m:IsA("Model") then
			local at = m:GetBoundingBox().Position
			if at.Z < spawn.Z and at.Z > -44 then
				table.insert(trees, tostring(at))
			end
		end
	end
	check("no palm stands between the spawn and the caravans", #trees == 0, table.concat(trees, "; "))
	check("the shop is under 4 s away", (station.Position - spawn).Magnitude / 16 < 4, (station.Position - spawn).Magnitude)
	local over = OverlapParams.new()
	local block = 0
	for _, p in Workspace:GetPartBoundsInBox(CFrame.new(spot.Position + Vector3.new(0, 5, 0)), Vector3.new(10, 7, 10), over) do
		block += if p.CanCollide then 1 else 0
	end
	check("the wandering camel has room", block == 0, block)
end

for _, r in results do
	print(r)
end
print(string.format("STEP33 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
