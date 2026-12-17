-- 8c camp and night. Hold wood and USE: a fire at your feet, or more wood on the fire you stand by. Fires burn
-- down on their own, warm everyone near (PlayerService.extraHeat) and leave a ring of stones that fades away.
-- Hold a tent and USE: it is pitched in front of you, door towards you, if there is flat, empty ground. A tent is
-- a roof (shelter from the cold) with two beds: Sleep lies you down (only after dark), the owner can Pack it up.
-- The more of the caravan sleeps, the faster the night runs (RoadService.state.scale). Sleepers wake at dawn, if
-- the tent goes, or when they move.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Camp = require(ReplicatedStorage.Shared.Camp)
local CampModels = require(ReplicatedStorage.Shared.CampModels)
local Water = require(ReplicatedStorage.Shared.Water)
local PlayerService = require(script.Parent.PlayerService)
local CargoService = require(script.Parent.CargoService)
local CamelService = require(script.Parent.CamelService)
local RoadService = require(script.Parent.RoadService)

local CampService = {}

CampService.MAX_FIRES = 16
CampService.ASH_TIME = 90 -- a burnt-out fire's stones stay this long
CampService.TENT_GAP = 14 -- tents keep this far apart
CampService.TENT_AHEAD = 7.5 -- the tent's middle, in front of you
CampService.COLD_HOUR = 21.5 -- the evening warning goes out at this hour

local fires = {} -- model -> { fuel = seconds left, out = seconds since it went out, born = os.clock() }
local tents = {} -- model -> { owner = player, beds = { [i] = player } }
local sleeping = {} -- player -> { tent = model, bed = i }
CampService.fires = fires
CampService.tents = tents
CampService.sleeping = sleeping

local remotes
local folder
local seed = 0
local S = { warned = false, tick = 0 }
CampService.state = S

local function campFolder()
	if not folder or not folder.Parent then
		folder = Workspace:FindFirstChild("Camp") or Instance.new("Folder")
		folder.Name = "Camp"
		folder.Parent = Workspace
	end
	return folder
end

local function alive(player)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return root, hum
	end
	return nil, nil
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function tell(player, text)
	if remotes and typeof(player) == "Instance" and player.Parent then
		remotes.Cargo:FireClient(player, "msg", text)
	end
end

local function notify(player, tone, title, text, icon)
	if not remotes then
		return
	end
	if player == nil then
		remotes.Notify:FireAllClients(tone, title, text, icon)
	elseif typeof(player) == "Instance" and player.Parent then
		remotes.Notify:FireClient(player, tone, title, text, icon)
	end
end

local function event(kind, ...)
	if remotes then
		remotes.Camp:FireAllClients(kind, ...)
	end
end

-- what the ground raycasts and the room checks skip: people, camels, loose things, birds, the camp itself
local function ignoreList(who)
	local list = { campFolder() }
	if who and who.Character then
		table.insert(list, who.Character)
	end
	for _, name in { "Camels", "Loose", "Birds" } do
		local f = Workspace:FindFirstChild(name)
		if f then
			table.insert(list, f)
		end
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	return list
end

function CampService.ground(pos, who)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoreList(who)
	local hit = Workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), params)
	if hit and hit.Normal.Y > 0.8 then
		return hit.Position
	end
	return nil
end

-- fires ------------------------------------------------------------------------------------------------------

function CampService.fireNear(pos, range)
	local best, bestD = nil, range
	for model in fires do
		local ash = model.PrimaryPart
		if ash then
			local d = flat(ash.Position - pos).Magnitude
			if d <= bestD then
				best, bestD = model, d
			end
		end
	end
	return best, bestD
end

local function publishFire(model, rec)
	local shown = math.ceil(rec.fuel)
	if model:GetAttribute("Fuel") ~= shown then
		model:SetAttribute("Fuel", shown)
	end
	local light = model.PrimaryPart and model.PrimaryPart:FindFirstChild("Flame") and model.PrimaryPart.Flame:FindFirstChildOfClass("PointLight")
	if light then
		light.Enabled = rec.fuel > 0
		light.Brightness = if rec.fuel < Camp.EMBERS then 0.9 else 2.2
		light.Range = if rec.fuel < Camp.EMBERS then 14 else 26
	end
end

function CampService.makeFire(pos, fuel)
	seed += 1
	local model = CampModels.fire(CFrame.new(pos) * CFrame.Angles(0, seed * 1.7, 0), seed)
	model:SetAttribute("FuelMax", Camp.FIRE_MAX)
	local flame = model.PrimaryPart:FindFirstChild("Flame")
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 156, 74)
	light.Shadows = true
	light.Parent = flame
	local rec = { fuel = math.min(fuel, Camp.FIRE_MAX), born = os.clock() }
	fires[model] = rec
	publishFire(model, rec)
	CollectionService:AddTag(model, "Campfire")
	model.Parent = campFolder()
	-- too many fires: the oldest dead one goes, else the oldest
	local count, oldest, oldestDead = 0, nil, nil
	for m, r in fires do
		count += 1
		if not oldest or r.born < fires[oldest].born then
			oldest = m
		end
		if r.fuel <= 0 and (not oldestDead or r.born < fires[oldestDead].born) then
			oldestDead = m
		end
	end
	if count > CampService.MAX_FIRES then
		local gone = oldestDead or oldest
		fires[gone] = nil
		gone:Destroy()
	end
	return model
end

-- hold wood and USE: feed the fire you stand by, else light one in front of you. Returns ok, "fed"/"lit" or why not
function CampService.light(player, fuel)
	local root, hum = alive(player)
	if not root or not hum then
		return false, "You cannot do that now"
	end
	if hum.Sit then
		return false, "Get down from your camel first"
	end
	local near = CampService.fireNear(root.Position, Camp.FIRE_REACH)
	if near then
		local rec = fires[near]
		if rec.fuel >= Camp.FIRE_MAX - 5 then
			return false, "The fire is burning high already"
		end
		rec.fuel = math.min(Camp.FIRE_MAX, rec.fuel + fuel)
		rec.out = nil
		publishFire(near, rec)
		event("fed", near.PrimaryPart.Position, rec.fuel, player.UserId)
		return true, "fed"
	end
	local spot = CampService.ground(root.Position + flat(root.CFrame.LookVector).Unit * 2.5, player)
	if not spot then
		return false, "No ground for a fire here"
	end
	if CampService.fireNear(spot, Camp.FIRE_GAP) then
		return false, "Too close to another fire"
	end
	for model in tents do
		if model.PrimaryPart and flat(model.PrimaryPart.Position - spot).Magnitude < 6.5 then
			return false, "Too close to the tent"
		end
	end
	local model = CampService.makeFire(spot, fuel)
	event("lit", model.PrimaryPart.Position, fuel, player.UserId)
	if CampService.onLit then
		task.spawn(CampService.onLit, player)
	end
	return true, "lit"
end

function CampService.stepFires(dt)
	for model, rec in fires do
		if not model.Parent then
			fires[model] = nil
			continue
		end
		if rec.fuel > 0 then
			rec.fuel = math.max(0, rec.fuel - dt)
			if rec.fuel == 0 then
				event("out", model.PrimaryPart.Position)
			end
		else
			rec.out = (rec.out or 0) + dt
			if rec.out > CampService.ASH_TIME then
				fires[model] = nil
				model:Destroy()
				continue
			end
		end
		publishFire(model, rec)
	end
end

-- where fires burn now (jackals keep away from them)
function CampService.burning()
	local out = {}
	for model, rec in fires do
		local ash = model.PrimaryPart
		if ash and rec.fuel > 0 then
			table.insert(out, ash.Position)
		end
	end
	return out
end

-- degrees of warmth a player gets: the best fire in full, a third of the others, plus a held torch or fire pot and
-- the camel under you
function CampService.heatFor(player, root, hum)
	local best, extra = 0, 0
	for model, rec in fires do
		local ash = model.PrimaryPart
		if ash and rec.fuel > 0 then
			local h = Camp.heat(flat(ash.Position - root.Position).Magnitude, rec.fuel)
			if h > best then
				extra += best / 3
				best = h
			else
				extra += h / 3
			end
		end
	end
	local p = CargoService.people[player]
	local id = p and (p.Carry[1] or (p.held > 0 and p.Bag[p.held]) or nil)
	local carried = id and Camp.CARRY_HEAT[id] or 0
	local ride = 0
	if hum and hum.Sit then
		local camel = hum.SeatPart and hum.SeatPart.Parent
		ride = Camp.RIDE_HEAT + (camel and camel:GetAttribute("RideHeat") or 0)
	end
	-- v27: standing in a pond (or still wet from one) cools you
	local wet = Water.cool(player:GetAttribute("InWater") == true, player:GetAttribute("Wet") == true)
	return best + math.min(extra, 8) + carried + ride - wet
end

-- tents ------------------------------------------------------------------------------------------------------

local function promptOn(parent, name, action, short, key, hold)
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = action
	p.ObjectText = "Tent"
	p.KeyboardKeyCode = key
	p.GamepadKeyCode = if key == Enum.KeyCode.E then Enum.KeyCode.ButtonX else Enum.KeyCode.ButtonY
	p.HoldDuration = hold
	p.MaxActivationDistance = 9
	p.RequiresLineOfSight = false
	p.Style = Enum.ProximityPromptStyle.Custom
	p:SetAttribute("Short", short)
	p:SetAttribute("Off", false)
	p.Parent = parent
	return p
end

-- the room a tent needs: nothing solid in its footprint up to the roof
local function roomFor(cf, who)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoreList(who)
	local t = CampModels.TENT
	local box = cf * CFrame.new(0, 0.6 + t.ridge / 2, -t.awning / 2)
	for _, part in Workspace:GetPartBoundsInBox(box, Vector3.new(t.w + 0.6, t.ridge, t.d + t.awning), params) do
		if part.CanCollide and part.Transparency < 0.9 then
			return false
		end
	end
	return true
end

function CampService.pitchAt(cf, owner)
	local model = CampModels.tent(cf)
	model:SetAttribute("Owner", if owner then owner.UserId else 0)
	model:SetAttribute("OwnerName", if owner then owner.DisplayName else "")
	local floor = model.PrimaryPart
	local inside = Instance.new("Attachment")
	inside.Name = "SleepPoint"
	inside.Position = Vector3.new(0, 1.8, -1.2)
	inside.Parent = floor
	local sleepPrompt = promptOn(inside, "Sleep", "Sleep", "SLEEP", Enum.KeyCode.E, 0.3)
	local packPrompt = promptOn(floor:FindFirstChild("Door"), "Pack", "Pack up", "PACK", Enum.KeyCode.T, 1)
	tents[model] = { owner = owner, beds = {} }
	sleepPrompt.Triggered:Connect(function(player)
		if sleeping[player] then
			CampService.wake(player)
			return
		end
		local ok, why = CampService.sleep(player, model)
		if not ok then
			tell(player, why)
		end
	end)
	packPrompt.Triggered:Connect(function(player)
		local ok, why = CampService.pack(player, model)
		if not ok then
			tell(player, why)
		end
	end)
	CollectionService:AddTag(model, "Tent")
	model.Parent = campFolder()
	return model
end

-- hold a tent and USE: pitched in front of you, door towards you. Returns ok or why not
function CampService.pitch(player)
	local root, hum = alive(player)
	if not root or not hum then
		return false, "You cannot do that now"
	end
	if hum.Sit then
		return false, "Get down from your camel first"
	end
	local look = flat(root.CFrame.LookVector)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	local feet = CampService.ground(root.Position, player)
	local spot = CampService.ground(root.Position + look * CampService.TENT_AHEAD, player)
	if not spot or not feet or math.abs(spot.Y - feet.Y) > 2.5 then
		return false, "Find flat open ground for the tent"
	end
	for model in tents do
		if model.PrimaryPart and flat(model.PrimaryPart.Position - spot).Magnitude < CampService.TENT_GAP then
			return false, "Too close to another tent"
		end
	end
	if CampService.fireNear(spot, 7) then
		return false, "Too close to the fire"
	end
	local cf = CFrame.lookAt(spot, Vector3.new(root.Position.X, spot.Y, root.Position.Z))
	if not roomFor(cf, player) then
		return false, "Something is in the way, find open ground"
	end
	local model = CampService.pitchAt(cf, player)
	event("pitched", model.PrimaryPart.Position, 0, player.UserId)
	return true
end

function CampService.pack(player, model)
	local rec = tents[model]
	if not rec then
		return false, "The tent is gone"
	end
	if rec.owner ~= player then
		return false, "Only " .. (model:GetAttribute("OwnerName") or "its owner") .. " can pack it up"
	end
	for _, who in rec.beds do
		CampService.wake(who)
	end
	local pos = model.PrimaryPart.Position
	tents[model] = nil
	model:Destroy()
	CargoService.give(player, "Tent")
	event("packed", pos, 0, player.UserId)
	return true
end

-- sleep -------------------------------------------------------------------------------------------------------

function CampService.sleep(player, model)
	local rec = tents[model]
	if not rec then
		return false, "The tent is gone"
	end
	if not Camp.canSleep(Workspace:GetAttribute("Hour") or 12) then
		return false, string.format("Too light to sleep, wait for dark (%d:00)", Camp.SLEEP_FROM)
	end
	local root, hum = alive(player)
	if not root or not hum or hum.Sit then
		return false, "You cannot lie down now"
	end
	local bed
	for i = 1, Camp.BEDS do
		local who = rec.beds[i]
		if not who or not sleeping[who] then
			bed = i
			break
		end
	end
	if not bed then
		return false, "Both beds are taken"
	end
	local part = model:FindFirstChild("Bed" .. bed)
	if not part then
		return false, "The tent is gone"
	end
	rec.beds[bed] = player
	sleeping[player] = { tent = model, bed = bed }
	CargoService.setUsing(player, false)
	PlayerService.markTeleport(player, 2)
	hum.PlatformStand = true
	root.Anchored = true
	player.Character:PivotTo(part.CFrame * CFrame.new(0, 0.7, -0.4) * CFrame.Angles(math.rad(90), 0, 0))
	player:SetAttribute("Sleeping", true)
	local camel = CamelService.ownedBy(player)
	local camelRoot = camel and camel:FindFirstChild("Root")
	if camelRoot and flat(camelRoot.Position - root.Position).Magnitude < 80 then
		CamelService.rest(camel)
	end
	if remotes and typeof(player) == "Instance" then
		remotes.Camp:FireClient(player, "slept")
	end
	return true
end

function CampService.wake(player, why)
	local s = sleeping[player]
	if not s then
		return false
	end
	sleeping[player] = nil
	local rec = tents[s.tent]
	if rec and rec.beds[s.bed] == player then
		rec.beds[s.bed] = nil
	end
	if player.Parent then
		player:SetAttribute("Sleeping", false)
	end
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if root and hum then
		PlayerService.markTeleport(player, 2)
		root.Anchored = false
		hum.PlatformStand = false
		local floor = s.tent.Parent and s.tent.PrimaryPart
		if floor then
			local t = CampModels.TENT
			ch:PivotTo(floor.CFrame * CFrame.new((if s.bed == 1 then -1 else 1) * 1.2, 3, -t.d / 2 - 1.2))
		else
			ch:PivotTo(CFrame.new(root.Position + Vector3.new(0, 2.5, 0)))
		end
	end
	if remotes and typeof(player) == "Instance" and player.Parent then
		remotes.Camp:FireClient(player, "woke", why)
	end
	return true
end

function CampService.sleepers()
	local n = 0
	for _ in sleeping do
		n += 1
	end
	return n
end

function CampService.stepSleep()
	local hour = Workspace:GetAttribute("Hour") or 12
	local dawn = not Camp.canSleep(hour)
	for player, s in sleeping do
		local root = alive(player)
		if not player.Parent or not root or not s.tent.Parent then
			CampService.wake(player)
		elseif dawn then
			CampService.wake(player, "dawn")
		end
	end
	local total = 0
	for _, p in Players:GetPlayers() do
		if alive(p) then
			total += 1
		end
	end
	local asleep = CampService.sleepers()
	local scale = Camp.timeScale(asleep, math.max(total, asleep))
	RoadService.state.scale = scale
	if Workspace:GetAttribute("NightSpeed") ~= scale then
		Workspace:SetAttribute("NightSpeed", scale)
	end
	-- the warning before the cold
	local evening = hour >= CampService.COLD_HOUR or hour < Camp.SLEEP_TO
	if evening and not S.warned then
		S.warned = true
		notify(nil, "warn", "The cold is coming", "make a fire or pitch a tent", "cold")
	elseif not evening and hour > 8 then
		S.warned = false
	end
end

function CampService.step(dt)
	CampService.stepFires(dt)
	S.tick += dt
	if S.tick >= 0.25 then
		S.tick = 0
		CampService.stepSleep()
	end
end

function CampService.start()
	remotes = Net.server()
	campFolder()
	CargoService.onCamp = function(player, _id, u)
		if not Config.isJourney() then
			tell(player, "Save it for the road")
			return false
		end
		local ok, why
		if u.stat == "Fire" then
			ok, why = CampService.light(player, u.amount)
		else
			ok, why = CampService.pitch(player)
		end
		if not ok then
			tell(player, why)
		end
		return ok
	end
	PlayerService.extraHeat = CampService.heatFor
	remotes.Camp.OnServerEvent:Connect(function(player, action)
		if action == "wake" then
			CampService.wake(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		CampService.wake(player)
	end)
	if not Config.isJourney() then
		return
	end
	RunService.Heartbeat:Connect(function(dt)
		local ok, err = pcall(CampService.step, dt)
		if not ok then
			warn("[Kervan] camp step: " .. tostring(err))
		end
	end)
end

return CampService
