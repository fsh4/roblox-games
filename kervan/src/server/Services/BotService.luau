-- v30/v31: admin test bots. Each is an R15 traveller with its own riding camel and a weapon (a scimitar or a
-- flintlock, taking turns). They play like a party member: keep near the admin who made them (each its own loose
-- spot, picked again now and then), mount when the admin rides and get off when the admin does, turn and fight what
-- comes close (blade: close in and swing; gun: hold off, aim, shoot), fall back to the admin when badly hurt and
-- mend out of the fight. EnemyService hunts them like players (EnemyService.extra).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Enemies = require(Shared.Enemies)
local Admin = require(Shared.Admin)
local Outfit = require(Shared.Outfit)
local Net = require(Shared.Net)
local NpcTune = require(Shared.NpcTune)

local BotService = {}

local CamelService
local EnemyService
local remotes

local rng = Random.new()
local folder: Folder
local bots = {} :: { any }
local count = 0
BotService.bots = bots
BotService.mode = "Auto"

BotService.AI = {
	engage = 45, -- an enemy this close to the bot is fought
	leash = 75, -- but not when the bot would end up this far from the admin
	think = { 0.35, 0.7 }, -- seconds between decisions (a person does not react every frame)
	respot = { 3, 6 }, -- seconds before a bot picks a new spot near the admin
	retreat = 0.35, -- health share at which it falls back to the admin
	mend = 2, -- health a second out of the fight
	calm = 5, -- seconds without fighting before it mends
	blade = { reach = 6.5, damage = 16, cooldown = { 0.6, 0.95 } },
	gun = { near = 12, far = 30, aim = 0.6, damage = 40, cooldown = { 2.6, 3.4 }, reach = 70 },
	teleport = 140, -- left this far behind: it catches up at once
}
local AI = BotService.AI
local WEAPON = { "Scimitar", "Flintlock" }

-- a bot answers what EnemyService asks of a player
local Bot = {}
Bot.__index = Bot

function Bot:GetAttribute(key: string)
	return if self.Character then self.Character:GetAttribute(key) else nil
end

function Bot:SetAttribute(key: string, value: any)
	if self.Character then
		self.Character:SetAttribute(key, value)
	end
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function rootOf(player: any): (BasePart?, Humanoid?)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		return ch:FindFirstChild("HumanoidRootPart") :: BasePart?, hum
	end
	return nil, nil
end

local function description(): HumanoidDescription
	local d = Instance.new("HumanoidDescription")
	local c = Enemies.CLOTHES[rng:NextInteger(1, #Enemies.CLOTHES)]
	d.Shirt = c.shirt
	d.Pants = c.pants
	local t = Enemies.SKIN[rng:NextInteger(1, #Enemies.SKIN)]
	local skin = Color3.fromRGB(t[1], t[2], t[3])
	d.HeadColor, d.TorsoColor, d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = skin, skin, skin, skin, skin, skin
	return d
end

local function loadTracks(hum: Humanoid)
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local tracks = {}
	for _, name in { "idle", "walk", "run", "slash", "gunFire", "flinch", "sit" } do
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. Enemies.ANIMS[name]
		local ok, track = pcall(animator.LoadAnimation, animator, a)
		if ok then
			track.Priority = if name == "slash" or name == "gunFire" then Enum.AnimationPriority.Action
				elseif name == "flinch" then Enum.AnimationPriority.Action2
				elseif name == "idle" then Enum.AnimationPriority.Idle
				else Enum.AnimationPriority.Movement
			track.Looped = name == "idle" or name == "walk" or name == "run" or name == "sit"
			tracks[name] = track
		end
	end
	return tracks
end

local function setMove(b, name: string)
	if b.moving == name then
		return
	end
	b.moving = name
	for _, k in { "idle", "walk", "run", "sit" } do
		local t = b.tracks[k]
		if t then
			if k == name then
				t:Play(0.25)
			elseif t.IsPlaying then
				t:Stop(0.25)
			end
		end
	end
end

local function face(b, at: Vector3)
	local to = flat(at - b.root.Position)
	if to.Magnitude > 0.1 then
		b.root.CFrame = CFrame.lookAt(b.root.Position, b.root.Position + to.Unit)
	end
end

-- where bot i keeps to around its admin: a loose fan behind and to the sides, with a little wander of its own
function BotService.slot(i: number): Vector3
	local side = if i % 2 == 1 then 1 else -1
	local row = math.ceil(i / 2)
	return Vector3.new(side * (5 + row * 2), 0, 6 + row * 7)
end

local function riding(b): boolean
	return b.root:FindFirstChild("RiderWeld") ~= nil
end

local function mount(b)
	local seat = b.camel.model:FindFirstChild("Saddle") :: BasePart?
	if not seat or riding(b) then
		return
	end
	for _, p in b.model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Massless = true
			p.CanCollide = false
		end
	end
	b.hum.PlatformStand = true
	b.model:PivotTo(seat.CFrame * CFrame.new(0, seat.Size.Y / 2 + 1.5, 0))
	local w = Instance.new("Weld")
	w.Name = "RiderWeld"
	w.Part0 = seat
	w.Part1 = b.root
	w.C0 = CFrame.new(0, seat.Size.Y / 2, 0)
	w.C1 = CFrame.new(0, -1.5, 0)
	w.Parent = b.root
	b.camel.model:SetAttribute("RiderBot", b.Name)
	setMove(b, "sit")
end

local function dismount(b)
	local w = b.root:FindFirstChild("RiderWeld")
	if not w then
		return
	end
	w:Destroy()
	for _, p in b.model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Massless = false
			p.CanCollide = p.Name == "HumanoidRootPart" or p.Name:find("Torso") ~= nil
		end
	end
	b.hum.PlatformStand = false
	local seat = b.camel.model:FindFirstChild("Saddle") :: BasePart?
	if seat then
		b.model:PivotTo(seat.CFrame * CFrame.new(4, 1, 0))
	end
	b.camel.model:SetAttribute("RiderBot", nil)
	setMove(b, "idle")
end
BotService.dismount = dismount

-- is the admin sitting on a camel?
function BotService.ownerRides(owner: any): boolean
	local _, hum = rootOf(owner)
	local seat = hum and hum.SeatPart
	return seat ~= nil and seat.Parent ~= nil and seat.Parent:GetAttribute("OwnerId") ~= nil and seat.Parent:FindFirstChild("Root") ~= nil
end

function BotService.remove(b)
	local i = table.find(bots, b)
	if i then
		table.remove(bots, i)
	end
	if b.camel and b.camel.model.Parent and CamelService then
		CamelService.despawn(b.camel.model)
	end
	if b.model.Parent then
		b.model:Destroy()
	end
	b.Character = nil
end

function BotService.spawn(owner: any)
	if #bots >= Admin.BOTS.max then
		return nil, "the most bots are out"
	end
	local oroot = rootOf(owner)
	if not oroot or not CamelService then
		return nil, "no character"
	end
	local ok, model = pcall(Players.CreateHumanoidModelFromDescriptionAsync, Players, description(), Enum.HumanoidRigType.R15)
	if not ok or not model then
		return nil, "avatar failed"
	end
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	if not hum or not root then
		model:Destroy()
		return nil, "avatar failed"
	end
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	count += 1
	local name = "Bot" .. count
	model.Name = name
	hum.DisplayName = "Bot " .. count
	hum.NameDisplayDistance = 80
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	hum.BreakJointsOnDeath = false
	hum.WalkSpeed = Config.WALK_SPEED
	model:SetAttribute("Bot", true)
	model:SetAttribute("OwnerId", owner.UserId)
	local weapon = WEAPON[(count - 1) % #WEAPON + 1]
	model:SetAttribute("Weapon", weapon)
	local tool = EnemyService and EnemyService.gearTool and EnemyService.gearTool(Enemies.WEAPONS[weapon].gear)
	if tool then
		Outfit.hold(model, tool)
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			pcall(function()
				p.CollisionGroup = "Players"
			end)
		end
	end
	local i = #bots + 1
	local at = (oroot.CFrame * CFrame.new(BotService.slot(i))).Position
	model:PivotTo(CFrame.lookAt(at + Vector3.new(0, 3, 0), at + Vector3.new(0, 3, 0) + flat(oroot.CFrame.LookVector)))
	model.Parent = folder
	pcall(root.SetNetworkOwner, root, nil)
	NpcTune.lean(hum)
	local camelAt = at + oroot.CFrame.RightVector * 5
	local st = CamelService.spawn("Ride", CFrame.lookAt(camelAt + Vector3.new(0, 3, 0), camelAt + Vector3.new(0, 3, 0) + flat(oroot.CFrame.LookVector)), nil, { name = hum.DisplayName .. "'s camel" })
	CamelService.setNeeds(st.model, 100)
	st.model:SetAttribute("BotCamel", true)
	st.drive = { point = camelAt, speed = 0, gap = 4 }
	local now = os.clock()
	local b = setmetatable({
		Character = model,
		Name = name,
		DisplayName = hum.DisplayName,
		UserId = -count,
		model = model,
		hum = hum,
		root = root,
		owner = owner,
		camel = st,
		weapon = weapon,
		tracks = loadTracks(hum),
		nextHit = 0,
		nextThink = 0,
		nextSpot = 0,
		lastFight = 0,
		wander = Vector3.zero,
		stuckT = 0,
		lastPos = root.Position,
		lastHealth = hum.MaxHealth,
		born = now,
	}, Bot)
	table.insert(bots, b)
	setMove(b, "idle")
	hum.HealthChanged:Connect(function(h)
		if h < b.lastHealth and b.tracks.flinch and h > 0 then
			b.tracks.flinch:Play(0.05)
		end
		b.lastHealth = h
	end)
	hum.Died:Connect(function()
		model:SetAttribute("Down", true)
		task.delay(4, BotService.remove, b)
	end)
	return b
end

function BotService.clear()
	for _, b in table.clone(bots) do
		BotService.remove(b)
	end
end

function BotService.list(): { any }
	local out = {}
	for _, b in bots do
		if b.hum.Health > 0 and b.model.Parent then
			table.insert(out, b)
		end
	end
	return out
end

-- the enemy this bot should fight now, or nil
function BotService.threat(b, oroot: BasePart)
	if not EnemyService then
		return nil, math.huge
	end
	local rec, d = EnemyService.nearest(b.root.Position)
	if not rec or d > AI.engage then
		return nil, d
	end
	if flat(rec.root.Position - oroot.Position).Magnitude > AI.leash then
		return nil, d
	end
	return rec, d
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function blade(b, rec, d: number, now: number)
	local W = AI.blade
	local pos = b.root.Position
	local tpos = rec.root.Position
	if d > W.reach - 1 then
		local to = flat(tpos - pos)
		local side = Vector3.new(-to.Z, 0, to.X).Unit * (if b.UserId % 2 == 0 then 1.5 else -1.5)
		b.hum.WalkSpeed = if d > 14 then Config.RUN_SPEED else Config.WALK_SPEED
		b.hum:MoveTo(tpos - to.Unit * (W.reach - 2) + side)
		setMove(b, if d > 14 then "run" else "walk")
		return
	end
	b.hum:MoveTo(pos)
	face(b, tpos)
	setMove(b, "idle")
	if now < b.nextHit then
		return
	end
	b.nextHit = now + rng:NextNumber(W.cooldown[1], W.cooldown[2])
	if b.tracks.slash then
		b.tracks.slash:Play(0.08)
	end
	task.delay(0.3, function()
		if b.hum.Health <= 0 or rec.hum.Health <= 0 or not rec.root.Parent then
			return
		end
		if flat(rec.root.Position - b.root.Position).Magnitude <= W.reach + 1.5 then
			EnemyService.hurt(rec, W.damage, nil)
		end
	end)
end

local function gun(b, rec, d: number, now: number)
	local G = AI.gun
	local pos = b.root.Position
	local tpos = rec.root.Position
	local away = flat(pos - tpos)
	away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(0, 0, 1)
	if b.aiming then
		b.hum:MoveTo(pos)
		face(b, tpos)
		return
	end
	if d > G.far then
		b.hum.WalkSpeed = Config.RUN_SPEED
		b.hum:MoveTo(tpos + away * (G.far - 6))
		setMove(b, "run")
	elseif d < G.near then
		b.hum.WalkSpeed = Config.RUN_SPEED
		b.hum:MoveTo(pos + away * 10)
		setMove(b, "run")
	else
		b.hum:MoveTo(pos)
		setMove(b, "idle")
	end
	if now < b.nextHit or d > G.reach then
		return
	end
	b.nextHit = now + rng:NextNumber(G.cooldown[1], G.cooldown[2])
	b.aiming = true
	b.hum:MoveTo(pos)
	face(b, tpos)
	if b.tracks.gunFire then
		b.tracks.gunFire:Play(0.1)
	end
	task.delay(G.aim, function()
		b.aiming = false
		if b.hum.Health <= 0 or rec.hum.Health <= 0 or not rec.root.Parent then
			return
		end
		local head = b.model:FindFirstChild("Head") :: BasePart?
		local from = if head then head.Position else b.root.Position + Vector3.new(0, 1.5, 0)
		local aim = rec.root.Position
		params.FilterDescendantsInstances = { folder, Workspace:FindFirstChild("Camels") or folder }
		local hit = Workspace:Raycast(from, aim - from, params)
		local clear = not hit or hit.Instance:IsDescendantOf(rec.model)
		local to
		if clear and rng:NextNumber() < Enemies.hitChance((aim - from).Magnitude, flat(rec.root.AssemblyLinearVelocity).Magnitude, false) then
			to = aim
			EnemyService.hurt(rec, G.damage, nil)
		elseif hit and not clear then
			to = hit.Position
		else
			to = aim + Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.2, 1), rng:NextNumber(-1, 1)).Unit * rng:NextNumber(3, 6)
		end
		if remotes then
			remotes.Fight:FireAllClients("shot", b.model, from, to)
		end
	end)
end

local function keepUp(b, oroot: BasePart, spot: Vector3, dt: number)
	local d = flat(spot - b.root.Position).Magnitude
	if d > 2.5 then
		local run = d > 16 or flat(oroot.AssemblyLinearVelocity).Magnitude > Config.WALK_SPEED + 1
		b.hum.WalkSpeed = if run then Config.RUN_SPEED else Config.WALK_SPEED
		b.hum:MoveTo(spot)
		setMove(b, if run then "run" else "walk")
	else
		b.hum:MoveTo(b.root.Position)
		setMove(b, "idle")
		face(b, b.root.Position + oroot.CFrame.LookVector)
	end
end

local function unstick(b, dt: number)
	local moved = flat(b.root.Position - b.lastPos).Magnitude
	b.lastPos = b.root.Position
	if b.hum.MoveDirection.Magnitude > 0.1 and moved < dt * 2 then
		b.stuckT += dt
		if b.stuckT > 0.8 then
			b.hum.Jump = true
			b.stuckT = 0
		end
	else
		b.stuckT = 0
	end
end

function BotService.stepBot(b, dt: number, now: number)
	local oroot = rootOf(b.owner)
	local st = b.camel
	if not oroot or not st.model.Parent then
		return
	end
	local mode = BotService.mode
	local idx = table.find(bots, b) or 1
	if now >= b.nextSpot then
		b.nextSpot = now + rng:NextNumber(AI.respot[1], AI.respot[2])
		b.wander = Vector3.new(rng:NextNumber(-2.5, 2.5), 0, rng:NextNumber(-2.5, 2.5))
	end
	local spot = (oroot.CFrame * CFrame.new(BotService.slot(idx) + b.wander)).Position
	local far = flat(spot - b.root.Position).Magnitude
	if far > AI.teleport and not riding(b) then
		b.model:PivotTo(CFrame.new(spot + Vector3.new(0, 3, 0)) * oroot.CFrame.Rotation)
		st.model:PivotTo(CFrame.new(spot + oroot.CFrame.RightVector * 5 + Vector3.new(0, 3, 0)) * oroot.CFrame.Rotation)
		return
	end
	-- out of the fight for a while: mend
	if now - b.lastFight > AI.calm and b.hum.Health < b.hum.MaxHealth then
		b.hum.Health = math.min(b.hum.MaxHealth, b.hum.Health + AI.mend * dt)
	end
	local rec, d = BotService.threat(b, oroot)
	local hurt = b.hum.Health / b.hum.MaxHealth < AI.retreat
	local wantRide = mode == "Ride" or (mode == "Auto" and BotService.ownerRides(b.owner))
	if rec and mode ~= "Ride" then
		wantRide = false
	end
	if wantRide then
		if not riding(b) then
			mount(b)
		end
		local cd = flat(spot - st.model.Root.Position).Magnitude
		st.drive.point = spot
		st.drive.gap = 3
		st.drive.speed = if cd > 40 then Config.CAMEL.GALLOP elseif cd > 10 then Config.CAMEL.TROT else Config.CAMEL.WALK
		return
	end
	if riding(b) then
		dismount(b)
	end
	-- the camel stays at its rider's shoulder
	st.drive.point = b.root.Position + b.root.CFrame.RightVector * 4 - b.root.CFrame.LookVector * 3
	st.drive.gap = 3
	st.drive.speed = Config.CAMEL.TROT
	if now < b.nextThink then
		unstick(b, dt)
		return
	end
	b.nextThink = now + rng:NextNumber(AI.think[1], AI.think[2])
	if rec and not hurt then
		b.lastFight = now
		if b.weapon == "Flintlock" then
			gun(b, rec, d, now)
		else
			blade(b, rec, d, now)
		end
	elseif mode == "Stay" and not hurt then
		b.hum:MoveTo(b.root.Position)
		setMove(b, "idle")
	else
		if rec then
			b.lastFight = now
		end
		keepUp(b, oroot, if hurt then oroot.Position - oroot.CFrame.LookVector * 4 else spot, dt)
	end
	unstick(b, dt)
end

function BotService.step(dt: number)
	local now = os.clock()
	for _, b in table.clone(bots) do
		if b.hum.Health > 0 and b.model.Parent then
			BotService.stepBot(b, dt, now)
		end
	end
end

function BotService.start()
	CamelService = require(script.Parent.CamelService)
	EnemyService = require(script.Parent.EnemyService)
	remotes = Net.server()
	folder = Workspace:FindFirstChild("Bots") :: Folder or Instance.new("Folder")
	folder.Name = "Bots"
	folder.Parent = Workspace
	EnemyService.extra = BotService.list
	Players.PlayerRemoving:Connect(function(p)
		for _, b in table.clone(bots) do
			if b.owner == p then
				BotService.remove(b)
			end
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.1 then
			BotService.step(acc)
			acc = 0
		end
	end)
end

return BotService
