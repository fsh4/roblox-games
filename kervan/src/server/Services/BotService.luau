-- v30: admin test bots. Each is an R15 traveller with its own riding camel that keeps up with the admin who made it:
-- it walks beside its camel or rides it, and punches what comes close. EnemyService hunts bots like players (they
-- stand in through EnemyService.extra), so a lone admin can test a full caravan's night.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Enemies = require(Shared.Enemies)
local Admin = require(Shared.Admin)

local BotService = {}

local CamelService
local EnemyService

local rng = Random.new()
local folder: Folder
local bots = {} :: { any }
local count = 0
BotService.bots = bots
BotService.mode = "Walk"

local PUNCH = { reach = 7, damage = 14, every = 0.9 }
local KEEP = { walk = 7, run = 18, ride = 10 }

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

local function rootOf(player: Player): BasePart?
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		return ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	return nil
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
	for _, name in { "idle", "walk", "run", "slash", "sit" } do
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. Enemies.ANIMS[name]
		local ok, track = pcall(animator.LoadAnimation, animator, a)
		if ok then
			track.Priority = if name == "slash" then Enum.AnimationPriority.Action
				elseif name == "idle" then Enum.AnimationPriority.Idle
				else Enum.AnimationPriority.Movement
			track.Looped = name ~= "slash"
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

-- where bot i keeps to around its admin: a loose fan behind and to the sides
function BotService.slot(i: number): Vector3
	local side = if i % 2 == 1 then 1 else -1
	local row = math.ceil(i / 2)
	return Vector3.new(side * (5 + row * 2), 0, 6 + row * 7)
end

local function weld(b)
	local seat = b.camel.model:FindFirstChild("Saddle") :: BasePart?
	if not seat or b.root:FindFirstChild("RiderWeld") then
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
end

local function unweld(b)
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
end

local function riding(b): boolean
	return b.root:FindFirstChild("RiderWeld") ~= nil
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

function BotService.spawn(owner: Player)
	if #bots >= Admin.BOTS.max then
		return nil, "full"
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
	local camelAt = at + oroot.CFrame.RightVector * 5
	local st = CamelService.spawn("Ride", CFrame.lookAt(camelAt + Vector3.new(0, 3, 0), camelAt + Vector3.new(0, 3, 0) + flat(oroot.CFrame.LookVector)), nil, { name = hum.DisplayName .. "'s camel" })
	CamelService.setNeeds(st.model, 100)
	st.model:SetAttribute("BotCamel", true)
	st.drive = { point = camelAt, speed = 0, gap = 4 }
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
		tracks = loadTracks(hum),
		nextHit = 0,
		stuckT = 0,
		lastPos = root.Position,
	}, Bot)
	table.insert(bots, b)
	setMove(b, "idle")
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

-- swing at the closest enemy within reach
local function fight(b, now: number)
	if not EnemyService or now < b.nextHit or riding(b) then
		return
	end
	local rec, d = EnemyService.nearest(b.root.Position)
	if not rec or d > PUNCH.reach then
		return
	end
	b.nextHit = now + PUNCH.every
	local to = flat(rec.root.Position - b.root.Position)
	if to.Magnitude > 0.1 then
		b.root.CFrame = CFrame.lookAt(b.root.Position, b.root.Position + to.Unit)
	end
	if b.tracks.slash then
		b.tracks.slash:Play(0.05)
	end
	EnemyService.hurt(rec, PUNCH.damage, nil)
end

function BotService.stepBot(b, dt: number, now: number)
	local oroot = rootOf(b.owner)
	local st = b.camel
	if not oroot or not st.model.Parent then
		return
	end
	local mode = BotService.mode
	local idx = table.find(bots, b) or 1
	local spot = (oroot.CFrame * CFrame.new(BotService.slot(idx))).Position
	if mode == "Ride" then
		if not riding(b) then
			weld(b)
		end
		setMove(b, "sit")
		local d = flat(spot - st.model.Root.Position).Magnitude
		st.drive.point = spot
		st.drive.gap = 3
		st.drive.speed = if d > 40 then Config.CAMEL.GALLOP elseif d > KEEP.ride then Config.CAMEL.TROT else Config.CAMEL.WALK
		return
	end
	if riding(b) then
		unweld(b)
	end
	local camelSpot = b.root.Position + b.root.CFrame.RightVector * 4 - b.root.CFrame.LookVector * 3
	st.drive.point = camelSpot
	st.drive.gap = 3
	st.drive.speed = Config.CAMEL.TROT
	if mode == "Stay" then
		b.hum:MoveTo(b.root.Position)
		setMove(b, "idle")
		fight(b, now)
		return
	end
	local d = flat(spot - b.root.Position).Magnitude
	if d > 140 then
		b.model:PivotTo(CFrame.new(spot + Vector3.new(0, 3, 0)) * oroot.CFrame.Rotation)
		st.model:PivotTo(CFrame.new(spot + oroot.CFrame.RightVector * 5 + Vector3.new(0, 3, 0)) * oroot.CFrame.Rotation)
		return
	end
	if d > 2.5 then
		b.hum.WalkSpeed = if d > KEEP.run then Config.RUN_SPEED else Config.WALK_SPEED
		b.hum:MoveTo(spot)
		setMove(b, if d > KEEP.run then "run" else "walk")
		local moved = flat(b.root.Position - b.lastPos).Magnitude
		b.stuckT = if moved < 0.3 * dt * 10 then b.stuckT + dt else 0
		if b.stuckT > 1.2 then
			b.hum.Jump = true
			b.stuckT = 0
		end
	else
		b.hum:MoveTo(b.root.Position)
		setMove(b, "idle")
	end
	b.lastPos = b.root.Position
	fight(b, now)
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
		if acc >= 0.2 then
			BotService.step(acc)
			acc = 0
		end
	end)
end

return BotService
