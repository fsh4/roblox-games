-- Step 8e: the night's enemies, owned by the server. Raiders are R15 people dressed from the avatar shop through a
-- HumanoidDescription, holding real Roblox gear, with Roblox's own R15 clips played on their Animator. Some go for
-- people, the rest for the camels' bags: they kneel at a camel, take its dearest thing and run; killing a thief drops
-- it. Jackals come in packs, circle out of reach and dart in one at a time; a burning fire or a held torch keeps them
-- off. More come the further the caravan has come, the colder the night and the more the camels carry. At dawn
-- whatever is left melts back into the desert. Players fight back with a club, a scimitar or a flintlock (Fight).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Enemies = require(Shared.Enemies)
local JackalRig = require(Shared.JackalRig)
local ScorpionRig = require(Shared.ScorpionRig)
local Outfit = require(Shared.Outfit)
local Items = require(Shared.Items)
local Cargo = require(Shared.Cargo)
local Sounds = require(Shared.Sounds)
local NpcTune = require(Shared.NpcTune)

local EnemyService = {}
EnemyService.manual = false -- tests: no spawning on its own

local CargoService, CampService, JourneyService, LifeService, RoadService, ClassLookService, PlayerService, CamelService
local remotes
local folder: Folder

local raiders = {} -- model -> record
local jackals = {} -- model -> record
local critters = {} -- model -> record (8d2 scorpions: they go for the camels' legs)
local packs = {}
local S = { night = false, leftJackals = 0, leftRaiders = 0, nextJackals = 0, nextRaiders = 0, cool = {}, kills = {}, count = 0, scale = Enemies.nightScale(1), nextDay = 0 }
EnemyService.state = S
EnemyService.raiders = raiders
EnemyService.jackals = jackals
EnemyService.critters = critters

local rng = Random.new()

local function pickOf(list)
	return list[rng:NextInteger(1, #list)]
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function rootOf(player)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 and not (LifeService and LifeService.isDead(player)) then
		return ch:FindFirstChild("HumanoidRootPart") :: BasePart?, hum
	end
	return nil, nil
end

-- v30: admin test bots (BotService) stand in for players: they are hunted, bitten and shot like them
EnemyService.extra = nil :: (() -> { any })?

local function people(): { any }
	local list: { any } = Players:GetPlayers()
	local extra = EnemyService.extra
	if extra then
		for _, b in extra() do
			table.insert(list, b)
		end
	end
	return list
end

local function standing()
	local out = {}
	for _, p in people() do
		local root = rootOf(p)
		if root then
			table.insert(out, p)
		end
	end
	return out
end

local function nearestPlayer(pos: Vector3, range: number)
	local best, bestD = nil, range
	for _, p in people() do
		local root = rootOf(p)
		if root then
			local d = flat(root.Position - pos).Magnitude
			if d < bestD then
				best, bestD = p, d
			end
		end
	end
	return best, bestD
end

local function sound(part: BasePart, key: string, volume: number, pitch: number?)
	local list = Sounds.SFX[key]
	local id = if type(list) == "table" then list[rng:NextInteger(1, #list)] else list
	if not id then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = Sounds.asset(id)
	s.Volume = volume
	s.PlaybackSpeed = (pitch or 1) * (0.92 + rng:NextNumber() * 0.16)
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = 110
	s.Parent = part
	s:Play()
	task.delay(4, s.Destroy, s)
end

local function notify(player, kind, title, text, icon)
	if not remotes then
		return
	end
	if player then
		if typeof(player) == "Instance" and player.Parent then
			remotes.Notify:FireClient(player, kind, title, text, icon)
		end
	else
		remotes.Notify:FireAllClients(kind, title, text, icon)
	end
end

-- enemies walk through camels like players do (the camels' group ignores the players' group)
local function asPlayers(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			pcall(function()
				d.CollisionGroup = "Players"
			end)
		end
	end
end

-- ground below a point, or nil (no floor streamed in there, or a roof)
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
local function ground(pos: Vector3): Vector3?
	local ignore: { Instance } = { folder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	local camels = Workspace:FindFirstChild("Camels")
	if camels then
		table.insert(ignore, camels)
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		table.insert(ignore, bots)
	end
	groundParams.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(pos + Vector3.new(0, 60, 0), Vector3.new(0, -160, 0), groundParams)
	if hit and hit.Normal.Y > 0.75 then
		return hit.Position
	end
	return nil
end

-- the floor just under a spot indoors (ground() would land on the roof)
local function floorAt(pos: Vector3): Vector3?
	ground(pos)
	local hit = Workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -12, 0), groundParams)
	return hit and hit.Position
end

-- a spot out in the dark around a player, on open ground
local function spawnSpot(around: Vector3): Vector3?
	for _ = 1, 12 do
		local a = rng:NextNumber() * math.pi * 2
		local d = rng:NextNumber(Enemies.SPAWN.near, Enemies.SPAWN.far)
		local at = ground(around + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d))
		if at and math.abs(at.Y - around.Y) < 25 then
			return at
		end
	end
	return nil
end

-- gear ----------------------------------------------------------------------------------------------------------

-- the Roblox gear the weapons and raiders hold, loaded once into ReplicatedStorage.WeaponLook (named by asset id)
function EnemyService.loadGear()
	local look = ReplicatedStorage:FindFirstChild("WeaponLook")
	if look then
		return look
	end
	local f = Instance.new("Folder")
	f.Name = "WeaponLook"
	local ids = {}
	for _, w in Enemies.WEAPONS do
		ids[w.gear] = true
	end
	for _, id in Enemies.RAIDER_GEAR do
		ids[id] = true
	end
	for id in ids do
		local tool = ClassLookService.gear(id)
		if tool then
			tool.Name = tostring(id)
			tool.Parent = f
		end
	end
	f.Parent = ReplicatedStorage
	return f
end

local function gearTool(id: number): Tool?
	local look = ReplicatedStorage:FindFirstChild("WeaponLook")
	local t = look and look:FindFirstChild(tostring(id))
	return if t and t:IsA("Tool") then t else nil
end
EnemyService.gearTool = gearTool

-- raiders -------------------------------------------------------------------------------------------------------

function EnemyService.raiderDescription(): HumanoidDescription
	local d = Instance.new("HumanoidDescription")
	d.HatAccessory = tostring(pickOf(Enemies.HATS))
	d.FaceAccessory = tostring(pickOf(Enemies.FACES))
	local c = pickOf(Enemies.CLOTHES)
	d.Shirt = c.shirt
	d.Pants = c.pants
	local t = pickOf(Enemies.SKIN)
	local skin = Color3.fromRGB(t[1], t[2], t[3])
	d.HeadColor, d.TorsoColor, d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = skin, skin, skin, skin, skin, skin
	d.HeightScale = rng:NextNumber(0.96, 1.06)
	d.WidthScale = rng:NextNumber(0.95, 1.05)
	return d
end

local function loadTracks(hum: Humanoid)
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local tracks = {}
	for _, name in { "idle", "walk", "run", "slash", "lunge", "flinch", "gunFire", "sit" } do
		local id = Enemies.ANIMS[name]
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. id
		local ok, track = pcall(animator.LoadAnimation, animator, a)
		if ok then
			track.Priority = if name == "slash" or name == "lunge" or name == "gunFire" then Enum.AnimationPriority.Action
				elseif name == "flinch" then Enum.AnimationPriority.Action2
				elseif name == "idle" then Enum.AnimationPriority.Idle
				else Enum.AnimationPriority.Movement
			track.Looped = name == "idle" or name == "walk" or name == "run" or name == "sit"
			tracks[name] = track
		end
	end
	return tracks
end

local function setMove(rec, name)
	if rec.moving == name then
		return
	end
	rec.moving = name
	for _, k in { "idle", "walk", "run" } do
		local t = rec.tracks[k]
		if t then
			if k == name then
				t:Play(0.25)
			elseif t.IsPlaying then
				t:Stop(0.25)
			end
		end
	end
end

function EnemyService.spawnRaider(pos: Vector3, opts)
	opts = opts or {}
	local ok, model = pcall(Players.CreateHumanoidModelFromDescriptionAsync, Players, EnemyService.raiderDescription(), Enum.HumanoidRigType.R15)
	if not ok or not model then
		warn("[Kervan] raider failed: " .. tostring(model))
		return nil
	end
	model.Name = "Raider"
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	if not hum or not root then
		model:Destroy()
		return nil
	end
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	local hp = math.floor((opts.health or Enemies.RAIDER.health) * (if opts.flat then 1 else S.scale.health) + 0.5)
	hum.MaxHealth = hp
	hum.Health = hp
	hum.WalkSpeed = Enemies.RAIDER.walk
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
	hum.HealthDisplayDistance = 60
	hum.NameDisplayDistance = 0
	hum.BreakJointsOnDeath = false
	local gun = if opts.gun ~= nil then opts.gun
		elseif opts.gear then opts.gear == Enemies.WEAPONS.Flintlock.gear
		else rng:NextNumber() < S.scale.guns
	local gearId = opts.gear or (if gun then Enemies.WEAPONS.Flintlock.gear else pickOf(Enemies.RAIDER_GEAR))
	local tool = gearTool(gearId)
	if tool then
		Outfit.hold(model, tool)
	end
	model:SetAttribute("Enemy", "Raider")
	asPlayers(model)
	local face = opts.face or (if opts.target then flat(opts.target - pos) else Vector3.new(0, 0, -1))
	if face.Magnitude < 1e-3 then
		face = Vector3.new(0, 0, -1)
	end
	model:PivotTo(CFrame.lookAt(pos + Vector3.new(0, 3, 0), pos + Vector3.new(0, 3, 0) + face.Unit))
	model.Parent = folder
	pcall(root.SetNetworkOwner, root, nil)
	NpcTune.lean(hum)
	local rec = {
		kind = "Raider",
		model = model,
		hum = hum,
		root = root,
		tracks = loadTracks(hum),
		mode = if gun then "fight"
			elseif opts.thief ~= nil then (if opts.thief then "steal" else "fight")
			else (if rng:NextNumber() < Enemies.RAIDER.thief then "steal" else "fight"),
		gun = gun,
		side = if rng:NextNumber() < 0.5 then 1 else -1,
		nextHit = 0,
		stealT = 0,
		loot = nil,
		lastPos = root.Position,
		stuckT = 0,
	}
	raiders[model] = rec
	if gun then
		model:SetAttribute("Gun", true)
	end
	setMove(rec, "idle")
	hum.Died:Connect(function()
		EnemyService.died(rec)
	end)
	if rng:NextNumber() < 0.6 then
		sound(root, "yell", 0.6, 1.15)
	end
	return model, rec
end

-- what a thief carries rides on its back where everyone can see it
local function carryLoot(rec, id: string)
	rec.loot = id
	rec.model:SetAttribute("Loot", id)
	local torso = rec.model:FindFirstChild("UpperTorso") :: BasePart?
	if not torso then
		return
	end
	local m = Items.build(id)
	m.Name = "Loot"
	local pp = m.PrimaryPart
	if pp then
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanQuery = false
				d.Massless = true
			end
		end
		local size = m:GetExtentsSize()
		local c0 = CFrame.new(0, -size.Y / 2 + 0.3, torso.Size.Z / 2 + size.Z / 2 + 0.1)
		m:PivotTo(torso.CFrame * c0)
		local w = Instance.new("Weld")
		w.Part0 = torso
		w.Part1 = pp
		w.C0 = c0
		w.C1 = pp.CFrame:Inverse() * m:GetPivot()
		w.Parent = pp
		m.Parent = rec.model
	end
end

local function camelTargets()
	local out = {}
	if not CargoService then
		return out
	end
	for model, r in CargoService.camelItems do
		local cr = model.Parent and model:FindFirstChild("Root")
		if cr and #r.items > 0 then
			table.insert(out, model)
		end
	end
	return out
end

local function nearestCamel(pos: Vector3)
	local best, bestD = nil, math.huge
	for _, model in camelTargets() do
		local d = flat(model.Root.Position - pos).Magnitude
		if d < bestD then
			best, bestD = model, d
		end
	end
	return best, bestD
end

-- a player takes damage from the night
local function hurtPlayer(player, amount: number, cause: string)
	local root, hum = rootOf(player)
	if not root or not hum then
		return false
	end
	if player:GetAttribute("Sleeping") and CampService and CampService.wake then
		CampService.wake(player, "attack")
	end
	player:SetAttribute("HurtBy", cause)
	hum:TakeDamage(amount)
	return true
end
EnemyService.hurtPlayer = hurtPlayer

local function face(rec, at: Vector3)
	local d = flat(at - rec.root.Position)
	if d.Magnitude > 0.1 then
		rec.root.CFrame = CFrame.lookAt(rec.root.Position, rec.root.Position + d.Unit)
	end
end

local function farFromAll(pos: Vector3, range: number): boolean
	local _, d = nearestPlayer(pos, range)
	return d >= range
end

function EnemyService.stepRaider(rec, dt: number, dawn: boolean)
	local hum, root = rec.hum, rec.root
	if hum.Health <= 0 or not root.Parent then
		return
	end
	local pos = root.Position
	-- v31: one called up by an admin fights by day too
	if rec.forced then
		dawn = false
	end
	if dawn and rec.mode ~= "flee" and not rec.day then
		rec.mode = "leave"
	end
	if rec.mount then
		EnemyService.stepRider(rec, dt)
		return
	end
	if rec.mode == "steal" then
		local camel, d = nearestCamel(pos)
		local foe, fd = nearestPlayer(pos, 12)
		if not camel then
			rec.mode = "fight"
		elseif foe and fd < 10 then
			rec.mode = "fight"
		elseif d > Enemies.RAIDER.stealReach then
			rec.stealT = 0
			hum.WalkSpeed = Enemies.RAIDER.run
			hum:MoveTo(camel.Root.Position)
		else
			hum:MoveTo(pos)
			face(rec, camel.Root.Position)
			if rec.stealT == 0 and rec.tracks.lunge then
				rec.tracks.lunge:Play(0.15)
			end
			rec.stealT += dt
			if rec.stealT >= Enemies.RAIDER.stealTime then
				local id = CargoService and CargoService.stealFromCamel(camel)
				if id then
					carryLoot(rec, id)
					sound(root, "grab", 0.8)
					local it = Items.get(id)
					notify(nil, "bad", "Raider at the camels!", "he took a " .. (if it then it.name else id), "warn")
					rec.mode = "flee"
				else
					rec.mode = "fight"
				end
			end
		end
	elseif rec.mode == "fight" then
		local foe, d = nearestPlayer(pos, 220)
		if not foe then
			rec.mode = "leave"
		elseif rec.gun then
			local froot = rootOf(foe) :: BasePart
			local G = Enemies.GUNMAN
			local away = flat(pos - froot.Position)
			away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(0, 0, 1)
			if d > G.far then
				hum.WalkSpeed = Enemies.RAIDER.run
				hum:MoveTo(froot.Position + away * (G.far - 6))
			elseif d < G.near then
				hum.WalkSpeed = Enemies.RAIDER.walk + 2
				hum:MoveTo(pos + away * 10)
			else
				-- sidestep while reloading: harder to hit
				hum.WalkSpeed = Enemies.RAIDER.walk
				hum:MoveTo(pos + Vector3.new(-away.Z, 0, away.X) * rec.side * 6)
			end
			if rec.aiming then
				face(rec, froot.Position)
			end
			EnemyService.gunStep(rec, foe, d)
		else
			local froot = rootOf(foe) :: BasePart
			if d > Enemies.RAIDER.reach then
				hum.WalkSpeed = if d > 18 then Enemies.RAIDER.run else Enemies.RAIDER.walk + 2
				hum:MoveTo(froot.Position - flat(froot.Position - pos).Unit * 2.5)
			else
				hum:MoveTo(pos)
				face(rec, froot.Position)
				local now = os.clock()
				if now >= rec.nextHit then
					rec.nextHit = now + Enemies.RAIDER.cooldown * rng:NextNumber(0.85, 1.2)
					if rec.tracks.slash then
						rec.tracks.slash:Play(0.1)
					end
					sound(root, "swing", 0.7)
					task.delay(0.32, function()
						if hum.Health <= 0 then
							return
						end
						local r2 = rootOf(foe)
						if r2 and Enemies.inSwing(root.Position, root.CFrame.LookVector, r2.Position, Enemies.RAIDER.reach + 1.5) then
							if hurtPlayer(foe, Enemies.RAIDER.damage, "Raider") then
								sound(r2, "hit", 0.8)
							end
						end
					end)
				end
			end
		end
	else
		-- flee (with loot) or leave (dawn, no one left): run away from the nearest player and vanish far out
		local foe = nearestPlayer(pos, 400)
		local away = Vector3.new(0, 0, 1)
		if foe then
			local froot = rootOf(foe) :: BasePart
			local v = flat(pos - froot.Position)
			if v.Magnitude > 0.1 then
				away = v.Unit
			end
		end
		hum.WalkSpeed = Enemies.RAIDER.run
		hum:MoveTo(pos + away * 30)
		if farFromAll(pos, Enemies.SPAWN.gone) then
			if rec.loot then
				local it = Items.get(rec.loot)
				notify(nil, "bad", "Raider escaped", "with a " .. (if it then it.name else rec.loot), "warn")
			end
			EnemyService.remove(rec)
			return
		end
	end
	-- stuck on a wall or a step: hop
	local moved = flat(root.Position - rec.lastPos).Magnitude
	rec.lastPos = root.Position
	if hum.MoveDirection.Magnitude > 0.1 and moved < dt * 2 then
		rec.stuckT += dt
		if rec.stuckT > 0.8 then
			hum.Jump = true
			rec.stuckT = 0
		end
	else
		rec.stuckT = 0
	end
	local speed = flat(root.AssemblyLinearVelocity).Magnitude
	setMove(rec, if speed > 12 then "run" elseif speed > 1.5 then "walk" else "idle")
	local t = rec.tracks[rec.moving]
	local stride = Enemies.STRIDE[rec.moving]
	if t and stride then
		t:AdjustSpeed(math.clamp(speed / stride, 0.6, 1.4))
	end
end

-- v27 gunmen and riders ----------------------------------------------------------------------------------------

local gunParams = RaycastParams.new()
gunParams.FilterType = Enum.RaycastFilterType.Exclude

-- a gunman's shot: the gun comes up with a click everyone can hear, a short aim, then the shot. Far, fast
-- targets are missed more often; a wall or a rock between them stops it.
function EnemyService.gunStep(rec, foe, d: number)
	local G = Enemies.GUNMAN
	local now = os.clock()
	if rec.aiming or now < rec.nextHit or d > G.reach then
		return
	end
	rec.nextHit = now + G.cooldown * rng:NextNumber(0.85, 1.3)
	rec.aiming = true
	if rec.tracks.gunFire then
		rec.tracks.gunFire:Play(0.1)
	end
	sound(rec.root, "click", 0.7, 0.7)
	task.delay(G.aim, function()
		rec.aiming = false
		if rec.dead or rec.hum.Health <= 0 or not rec.root.Parent then
			return
		end
		local froot = rootOf(foe)
		if not froot then
			return
		end
		local head = rec.model:FindFirstChild("Head") :: BasePart?
		local from = if head then head.Position else rec.root.Position + Vector3.new(0, 1.5, 0)
		local aim = froot.Position
		local dist = (aim - from).Magnitude
		if dist > G.reach + 10 then
			return
		end
		gunParams.FilterDescendantsInstances = { folder, Workspace:FindFirstChild("Camels") or folder }
		local r = Workspace:Raycast(from, aim - from, gunParams)
		local clear = not r or (foe.Character ~= nil and r.Instance:IsDescendantOf(foe.Character))
		local to
		if clear and rng:NextNumber() < Enemies.hitChance(dist, flat(froot.AssemblyLinearVelocity).Magnitude, rec.mount ~= nil) then
			to = aim
			if hurtPlayer(foe, G.damage, "Raider") then
				sound(froot, "hit", 0.8)
			end
		elseif r and not clear then
			to = r.Position
		else
			to = aim + Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.2, 1), rng:NextNumber(-1, 1)).Unit * rng:NextNumber(3, 6)
		end
		sound(rec.root, "shot", 0.9)
		if remotes then
			remotes.Fight:FireAllClients("shot", rec.model, from, to)
		end
		rec.side = -rec.side
	end)
end

-- a camel with nobody on it bolts away from people and is gone once out of sight
local function bolt(st)
	local R = Enemies.RIDER
	st.drive = { point = st.model.Root.Position, speed = R.flee, gap = 2 }
	st.model:SetAttribute("Riderless", true)
	task.spawn(function()
		local born = os.clock()
		while st.model.Parent and st.drive do
			local root = st.model:FindFirstChild("Root") :: BasePart?
			if not root then
				break
			end
			local pos = root.Position
			local foe = nearestPlayer(pos, 400)
			local froot = foe and rootOf(foe)
			local away = flat(root.CFrame.LookVector)
			if froot then
				local v = flat(pos - froot.Position)
				if v.Magnitude > 0.1 then
					away = v.Unit
				end
			end
			st.drive.point = pos + away * 60
			if os.clock() - born > R.fleeFor or (os.clock() - born > 4 and farFromAll(pos, Enemies.SPAWN.gone)) then
				break
			end
			task.wait(0.5)
		end
		if st.model.Parent and CamelService then
			CamelService.despawn(st.model)
		end
	end)
end

-- the rider is off: the camel bolts
local function dismount(rec)
	local st = rec.mount
	if not st then
		return
	end
	rec.mount = nil
	st.drive = nil
	local w = rec.root:FindFirstChild("RiderWeld")
	if w then
		w:Destroy()
	end
	rec.hum.PlatformStand = false
	if rec.tracks and rec.tracks.sit then
		rec.tracks.sit:Stop(0.2)
	end
	if st.model.Parent then
		bolt(st)
	end
end
EnemyService.dismount = dismount

-- a shot or blow on a rider's camel: at 0 it throws its rider and bolts
function EnemyService.hurtCamel(rec, amount: number)
	local st = rec.mount
	if not st or not st.model.Parent then
		return false
	end
	st.hp = (st.hp or Enemies.RIDER.camelHealth) - amount
	local root = st.model:FindFirstChild("Root") :: BasePart?
	if root then
		sound(root, "hit", 0.8, 0.8)
	end
	if st.hp <= 0 then
		dismount(rec)
		if rec.hum.Health > 0 then
			rec.mode = "fight"
		end
	end
	return true
end

-- the raider whose camel a part belongs to
local function riderOfCamel(inst: Instance)
	for _, rec in raiders do
		if rec.mount and inst:IsDescendantOf(rec.mount.model) then
			return rec
		end
	end
	return nil
end

-- a rider circles its target at a gun's distance, keeps pace with it and shoots from the saddle; at dawn (or
-- when a day ambush has run its time) it rides off and is gone
function EnemyService.stepRider(rec, dt: number)
	local st = rec.mount
	local R = Enemies.RIDER
	if not st or not st.model.Parent then
		rec.mount = nil
		return
	end
	local pos = rec.root.Position
	local leaving = rec.mode == "leave" or (rec.day and not rec.forced and os.clock() - rec.born > R.dayLife)
	local foe, d = nearestPlayer(pos, 300)
	if not foe then
		leaving = true
	end
	if leaving then
		rec.mode = "leave"
		local away = Vector3.new(0, 0, 1)
		if foe then
			local v = flat(pos - (rootOf(foe) :: BasePart).Position)
			if v.Magnitude > 0.1 then
				away = v.Unit
			end
		end
		st.drive.point = pos + away * 60
		st.drive.speed = R.speed
		if farFromAll(pos, Enemies.SPAWN.gone) then
			EnemyService.remove(rec)
		end
		return
	end
	local froot = rootOf(foe) :: BasePart
	local gap = R.gap + (rec.lane or 0) * R.spread
	st.drive.point = Enemies.riderPoint(pos, froot.Position, froot.AssemblyLinearVelocity, rec.side, gap)
	st.drive.speed = if d > gap + 20 then R.speed else math.clamp(flat(froot.AssemblyLinearVelocity).Magnitude + 6, 12, R.speed)
	EnemyService.gunStep(rec, foe, d)
end

-- a raider on a camel, a gun in hand (near the end of the road, at night, now and then by day)
function EnemyService.spawnRider(around: Vector3, day: boolean?, spot: Vector3?, lane: number?)
	local at = spot or spawnSpot(around)
	if not at or not CamelService then
		return nil
	end
	local model, rec = EnemyService.spawnRaider(at, { gun = true, thief = false, target = around, health = Enemies.RIDER.health, flat = true })
	if not model or not rec then
		return nil
	end
	local look = flat(around - at)
	look = if look.Magnitude > 0.1 then look.Unit else Vector3.new(0, 0, -1)
	local st = CamelService.spawn("Ride", CFrame.lookAt(at + Vector3.new(0, 3, 0), at + Vector3.new(0, 3, 0) + look), nil, { ambient = {}, name = "Raider's camel" })
	st.drive = { point = around, speed = Enemies.RIDER.speed, gap = 3 }
	st.model:SetAttribute("Raider", true)
	local seat = st.model:FindFirstChild("Saddle") :: BasePart?
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Massless = true
			p.CanCollide = false
		end
	end
	st.hp = Enemies.RIDER.camelHealth
	rec.mount = st
	rec.lane = lane or 0
	rec.side = if (lane or 0) % 2 == 1 then -rec.side else rec.side
	rec.day = day == true
	rec.born = os.clock()
	model:SetAttribute("Mounted", true)
	-- welded to the saddle (not seated: a seat would hand the camel to whoever sits in it)
	if seat then
		rec.hum.PlatformStand = true
		local w = Instance.new("Weld")
		w.Name = "RiderWeld"
		w.Part0 = seat
		w.Part1 = rec.root
		w.C0 = CFrame.new(0, seat.Size.Y / 2, 0)
		w.C1 = CFrame.new(0, -1.5, 0)
		w.Parent = rec.root
	end
	if rec.tracks.sit then
		rec.tracks.sit:Play(0.1)
	end
	setMove(rec, "sit")
	return model, rec
end

-- a band of riders (2 or 3, never one) coming over the same dune
function EnemyService.spawnRiders(around: Vector3, day: boolean?, count: number?)
	local n = count or Enemies.riderGroup(#standing(), rng:NextNumber())
	local at = spawnSpot(around)
	if not at then
		return 0
	end
	local side = flat(at - around)
	side = if side.Magnitude > 0.1 then Vector3.new(-side.Unit.Z, 0, side.Unit.X) else Vector3.new(1, 0, 0)
	for i = 1, n do
		local off = side * ((i - (n + 1) / 2) * 9)
		local spot = ground(at + off) or at
		task.spawn(EnemyService.spawnRider, around, day, spot, i - 1)
	end
	return n
end

-- v36 the siege at the city gate (v49: counted waves). Raiders on foot and jackals come at the gate and fight by day;
-- the last wave brings riders too. Returns the list the wave's raiders and jackals are added to as they spawn
-- (GateService counts the living); every siege raider drops a weapon or shot and a pouch of shot besides.
function EnemyService.siegeWave(around: Vector3, raiderCount: number, jackalCount: number, riderCount: number?)
	local wave = {}
	for _ = 1, raiderCount do
		local at = spawnSpot(around)
		if at then
			task.spawn(function()
				local _, rec = EnemyService.spawnRaider(at, { target = around, thief = false })
				if rec then
					rec.forced = true
					rec.siege = true
					rec.mode = "fight"
					table.insert(wave, rec)
				end
			end)
		end
	end
	local left = jackalCount
	while left > 0 do
		local n = math.min(left, 2)
		local pack = EnemyService.spawnPack(around, n)
		if pack then
			pack.forced = true
			for _, rec in pack.members do
				table.insert(wave, rec)
			end
		end
		left -= n
	end
	if riderCount and riderCount > 0 then
		EnemyService.spawnRiders(around, true, riderCount)
	end
	if remotes then
		remotes.Fight:FireAllClients("cue", nil, "raider")
	end
	return wave
end

-- the gate is open: every raider gives up and rides or runs off, the beasts slink away
function EnemyService.retreat()
	for _, rec in raiders do
		rec.forced = false
		rec.mode = "leave"
	end
	for _, rec in jackals do
		EnemyService.remove(rec)
	end
end

-- jackals -------------------------------------------------------------------------------------------------------

function EnemyService.spawnPack(around: Vector3, count: number, target, spot: Vector3?)
	local at = spot or spawnSpot(around)
	if not at then
		return nil
	end
	local pack = { members = {}, target = target, lungeT = os.clock() + rng:NextNumber(3, 5), angle = rng:NextNumber() * math.pi * 2, howled = false }
	for i = 1, count do
		local off = Vector3.new(rng:NextNumber(-4, 4), 0, rng:NextNumber(-4, 4))
		local g = (if spot then floorAt(at + off) else ground(at + off)) or at
		local look = flat(around - g)
		local cf = CFrame.lookAt(g + Vector3.new(0, Enemies.JACKAL_FEET + 0.2, 0), g + Vector3.new(0, Enemies.JACKAL_FEET + 0.2, 0) + (if look.Magnitude > 0.1 then look.Unit else Vector3.new(0, 0, -1)))
		local model = JackalRig.build(cf, rng)
		model:SetAttribute("Enemy", "Jackal")
		model:SetAttribute("State", "Prowl")
		model:SetAttribute("Bite", 0)
		asPlayers(model)
		model.Parent = folder
		local root = model.PrimaryPart :: BasePart
		pcall(root.SetNetworkOwner, root, nil)
		local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
		NpcTune.lean(hum)
		local rec = { kind = "Jackal", model = model, hum = hum, root = root, pack = pack, slot = i, mode = "circle", modeT = 0, nextHit = 0, lastPos = root.Position, stuckT = 0 }
		jackals[model] = rec
		table.insert(pack.members, rec)
		hum.Died:Connect(function()
			EnemyService.died(rec)
		end)
	end
	table.insert(packs, pack)
	return pack
end

-- a den's keepers, standing at given spots: they fight by day and wait for whoever walks in
function EnemyService.guard(jackalSpots: { Vector3 }, raiderSpots: { Vector3 })
	local made = { jackals = 0, raiders = 0, at = {} :: { Vector3 } }
	for _, at in jackalSpots do
		local pack = EnemyService.spawnPack(at, 1, nil, at)
		if pack then
			pack.forced = true
			pack.guard = true
			made.jackals += 1
			table.insert(made.at, pack.members[1].root.Position)
		end
	end
	for _, at in raiderSpots do
		local _, rec = EnemyService.spawnRaider(at, { thief = false })
		if rec then
			rec.forced = true
			rec.mode = "fight"
			made.raiders += 1
			table.insert(made.at, rec.root.Position)
		end
	end
	return made
end

local function torches()
	local out = {}
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local root = rootOf(p)
		if root and ch then
			for id in Cargo.LIGHTS do
				if ch:FindFirstChild("Held_" .. id) then
					table.insert(out, root.Position)
					break
				end
			end
		end
	end
	return out
end

local function setState(rec, st: string)
	if rec.model:GetAttribute("State") ~= st then
		rec.model:SetAttribute("State", st)
	end
end

local function bite(r, pack, troot: BasePart, tpos: Vector3, now: number)
	r.nextHit = now + Enemies.JACKAL.cooldown
	local gap = flat(tpos - r.root.Position)
	if gap.Magnitude > Enemies.JACKAL.contact then
		local at = tpos - gap.Unit * Enemies.JACKAL.contact
		r.model:PivotTo(CFrame.lookAt(Vector3.new(at.X, r.root.Position.Y, at.Z), Vector3.new(tpos.X, r.root.Position.Y, tpos.Z)))
	end
	face(r, tpos)
	r.model:SetAttribute("Bite", (r.model:GetAttribute("Bite") or 0) + 1)
	sound(r.root, "snarl", 0.8, 1.1)
	if hurtPlayer(pack.target, Enemies.JACKAL.damage, "Jackal") then
		sound(troot, "hit", 0.5, 1.2)
	end
end

function EnemyService.stepPack(pack, dt: number, dawn: boolean, fires, lit)
	if pack.forced then
		dawn = false
	end
	local alive = {}
	for _, r in pack.members do
		if r.hum.Health > 0 and r.root.Parent then
			table.insert(alive, r)
		end
	end
	if #alive == 0 then
		return false
	end
	local troot = pack.target and rootOf(pack.target)
	if not troot then
		local any = nil
		if #alive > 0 then
			any = nearestPlayer(alive[1].root.Position, 260)
		end
		pack.target = any
		troot = any and rootOf(any)
	end
	pack.angle += dt * 0.35
	local now = os.clock()
	local centre = if troot then troot.Position else alive[1].root.Position
	local safe = Enemies.afraid(centre, fires, lit) ~= nil
	if not pack.howled and troot and flat(alive[1].root.Position - centre).Magnitude < 45 then
		pack.howled = true
		local r = alive[1]
		setState(r, "Howl")
		r.mode, r.modeT = "howl", 1.6
		r.hum:MoveTo(r.root.Position)
		sound(r.root, "jackal", 0.9)
	end
	-- v28: a target riding away fast sets the whole pack running after it
	local J = Enemies.JACKAL
	local tvel = if troot then flat(troot.AssemblyLinearVelocity) else Vector3.zero
	local spd = tvel.Magnitude
	if not troot or dawn or safe then
		pack.chasing = false
	elseif spd >= J.chaseFrom then
		pack.chasing = true
	elseif spd < J.chaseUntil then
		pack.chasing = false
	end
	-- v22: out of the light they come in fast and keep at it; the pack sends another before the last is done
	if troot and not safe and now >= pack.lungeT and not dawn then
		pack.lungeT = now + rng:NextNumber(1.1, 2) / math.max(1, #alive * 0.5)
		local pick = alive[rng:NextInteger(1, #alive)]
		if pick.mode == "circle" then
			pick.mode = "lunge"
			pick.modeT = Enemies.JACKAL.chase
		end
	end
	for _, r in alive do
		local pos = r.root.Position
		r.modeT -= dt
		local scare = Enemies.afraid(pos, fires, lit)
		if dawn or not troot then
			r.mode = "leave"
		elseif scare and r.mode ~= "flee" then
			r.mode, r.modeT = "flee", 1.8
			sound(r.root, "jackal", 0.5, 1.4)
		end
		if pack.chasing and (r.mode == "circle" or r.mode == "lunge" or r.mode == "back") then
			r.mode, r.sprintT = "chase", 0
		elseif not pack.chasing and r.mode == "chase" then
			r.mode = "circle"
		end
		if r.mode == "chase" then
			setState(r, "Run")
			local tpos = (troot :: BasePart).Position
			r.sprintT = (r.sprintT or 0) + dt
			if r.sprintT > J.sprintFor + J.tired then
				r.sprintT = 0
			end
			local pace = if r.sprintT > J.sprintFor then J.speed else J.sprint
			r.hum.WalkSpeed = pace * S.scale.speed
			r.hum:MoveTo(Enemies.chasePoint(tpos, tvel, r.slot))
			local d = flat(tpos - pos).Magnitude
			if Enemies.canBite(pos, tpos, tvel) and now >= r.nextHit then
				bite(r, pack, troot :: BasePart, tpos, now)
			elseif d > J.giveUp then
				r.mode = "leave"
			end
		elseif r.mode == "howl" then
			if r.modeT <= 0 then
				r.mode = "circle"
			end
		elseif r.mode == "flee" then
			setState(r, "Fear")
			local from = scare or centre
			local away = flat(pos - from)
			away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)
			r.hum.WalkSpeed = Enemies.JACKAL.speed * S.scale.speed
			r.hum:MoveTo(pos + away * 14)
			if r.modeT <= 0 and not scare then
				r.mode = "circle"
			end
		elseif r.mode == "lunge" then
			setState(r, "Run")
			local tpos = (troot :: BasePart).Position
			r.hum.WalkSpeed = Enemies.JACKAL.speed * S.scale.speed
			r.hum:MoveTo(tpos)
			if Enemies.canBite(pos, tpos, tvel) and now >= r.nextHit then
				bite(r, pack, troot :: BasePart, tpos, now)
				if rng:NextNumber() < Enemies.JACKAL.stay then
					r.modeT = math.max(r.modeT, Enemies.JACKAL.chase * 0.6)
				else
					r.mode, r.modeT = "back", 0.7
				end
			elseif r.modeT <= 0 or safe then
				r.mode = "circle"
			end
		elseif r.mode == "back" then
			setState(r, "Run")
			local away = flat(pos - centre)
			away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)
			r.hum:MoveTo(centre + away * Enemies.JACKAL.ring)
			if r.modeT <= 0 then
				r.mode = "circle"
			end
		elseif r.mode == "leave" then
			setState(r, "Run")
			local away = flat(pos - centre)
			away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)
			r.hum.WalkSpeed = Enemies.JACKAL.speed * S.scale.speed
			r.hum:MoveTo(pos + away * 30)
			if farFromAll(pos, Enemies.SPAWN.gone) then
				EnemyService.remove(r)
				continue
			end
		else
			-- circle: each on its own spot of a slowly turning ring, pushed out of any firelight
			local a = pack.angle + (r.slot / #pack.members) * math.pi * 2
			local want = centre + Vector3.new(math.cos(a), 0, math.sin(a)) * Enemies.JACKAL.ring
			for _, f in fires do
				local v = flat(want - f)
				if v.Magnitude < Enemies.JACKAL.fire + 2 then
					want = f + (if v.Magnitude > 0.1 then v.Unit else Vector3.new(1, 0, 0)) * (Enemies.JACKAL.fire + 3)
				end
			end
			local d = flat(want - pos).Magnitude
			r.hum.WalkSpeed = if d > 10 then Enemies.JACKAL.speed * S.scale.speed * 0.8 else 9
			r.hum:MoveTo(want)
			setState(r, if d > 10 then "Run" elseif d > 1.5 then "Prowl" else "Watch")
		end
		local moved = flat(r.root.Position - r.lastPos).Magnitude
		r.lastPos = r.root.Position
		if r.hum.MoveDirection.Magnitude > 0.1 and moved < dt * 2 then
			r.stuckT += dt
			if r.stuckT > 0.8 then
				r.hum.Jump = true
				r.stuckT = 0
			end
		else
			r.stuckT = 0
		end
	end
	return true
end

-- scorpions (8d2) ------------------------------------------------------------------------------------------------
-- By day a scorpion waits in the sand; a camel passing close makes it scuttle in and sting (a wound, Camel Medicine
-- heals it). After two stings, a long chase or a lost target it goes off and is gone.

local function allCamels()
	local out = {}
	for model in (if CamelService then CamelService.camels else {}) :: any do
		if model.Parent and model:FindFirstChild("Root") and model:GetAttribute("Ambient") ~= true then
			table.insert(out, model)
		end
	end
	return out
end

local function nearestAnyCamel(pos: Vector3)
	local best, bestD = nil, math.huge
	for _, model in allCamels() do
		local d = flat(model.Root.Position - pos).Magnitude
		if d < bestD then
			best, bestD = model, d
		end
	end
	return best, bestD
end

function EnemyService.spawnScorpion(at: Vector3, face: Vector3?)
	local look = if face then flat(face - at) else Vector3.new(0, 0, -1)
	if look.Magnitude < 0.1 then
		look = Vector3.new(0, 0, -1)
	end
	local p = at + Vector3.new(0, ScorpionRig.FEET + 0.05, 0)
	local model = ScorpionRig.build(CFrame.lookAt(p, p + look.Unit), rng)
	model:SetAttribute("Enemy", "Scorpion")
	model:SetAttribute("State", "Come")
	model:SetAttribute("Sting", 0)
	asPlayers(model)
	model.Parent = folder
	local root = model.PrimaryPart :: BasePart
	pcall(root.SetNetworkOwner, root, nil)
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	NpcTune.lean(hum)
	local rec = { kind = "Scorpion", model = model, hum = hum, root = root, mode = "come", modeT = Enemies.SCORPION.come, stings = 0, nextHit = 0, born = os.clock(), dashT = 0, dashing = false }
	critters[model] = rec
	hum.Died:Connect(function()
		EnemyService.died(rec)
	end)
	return rec
end

function EnemyService.stepScorpion(rec, dt: number)
	local pos = rec.root.Position
	local camel, cd = nearestAnyCamel(pos)
	rec.modeT -= dt
	if rec.mode == "come" then
		-- scuttle in from cover in short dashes with pauses, never standing still for long
		if camel and cd < Enemies.SCORPION.notice + 3 then
			rec.mode, rec.modeT, rec.target = "chase", Enemies.SCORPION.chase, camel
			setState(rec, "Chase")
			rec.hum.WalkSpeed = ScorpionRig.SPEED * 1.25
			rec.hum:MoveTo(camel.Root.Position)
			return true
		end
		if not camel or cd > Enemies.SCORPION.lose * 4 or rec.modeT <= 0 then
			rec.mode, rec.modeT = "leave", 6
			setState(rec, "Leave")
			return true
		end
		rec.dashT -= dt
		if rec.dashT <= 0 then
			rec.dashing = not rec.dashing
			if rec.dashing then
				rec.dashT = rng:NextNumber(1.1, 2.2)
				rec.hum.WalkSpeed = ScorpionRig.SPEED * rng:NextNumber(1.1, 1.4)
				local to = camel.Root.Position
				local v = flat(to - pos)
				local side = if v.Magnitude > 0.1 then Vector3.new(-v.Z, 0, v.X).Unit else Vector3.zero
				rec.hum:MoveTo(to + side * rng:NextNumber(-4, 4))
			else
				rec.dashT = rng:NextNumber(0.25, 0.6)
				rec.hum:MoveTo(pos)
			end
		elseif rec.dashing then
			rec.hum:MoveTo(camel.Root.Position)
		end
		return true
	elseif rec.mode == "wait" then
		if camel and cd < Enemies.SCORPION.notice then
			rec.mode, rec.modeT, rec.target = "chase", Enemies.SCORPION.chase, camel
			setState(rec, "Chase")
			rec.hum:MoveTo(camel.Root.Position)
		elseif os.clock() - rec.born > Enemies.SCORPION.life and farFromAll(pos, 120) then
			EnemyService.remove(rec)
		end
		return true
	elseif rec.mode == "chase" then
		local t = rec.target
		local troot = t and t.Parent and t:FindFirstChild("Root") :: BasePart?
		if not troot or rec.modeT <= 0 or flat(troot.Position - pos).Magnitude > Enemies.SCORPION.lose then
			rec.mode, rec.modeT = "leave", 6
			setState(rec, "Leave")
			return true
		end
		local d = flat(troot.Position - pos).Magnitude
		rec.hum:MoveTo(troot.Position)
		if d < Enemies.SCORPION.reach and os.clock() >= rec.nextHit then
			rec.nextHit = os.clock() + Enemies.SCORPION.cooldown
			rec.stings += 1
			rec.model:SetAttribute("Sting", rec.stings)
			sound(rec.root, "hit", 0.6, 1.4)
			if CamelService then
				CamelService.hurt(t, Enemies.SCORPION.wound, "Scorpion")
			end
			if rec.stings >= Enemies.SCORPION.stings then
				rec.mode, rec.modeT = "leave", 6
				setState(rec, "Leave")
			end
		end
		return true
	end
	-- leave: run off away from the camels, then go
	local away = if camel then flat(pos - camel.Root.Position) else Vector3.new(1, 0, 0)
	rec.hum:MoveTo(pos + (if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)) * 20)
	if rec.modeT <= 0 then
		EnemyService.remove(rec)
	end
	return true
end

local sightParams = RaycastParams.new()
sightParams.FilterType = Enum.RaycastFilterType.Exclude

-- can nobody see this spot? Behind a wall or house from every player's eyes counts; so does far off and outside the
-- way they are facing. Returns "cover", "far" or nil (in plain sight)
function EnemyService.hidden(at: Vector3, eyes: { { pos: Vector3, look: Vector3 } }): string?
	local ignore: { Instance } = { folder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	local camels = Workspace:FindFirstChild("Camels")
	if camels then
		table.insert(ignore, camels)
	end
	sightParams.FilterDescendantsInstances = ignore
	local target = at + Vector3.new(0, 1.2, 0)
	local covered, out = true, true
	for _, e in eyes do
		local v = target - e.pos
		local hit = Workspace:Raycast(e.pos, v, sightParams)
		if not (hit and (hit.Position - e.pos).Magnitude < v.Magnitude - 1.5) then
			covered = false
		end
		local f = Vector3.new(v.X, 0, v.Z)
		local look = Vector3.new(e.look.X, 0, e.look.Z)
		local behind = f.Magnitude > 0.1 and look.Magnitude > 0.1 and f.Unit:Dot(look.Unit) < Enemies.SCORPION.cone
		if not (f.Magnitude > Enemies.SCORPION.farSight and behind) then
			out = false
		end
	end
	return if covered then "cover" elseif out then "far" else nil
end

local function eyesOf(): { { pos: Vector3, look: Vector3 } }
	local eyes = {}
	for _, p in standing() do
		local ch = p.Character
		local head = ch and ch:FindFirstChild("Head") :: BasePart?
		local root = rootOf(p)
		if head and root then
			table.insert(eyes, { pos = head.Position, look = root.CFrame.LookVector })
		end
	end
	return eyes
end

-- a spot near a moving camel's way where no one is looking: tucked behind a house or wall by the road ahead, else
-- out to the side far enough and out of view
function EnemyService.scorpionSpot(r: BasePart, eyes): Vector3?
	local v = flat(r.AssemblyLinearVelocity)
	local fwd = if v.Magnitude > 0.5 then v.Unit else flat(r.CFrame.LookVector).Unit
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local far: Vector3? = nil
	for _ = 1, 24 do
		local side = (if rng:NextNumber() < 0.5 then -1 else 1) * rng:NextNumber(10, 55)
		local at = ground(r.Position + fwd * rng:NextNumber(30, 100) + right * side)
		if at and math.abs(at.Y - r.Position.Y) < 20 then
			local h = EnemyService.hidden(at, eyes)
			if h == "cover" then
				return at
			elseif h == "far" and not far then
				far = at
			end
		end
	end
	return far
end

-- one now and then by day: it comes out from cover near the road ahead of a moving camel, never in plain sight
function EnemyService.scorpionStep(now: number)
	if now < (S.nextScorpion or 0) then
		return nil
	end
	local n = 0
	for _ in critters do
		n += 1
	end
	if n >= Enemies.SCORPION.max then
		S.nextScorpion = now + 10
		return nil
	end
	local list = allCamels()
	local moving = {}
	for _, m in list do
		local r = m:FindFirstChild("Root") :: BasePart?
		if r and flat(r.AssemblyLinearVelocity).Magnitude > 4 then
			table.insert(moving, r)
		end
	end
	if #moving == 0 then
		S.nextScorpion = now + 8
		return nil
	end
	local r = moving[rng:NextInteger(1, #moving)]
	local at = EnemyService.scorpionSpot(r, eyesOf())
	if not at then
		S.nextScorpion = now + 6
		return nil
	end
	S.nextScorpion = now + rng:NextNumber(Enemies.SCORPION.every[1], Enemies.SCORPION.every[2])
	return EnemyService.spawnScorpion(at, r.Position)
end

-- hits and deaths -----------------------------------------------------------------------------------------------

function EnemyService.remove(rec)
	local st = rec.mount
	if st then
		rec.mount = nil
		if st.model.Parent and CamelService then
			CamelService.despawn(st.model)
		end
	end
	raiders[rec.model] = nil
	jackals[rec.model] = nil
	critters[rec.model] = nil
	rec.gone = true
	if rec.model.Parent then
		rec.model:Destroy()
	end
end

-- a whip crack: what is in front and in reach takes a sting, and jackals run off
function EnemyService.lash(player, root: BasePart): number
	local look = flat(root.CFrame.LookVector)
	if look.Magnitude < 1e-3 then
		return 0
	end
	look = look.Unit
	local n = 0
	for _, list in { jackals, critters, raiders } do
		for _, r in list do
			if r.hum.Health > 0 and Enemies.inSwing(root.Position, look, r.root.Position, Cargo.WHIP.reach) then
				EnemyService.hurt(r, Cargo.WHIP.damage, player)
				sound(r.root, "hit", 0.7)
				if r.kind == "Jackal" and r.hum.Health > 0 then
					r.mode, r.modeT = "flee", Cargo.WHIP.scare
				end
				n += 1
			end
		end
	end
	return n
end

function EnemyService.hurt(rec, amount: number, by)
	if rec.hum.Health <= 0 then
		return false
	end
	rec.lastBy = by
	rec.hum:TakeDamage(amount)
	if rec.hum.Health <= 0 then
		EnemyService.died(rec)
	else
		if rec.kind == "Raider" then
			sound(rec.root, "clang", 0.5)
			if rec.tracks and rec.tracks.flinch then
				rec.tracks.flinch:Play(0.05)
			end
			if not rec.loot and rec.mode ~= "leave" then
				rec.mode = "fight"
			end
		elseif rec.kind == "Scorpion" then
			sound(rec.root, "hit", 0.5, 1.8)
		else
			sound(rec.root, "jackal", 0.6, 1.5)
			if rng:NextNumber() < 0.4 then
				rec.mode, rec.modeT = "flee", 0.6
			else
				rec.mode, rec.modeT = "lunge", Enemies.JACKAL.chase
				if typeof(by) == "Instance" and by:IsA("Player") and rec.pack then
					rec.pack.target = by
				end
			end
		end
	end
	return true
end

function EnemyService.died(rec)
	if rec.dead then
		return
	end
	rec.dead = true
	local pos = rec.root.Position
	for _, t in rec.tracks or {} do
		t:Stop(0.1)
	end
	if rec.kind == "Raider" then
		sound(rec.root, "yell", 0.7, 0.9)
	elseif rec.kind == "Scorpion" then
		sound(rec.root, "hit", 0.6, 2)
		rec.model:SetAttribute("State", "Dead")
	else
		sound(rec.root, "jackal", 0.7, 1.6)
		rec.model:SetAttribute("State", "Dead")
	end
	dismount(rec)
	local drop = Enemies.pick(Enemies.DROPS[if rec.siege then "Siege" elseif rec.gun then "Gunman" else rec.kind], rng:NextNumber())
	if CargoService then
		local g = ground(pos) or pos
		if rec.loot then
			CargoService.spawnLoose(rec.loot, g + Vector3.new(1, 0, 0), { glow = true })
			notify(nil, "good", "Got it back", (Items.get(rec.loot) and Items.get(rec.loot).name or rec.loot) .. " dropped", "check")
		end
		if drop then
			CargoService.spawnLoose(drop, g + Vector3.new(-1, 0, 0.5), { glow = true })
		end
		if rec.siege and drop ~= "Ammo" then
			CargoService.spawnLoose("Ammo", g + Vector3.new(0.5, 0, -1.2), { glow = true })
		end
	end
	local by = rec.lastBy
	if by and typeof(by) == "Instance" then
		S.kills[by] = (S.kills[by] or 0) + 1
		by:SetAttribute("Kills", (by:GetAttribute("Kills") or 0) + 1)
		if EnemyService.onKill then
			EnemyService.onKill(by, rec.kind)
		end
	end
	task.delay(5, function()
		if not rec.gone then
			EnemyService.remove(rec)
		end
	end)
end

-- the player's own blows -----------------------------------------------------------------------------------------

local shotParams = RaycastParams.new()
shotParams.FilterType = Enum.RaycastFilterType.Exclude

local function recOf(inst: Instance?)
	while inst and inst ~= folder do
		if raiders[inst] then
			return raiders[inst]
		elseif jackals[inst] then
			return jackals[inst]
		elseif critters[inst] then
			return critters[inst]
		end
		inst = inst.Parent
	end
	return nil
end

-- the nearest living enemy to a spot, and how far
function EnemyService.nearest(pos: Vector3)
	local best, bestD = nil, math.huge
	for _, list in { raiders, jackals, critters } do
		for _, r in list do
			if r.hum.Health > 0 then
				local d = flat(r.root.Position - pos).Magnitude
				if d < bestD then
					best, bestD = r, d
				end
			end
		end
	end
	return best, bestD
end

-- swing or shoot what you hold toward dir; with fist, punch when nothing held is a weapon (costs stamina). aimed is
-- the enemy the player's reticle had locked: it is hit when it is still in reach (a little slack for lag) and, for a
-- shot, in clear sight; otherwise the swing cone or the shot's ray decides. Returns what was hit (a record) or nil
function EnemyService.attack(player, dir: Vector3, fist: boolean?, aimed: Instance?)
	local id = CargoService and CargoService.heldId(player)
	local w = id and Enemies.WEAPONS[id]
	if not w and fist then
		w = Enemies.FIST
	end
	local root = rootOf(player)
	if not w or not root then
		return nil
	end
	local now = os.clock()
	if (S.cool[player] or 0) > now then
		return nil
	end
	if w == Enemies.FIST and not (PlayerService and PlayerService.spendStamina(player, Enemies.FIST_STAMINA)) then
		return nil
	end
	if w.kind == "shot" then
		local rounds = player:GetAttribute("Rounds") or 0
		if rounds <= 0 then
			S.cool[player] = now + 0.6
			sound(root, "click", 0.8)
			notify(player, "warn", "Out of rounds", "Find or buy Powder and Shot", "warn")
			return nil
		end
		player:SetAttribute("Rounds", rounds - 1)
	end
	S.cool[player] = now + Enemies.cooldown(w, player:GetAttribute("ReloadMul")) * 0.9
	local look = flat(dir)
	if look.Magnitude < 1e-3 then
		look = flat(root.CFrame.LookVector)
	end
	look = look.Unit
	local hit = nil
	local want = if aimed and aimed:IsA("Model") and aimed.Parent == folder then recOf(aimed) else nil
	if want and want.hum.Health <= 0 then
		want = nil
	end
	if w.kind == "melee" then
		sound(root, "swing", 0.7)
		if want then
			local v = flat(want.root.Position - root.Position)
			if v.Magnitude <= w.reach + Enemies.LAG_SLACK then
				EnemyService.hurt(want, if want.mount then Enemies.riderDamage(w) else w.damage, player)
				sound(want.root, "hit", 0.9)
				return want
			end
		end
		local best, bestD = nil, math.huge
		for _, list in { raiders, jackals, critters } do
			for _, r in list do
				if r.hum.Health > 0 and Enemies.inSwing(root.Position, look, r.root.Position, w.reach + 1) then
					local d = flat(r.root.Position - root.Position).Magnitude
					if d < bestD then
						best, bestD = r, d
					end
				end
			end
		end
		if best then
			EnemyService.hurt(best, if best.mount then Enemies.riderDamage(w) else w.damage, player)
			sound(best.root, "hit", 0.9)
			hit = best
		end
	else
		local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
		local from = if head then head.Position else root.Position + Vector3.new(0, 1.5, 0)
		local d = if dir.Magnitude > 1e-3 then dir.Unit else look
		local skip: { Instance } = { player.Character :: Instance }
		local camels = Workspace:FindFirstChild("Camels")
		if camels then
			for _, c in camels:GetChildren() do
				if not c:GetAttribute("Raider") then
					table.insert(skip, c)
				end
			end
		end
		shotParams.FilterDescendantsInstances = skip
		local rec = nil
		local to
		if want and (want.root.Position - from).Magnitude <= w.reach then
			local aimAt = want.root.Position
			local clear = table.clone(skip)
			table.insert(clear, folder)
			if want.mount then
				table.insert(clear, want.mount.model)
			end
			shotParams.FilterDescendantsInstances = clear
			local block = Workspace:Raycast(from, aimAt - from, shotParams)
			if not block then
				rec, to = want, aimAt
			end
			shotParams.FilterDescendantsInstances = skip
		end
		local r = nil
		local mountOf = nil
		if not rec then
			r = Workspace:Raycast(from, d * w.reach, shotParams)
			to = if r then r.Position else from + d * w.reach
			rec = r and recOf(r.Instance)
			if r and not rec then
				mountOf = riderOfCamel(r.Instance)
			end
		end
		sound(root, "shot", 1)
		if rec then
			EnemyService.hurt(rec, w.damage, player)
			hit = rec
		elseif mountOf then
			EnemyService.hurtCamel(mountOf, w.damage)
			hit = mountOf
		end
		if remotes then
			remotes.Fight:FireAllClients("shot", player, from, to)
		end
	end
	return hit
end

-- spawning -------------------------------------------------------------------------------------------------------

local function share(): number
	local js = JourneyService and JourneyService.state
	if js and js.length and js.length > 0 then
		return math.clamp(js.progress / js.length, 0, 1)
	end
	return 0
end

function EnemyService.tonight()
	local ppl = #standing()
	return Enemies.budget(share(), Workspace:GetAttribute("Chill") or 0, ppl, if CargoService then CargoService.camelValue() else 0, S.count)
end

-- a new night begins: count it, and everything out there tonight is that much harder
function EnemyService.nightfall()
	S.count = math.max(S.count + 1, Workspace:GetAttribute("Night") or 0)
	S.scale = Enemies.nightScale(S.count)
	Workspace:SetAttribute("Threat", S.count)
end

local function riders(): number
	local n = 0
	for _, rec in raiders do
		if rec.mount then
			n += 1
		end
	end
	return n
end

-- late on the road, now and then by day: riders come over the dunes
local function dayStep(now: number)
	local R = Enemies.RIDER
	if now < S.nextDay then
		return
	end
	S.nextDay = now + rng:NextNumber(R.dayEvery[1], R.dayEvery[2])
	if share() < R.dayFrom or riders() > 0 or rng:NextNumber() >= R.dayChance then
		return
	end
	local ppl = standing()
	if #ppl == 0 then
		return
	end
	local root = rootOf(ppl[rng:NextInteger(1, #ppl)])
	if not root then
		return
	end
	if EnemyService.spawnRiders(root.Position, true) == 0 then
		return
	end
	if remotes then
		remotes.Fight:FireAllClients("cue", nil, "raider")
	end
	notify(nil, "bad", "Riders on the dunes!", "raiders with guns - keep moving or fight", "warn")
end

-- v28: the night's jackals are all dead and it is still dark: after a short wait a fresh pair comes
function EnemyService.refillStep(ppl, h: number, now: number)
	if not S.sentJackals then
		return false
	end
	local alive = 0
	for _, pk in packs do
		for _, r in pk.members do
			if r.hum.Health > 0 and r.root.Parent then
				alive += 1
			end
		end
	end
	local low = 1
	for _, p in ppl do
		local _, hum = rootOf(p)
		if hum and hum.MaxHealth > 0 then
			low = math.min(low, hum.Health / hum.MaxHealth)
		end
	end
	if not Enemies.refill(S.leftJackals, alive, low, h) then
		S.refillAt = nil
		return false
	end
	local R = Enemies.REFILL
	if not S.refillAt then
		S.refillAt = now + rng:NextNumber(R.wait[1], R.wait[2])
		return false
	end
	if now < S.refillAt then
		return false
	end
	S.refillAt = nil
	S.leftJackals += R.count
	S.nextJackals = now + 7
	S.cuedJ = false
	return true
end

local function spawnStep()
	local h = Workspace:GetAttribute("Hour") or 12
	local night = RoadService.isNight(h)
	local now = os.clock()
	if night and not S.night then
		EnemyService.nightfall()
		S.leftJackals, S.leftRaiders = EnemyService.tonight()
		S.sentJackals, S.refillAt = false, nil
		S.nextJackals = now + rng:NextNumber(20, 40)
		S.nextRaiders = now + rng:NextNumber(45, 80)
		if S.leftJackals + S.leftRaiders > 0 then
			notify(nil, "warn", "Eyes in the dark", if S.leftRaiders > 0 then "raiders and jackals tonight" else "jackals tonight - keep a fire", "eye")
		end
	end
	S.night = night
	if not night then
		dayStep(now)
		return
	end
	local ppl = standing()
	if #ppl == 0 then
		return
	end
	-- v22: they are heard before they are seen
	if remotes and S.leftJackals > 0 and not S.cuedJ and now >= S.nextJackals - 7 then
		S.cuedJ = true
		remotes.Fight:FireAllClients("cue", nil, "jackal")
	end
	if remotes and S.leftRaiders > 0 and not S.cuedR and now >= S.nextRaiders - 7 then
		S.cuedR = true
		remotes.Fight:FireAllClients("cue", nil, "raider")
	end
	EnemyService.refillStep(ppl, h, now)
	if S.leftJackals > 0 and now >= S.nextJackals then
		S.cuedJ = false
		local target = ppl[rng:NextInteger(1, #ppl)]
		local root = rootOf(target)
		local n = math.min(S.leftJackals, Enemies.packSize(#ppl, rng:NextNumber()))
		if root and EnemyService.spawnPack(root.Position, n, target) then
			S.leftJackals -= n
			S.sentJackals = true
		end
		S.nextJackals = now + rng:NextNumber(25, 45)
	end
	if S.leftRaiders > 0 and now >= S.nextRaiders then
		S.cuedR = false
		local target = ppl[rng:NextInteger(1, #ppl)]
		local root = rootOf(target)
		local n = math.min(S.leftRaiders, rng:NextInteger(1, 3))
		local at = root and spawnSpot(root.Position)
		if root and at then
			S.leftRaiders -= n
			if share() >= Enemies.RIDER.from and rng:NextNumber() < Enemies.RIDER.chance then
				local g = Enemies.riderGroup(#ppl, rng:NextNumber())
				S.leftRaiders = math.max(0, S.leftRaiders + n - g)
				EnemyService.spawnRiders(root.Position, false, g)
				notify(nil, "bad", "Riders!", "raiders on camels, with guns", "warn")
			else
				for i = 1, n do
					local p = (ground(at + Vector3.new(i * 3, 0, rng:NextNumber(-3, 3))) or at)
					task.spawn(EnemyService.spawnRaider, p, { target = root.Position })
				end
				notify(nil, "bad", "Raiders!", "guard the camels", "warn")
			end
		end
		S.nextRaiders = now + rng:NextNumber(50, 90)
	end
end

function EnemyService.step(dt: number)
	if EnemyService.paused then
		return
	end
	local h = Workspace:GetAttribute("Hour") or 12
	local dawn = RoadService ~= nil and not RoadService.isNight(h)
	for _, rec in raiders do
		if not rec.dead then
			local ok, err = pcall(EnemyService.stepRaider, rec, dt, dawn)
			if not ok then
				warn("[Kervan] raider: " .. tostring(err))
			end
		end
	end
	local fires = if CampService then CampService.burning() else {}
	local lit = torches()
	for i = #packs, 1, -1 do
		local ok, more = pcall(EnemyService.stepPack, packs[i], dt, dawn, fires, lit)
		if not ok then
			warn("[Kervan] jackals: " .. tostring(more))
		end
		if not ok or not more then
			table.remove(packs, i)
		end
	end
	for _, rec in critters do
		if not rec.dead then
			local ok, err = pcall(EnemyService.stepScorpion, rec, dt)
			if not ok then
				warn("[Kervan] scorpion: " .. tostring(err))
			end
		end
	end
	if not EnemyService.manual then
		spawnStep()
		if dawn then
			EnemyService.scorpionStep(os.clock())
		end
	end
end

function EnemyService.clear()
	for _, list in { raiders, jackals, critters } do
		for _, rec in list do
			EnemyService.remove(rec)
		end
	end
	table.clear(packs)
end

function EnemyService.start()
	if not Config.isJourney() then
		return
	end
	remotes = Net.server()
	CargoService = require(script.Parent.CargoService)
	CargoService.enemies = EnemyService
	CampService = require(script.Parent.CampService)
	PlayerService = require(script.Parent.PlayerService)
	JourneyService = require(script.Parent.JourneyService)
	LifeService = require(script.Parent.LifeService)
	RoadService = require(script.Parent.RoadService)
	ClassLookService = require(script.Parent.ClassLookService)
	CamelService = require(script.Parent.CamelService)
	folder = Workspace:FindFirstChild("Enemies") :: Folder or Instance.new("Folder")
	folder.Name = "Enemies"
	folder.Parent = Workspace
	task.spawn(EnemyService.loadGear)
	remotes.Fight.OnServerEvent:Connect(function(player, action, dir, aimed)
		if (action == "attack" or action == "punch") and typeof(dir) == "Vector3" and dir.Magnitude < 1e4 and dir.Magnitude == dir.Magnitude then
			EnemyService.attack(player, dir, action == "punch", if typeof(aimed) == "Instance" then aimed else nil)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		S.cool[p] = nil
		S.kills[p] = nil
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then
			return
		end
		EnemyService.step(acc)
		acc = 0
	end)
end

return EnemyService
