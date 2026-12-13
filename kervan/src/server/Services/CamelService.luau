-- E1 / E2 camels: spawn in the stable, halter (lead), riding, whistle (Q), kneel / rise, fatigue.
-- Unridden camels are driven here (server owns their physics). A rider gets network ownership and drives on the
-- client (CamelController); the server only classifies the gait, counts fatigue and checks the speed.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Camel = require(ReplicatedStorage.Shared.Creatures.Camel)
local PlayerService = require(script.Parent.PlayerService)
local JourneyService = require(script.Parent.JourneyService)

local C = Config.CAMEL
local CamelService = {}

local folder
local camels = {} -- model -> state
local owned = {} -- player -> riding camel model
local lastWhistle = {}

CamelService.camels = camels

local function hrp(player)
	local ch = player and player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		return ch:FindFirstChild("HumanoidRootPart"), hum
	end
	return nil
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function setGait(st, gait, hold)
	st.gait = gait
	st.hold = hold or 0
	if st.model:GetAttribute("Gait") ~= gait then
		st.model:SetAttribute("Gait", gait)
	end
end

-- ground under a point: the "Camels" group collides with neither characters nor camels, so the ray skips both
local rayParams = RaycastParams.new()
rayParams.CollisionGroup = "Camels"
local function groundY(pos)
	local hit = Workspace:Raycast(pos + Vector3.new(0, 20, 0), Vector3.new(0, -80, 0), rayParams)
	return hit and hit.Position.Y
end

local function place(st, cf)
	local y = groundY(cf.Position) or cf.Position.Y
	local root = st.model.Root
	root.AssemblyLinearVelocity = Vector3.zero
	st.model:PivotTo(CFrame.new(cf.Position.X, y + C.COLLIDER.Y / 2, cf.Position.Z) * cf.Rotation)
	st.yaw = math.atan2(-cf.LookVector.X, -cf.LookVector.Z)
	root.Face.CFrame = CFrame.Angles(0, st.yaw, 0)
	st.lastPos, st.stuckT = root.Position, 0
end

-- small custom prompts (drawn by the client's PromptController). Each sits on its own attachment so it
-- shows where it makes sense: Lead at the camel's head, Ride at the saddle. The client switches them on
-- only in their zone (Lead in front, Ride beside or behind) and never while you ride; "Off" is the server's veto.
local function prompt(root, name, action, short, key, at, range)
	local a = Instance.new("Attachment")
	a.Name = name .. "Point"
	a.Position = at
	a.Parent = root
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = action
	p.KeyboardKeyCode = key
	p.HoldDuration = 0.25
	p.MaxActivationDistance = range
	p.RequiresLineOfSight = false
	p.Style = Enum.ProximityPromptStyle.Custom
	p:SetAttribute("Short", short)
	p:SetAttribute("Off", false)
	p.Parent = a
	return p
end

local function setKatar(st, on)
	st.inKatar = on
	st.outT = 0
	st.model:SetAttribute("InKatar", on)
end
CamelService.setKatar = setKatar

function CamelService.release(st)
	st.leader = nil
	st.model:SetAttribute("LeaderId", 0) -- clients draw the rope from this
	if st.leadPrompt then
		st.leadPrompt.ActionText = "Lead"
		st.leadPrompt:SetAttribute("Short", "LEAD")
	end
end

function CamelService.lead(st, player)
	for _, other in camels do
		if other.leader == player then
			CamelService.release(other) -- one halter per hand
		end
	end
	st.leader = player
	st.whistle = nil
	if st.katarIndex then
		setKatar(st, false)
	end
	st.model:SetAttribute("LeaderId", player.UserId)
	st.leadPrompt.ActionText = "Let go"
	st.leadPrompt:SetAttribute("Short", "DROP")
end

-- kneel (if standing), then run fn, then rise
local function couchThen(st, fn)
	if st.busy then
		return
	end
	st.busy = true
	task.spawn(function()
		if st.gait ~= "Rest" then
			setGait(st, "Kneel", C.KNEEL_TIME)
			task.wait(C.KNEEL_TIME)
		end
		fn()
		setGait(st, "Rise", C.RISE_TIME)
		task.wait(C.RISE_TIME)
		setGait(st, "Idle")
		st.busy = false
	end)
end

function CamelService.mount(st, player)
	local root, hum = hrp(player)
	if not root or st.rider or st.kind ~= "Ride" or st.owner ~= player or st.busy then
		return false
	end
	if (root.Position - st.model.Root.Position).Magnitude > 16 then
		return false
	end
	CamelService.release(st)
	st.whistle = nil
	st.pending = player
	couchThen(st, function()
		local r2, h2 = hrp(player)
		if st.pending == player and r2 and (r2.Position - st.model.Root.Position).Magnitude < 18 then
			st.model.Saddle:Sit(h2)
		end
		st.pending = nil
	end)
	return true
end

local function onSeatChanged(st)
	local hum = st.model.Saddle.Occupant
	local player = hum and Players:GetPlayerFromCharacter(hum.Parent)
	local root = st.model.Root
	if hum and player ~= st.owner then
		hum.Sit = false -- only the owner rides (E1)
		return
	end
	if player then
		st.rider = player
		st.model:SetAttribute("RiderId", player.UserId)
		root.Move.PlaneVelocity = Vector2.zero
		pcall(root.SetNetworkOwner, root, player)
		PlayerService.markTeleport(player, 2)
		if st.ridePrompt then
			st.ridePrompt:SetAttribute("Off", true)
		end
		if st.leadPrompt then
			if st.leader then
				CamelService.release(st)
			end
			st.leadPrompt:SetAttribute("Off", true)
		end
	else
		local was = st.rider
		st.rider = nil
		st.model:SetAttribute("RiderId", 0)
		if root:IsDescendantOf(Workspace) then
			pcall(root.SetNetworkOwner, root, nil)
		end
		root.Move.PlaneVelocity = Vector2.zero
		st.speedWant = 0
		if st.leadPrompt then
			st.leadPrompt:SetAttribute("Off", false)
		end
		if st.ridePrompt then
			st.ridePrompt:SetAttribute("Off", false)
		end
		if was then
			PlayerService.markTeleport(was, 2)
			local r = hrp(was)
			if r then -- step off to the camel's left side instead of dropping from the hump
				local side = root.CFrame * CFrame.new(-4.2, -C.COLLIDER.Y / 2 + 3, 0)
				task.defer(function()
					if was.Character then
						was.Character:PivotTo(CFrame.new(side.Position) * root.CFrame.Rotation)
					end
				end)
			end
		end
	end
end

-- opts.ambient: a lobby camel (no prompts, no seat); opts.ambient.wander makes it stroll and come over to players
function CamelService.spawn(kind, cf, owner, opts)
	local name = owner and (owner.DisplayName .. "'s camel") or "Pack camel"
	local model = Camel.build(kind, name)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "Camels"
		end
	end
	model:SetAttribute("OwnerId", owner and owner.UserId or 0)
	model:SetAttribute("RiderId", 0)
	model:SetAttribute("LeaderId", 0)
	local st = {
		model = model,
		kind = kind,
		owner = owner,
		gait = "Rest",
		hold = 0,
		fat = { fatigue = 0, tired = false },
		yaw = 0,
		speedWant = 0,
		idleT = 0,
		stuckT = 0,
		home = cf,
		ambient = opts and opts.ambient,
	}
	camels[model] = st
	model.Parent = folder
	place(st, cf)
	model.Root:SetNetworkOwner(nil)
	if st.ambient then
		model:SetAttribute("Ambient", true)
		local seat = model:FindFirstChild("Saddle")
		if seat then
			seat.Disabled = true
		end
		if st.ambient.wander then
			setGait(st, "Idle")
		end
		return st
	end
	st.leadPrompt = prompt(model.Root, "LeadPrompt", "Lead", "LEAD", Enum.KeyCode.F, C.LEAD_POINT, 6.5)
	st.leadPrompt.ObjectText = name
	st.leadPrompt.Triggered:Connect(function(player)
		if st.leader == player then
			CamelService.release(st)
		elseif not st.rider and not st.busy and (not owner or owner == player or not st.leader) then
			if st.gait == "Rest" then
				couchThen(st, function() end) -- stand up first
			end
			CamelService.lead(st, player)
		end
	end)
	if kind == "Ride" then
		st.ridePrompt = prompt(model.Root, "RidePrompt", "Ride", "RIDE", Enum.KeyCode.E, C.RIDE_POINT, 8)
		st.ridePrompt.ObjectText = name
		st.ridePrompt:SetAttribute("OwnerOnly", owner and owner.UserId or 0)
		st.ridePrompt.Triggered:Connect(function(player)
			CamelService.mount(st, player)
		end)
		model.Saddle:GetPropertyChangedSignal("Occupant"):Connect(function()
			onSeatChanged(st)
		end)
	end
	return st
end

function CamelService.despawn(model)
	local st = camels[model]
	if not st then
		return
	end
	CamelService.release(st)
	camels[model] = nil
	model:Destroy()
end

function CamelService.whistle(player)
	if not Config.isJourney() then
		return false -- the camel is called on the journey; in the Han it waits in the stable
	end
	local now = os.clock()
	if lastWhistle[player] and now - lastWhistle[player] < Config.WHISTLE_COOLDOWN then
		return false
	end
	local model = owned[player]
	local st = model and camels[model]
	local root = hrp(player)
	if not st or not root or st.rider then
		return false
	end
	lastWhistle[player] = now
	if st.leader and st.leader ~= player then
		CamelService.release(st)
	end
	st.whistle = { player = player, t = 0 }
	if st.katarIndex then
		setKatar(st, false)
	end
	player:SetAttribute("Whistled", now)
	local d = flat(root.Position - st.model.Root.Position).Magnitude
	if d > C.WHISTLE_TELEPORT then
		local back = root.CFrame * CFrame.new(0, 0, 40)
		place(st, CFrame.lookAt(back.Position, root.Position * Vector3.new(1, 0, 1) + Vector3.new(0, back.Position.Y, 0)))
	end
	if st.gait == "Rest" and not st.busy then
		couchThen(st, function() end)
	end
	return true
end

-- one AI / bookkeeping step for one camel
function CamelService.stepCamel(st, dt)
	local model = st.model
	local root = model.Root
	local vel = flat(root.AssemblyLinearVelocity)
	local speed = vel.Magnitude

	-- the gait the clients animate
	if st.hold > 0 then
		st.hold -= dt
	elseif st.gait ~= "Rest" then
		setGait(st, Camel.gaitFor(speed))
	end
	Camel.stepFatigue(st.fat, dt, st.gait)
	local f = math.floor(st.fat.fatigue + 0.5)
	if model:GetAttribute("Fatigue") ~= f then
		model:SetAttribute("Fatigue", f)
	end
	if model:GetAttribute("Tired") ~= st.fat.tired then
		model:SetAttribute("Tired", st.fat.tired)
	end

	if st.rider then
		-- rider drives on the client: check the speed only
		local limit = Camel.maxSpeed(st.fat.tired) + C.SPEED_SLACK
		if speed > limit then
			st.over = (st.over or 0) + dt
			if st.over > 0.6 then
				root.AssemblyLinearVelocity = vel.Unit * Camel.maxSpeed(st.fat.tired) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
				st.over = 0
				model:SetAttribute("SpeedFlags", (model:GetAttribute("SpeedFlags") or 0) + 1)
			end
		else
			st.over = 0
		end
		return
	end

	if st.katarIndex and not st.leader and not st.whistle then
		if st.inKatar then
			CamelService.stepKatar(st, dt)
			return
		end
		-- left alone off the katar: after a while it walks back to its place
		st.outT = (st.outT or 0) + dt
		if st.outT > C.KATAR_RETURN then
			setKatar(st, true)
		end
	end

	-- unridden: follow the whistle or the halter (lobby camels: a curious player, or a stroll), else stand / rest
	local target, mode
	local amb = st.ambient
	if amb and amb.wander then
		target, mode = CamelService.ambientTarget(st, dt)
	end
	if st.whistle then
		st.whistle.t += dt
		target = hrp(st.whistle.player)
		mode = "whistle"
		if not target or st.whistle.t > C.WHISTLE_TIME then
			st.whistle = nil
			target = nil
		end
	end
	if not target and st.leader then
		target = hrp(st.leader)
		mode = "lead"
		if not target or flat(target.Position - root.Position).Magnitude > C.LEAD_BREAK then
			CamelService.release(st)
			target = nil
		end
	end
	local want = 0
	if target and st.gait == "Rest" and not st.busy then
		couchThen(st, function() end) -- someone wants it: get up straight away
	end
	if target and not st.busy and st.gait ~= "Rest" then
		-- aim a little ahead of a moving player: hides the network delay of their position
		local to = flat(target.Position + target.AssemblyLinearVelocity * 0.3 - root.Position)
		local d = to.Magnitude
		if mode == "stroll" then
			want = if d > 1.5 then math.min(C.WALK * 0.5, math.sqrt(2 * C.ACCEL * 0.4 * d)) else 0
			if want == 0 then
				amb.goal = nil -- arrived: stand, chew, look around
			end
		elseif mode == "curious" then
			want = math.min(Camel.followSpeed("lead", d, false), C.WALK * 0.7)
		else
			want = Camel.followSpeed(mode, d, st.fat.tired)
		end
		if mode == "whistle" and want == 0 then
			st.whistle = nil
		end
		if d > 0.5 then
			st.yaw = Camel.turn(st.yaw, math.atan2(-to.X, -to.Z), math.rad(C.TURN_RATE) * dt)
		end
		-- E1 stuck rule
		if want > 0 then
			if st.lastPos and flat(root.Position - st.lastPos).Magnitude > 2 then
				st.lastPos, st.stuckT = root.Position, 0
			else
				st.stuckT += dt
				if st.stuckT > C.STUCK_TIME then
					local hop = root.Position + to.Unit * C.STUCK_HOP
					place(st, CFrame.lookAt(hop, hop + to.Unit))
				end
			end
		else
			st.lastPos, st.stuckT = root.Position, 0
		end
	end
	-- smooth acceleration toward the wanted speed, along the facing
	local cur = st.speedWant
	local step = C.ACCEL * dt
	st.speedWant = cur + math.clamp(want - cur, -step * 1.5, step)
	local fwd = Vector3.new(-math.sin(st.yaw), 0, -math.cos(st.yaw))
	root.Move.PlaneVelocity = Vector2.new(fwd.X, fwd.Z) * st.speedWant
	root.Face.CFrame = CFrame.Angles(0, st.yaw, 0)

	-- idle long enough -> kneel and rest
	if not target and st.gait == "Idle" and not st.busy and speed < 1 then
		st.idleT += dt
		if st.idleT > C.IDLE_TO_REST then
			st.idleT = 0
			st.busy = true
			setGait(st, "Kneel", C.KNEEL_TIME)
			task.delay(C.KNEEL_TIME, function()
				if camels[model] and st.gait == "Kneel" then
					setGait(st, "Rest")
				end
				st.busy = false
			end)
		end
	else
		st.idleT = 0
	end
end

-- E1 katar: walk in this camel's slot on the road (server-driven when nobody rides it)
function CamelService.stepKatar(st, dt)
	local model = st.model
	local root = model.Root
	local slot, dir = JourneyService.slot(st)
	local want, yaw = Camel.katarDrive(root.Position, slot, dir, JourneyService.headSpeed(), st.fat.tired)
	if st.gait == "Rest" then
		if want > 0 and not st.busy then
			couchThen(st, function() end)
		end
		want, yaw = 0, nil
	elseif st.busy then
		want = 0
	end
	if yaw then
		st.yaw = Camel.turn(st.yaw, yaw, math.rad(C.TURN_RATE) * dt)
	end
	if want > 0 then
		if st.lastPos and flat(root.Position - st.lastPos).Magnitude > 2 then
			st.lastPos, st.stuckT = root.Position, 0
		else
			st.stuckT += dt
			if st.stuckT > C.STUCK_TIME then
				local to = flat(slot - root.Position)
				local hop = if to.Magnitude > C.STUCK_HOP then root.Position + to.Unit * C.STUCK_HOP else slot
				place(st, CFrame.lookAt(hop, hop + dir))
			end
		end
	else
		st.lastPos, st.stuckT = root.Position, 0
	end
	local step = C.ACCEL * dt
	st.speedWant += math.clamp(want - st.speedWant, -step * 1.5, step)
	local fwd = Vector3.new(-math.sin(st.yaw), 0, -math.cos(st.yaw))
	root.Move.PlaneVelocity = Vector2.new(fwd.X, fwd.Z) * st.speedWant
	root.Face.CFrame = CFrame.Angles(0, st.yaw, 0)
	if want == 0 and st.gait == "Idle" and not st.busy and root.AssemblyLinearVelocity.Magnitude < 1 then
		st.idleT += dt
		if st.idleT > C.IDLE_TO_REST then
			st.idleT = 0
			st.busy = true
			setGait(st, "Kneel", C.KNEEL_TIME)
			task.delay(C.KNEEL_TIME, function()
				if camels[model] and st.gait == "Kneel" then
					setGait(st, "Rest")
				end
				st.busy = false
			end)
		end
	else
		st.idleT = 0
	end
end

-- a rider steps out of the katar by steering, and back in by riding up to the slot and letting go
function CamelService.onRider(player, action)
	local model = owned[player]
	local st = model and camels[model]
	if not st or st.rider ~= player or not st.katarIndex then
		return false
	end
	if action == "untie" and st.inKatar then
		setKatar(st, false)
		return true
	elseif action == "rejoin" and not st.inKatar then
		local slot = JourneyService.slot(st)
		if flat(slot - st.model.Root.Position).Magnitude <= C.KATAR_REJOIN then
			setKatar(st, true)
			return true
		end
	end
	return false
end

-- the katar lines up at its slots while it waits to set out
function CamelService.lineUp()
	for _, st in camels do
		if st.katarIndex and not st.rider then
			place(st, JourneyService.slotCF(st.katarIndex))
		end
	end
end

-- where a journey starts: camels wait in a row beside the start (the lobby has no camels at all)
-- a lobby camel walks over to the nearest player close to its home, else strolls to a random spot near home
local function nearestPlayer(pos, range)
	local best, bd
	for _, p in Players:GetPlayers() do
		local r = hrp(p)
		if r then
			local d = flat(r.Position - pos).Magnitude
			if d < range and (not bd or d < bd) then
				best, bd = r, d
			end
		end
	end
	return best
end

function CamelService.ambientTarget(st, dt)
	local amb = st.ambient
	local root = st.model.Root
	local home = st.home.Position
	local near = nearestPlayer(root.Position, 18)
	if near and flat(near.Position - home).Magnitude < amb.leash then
		amb.goal = nil
		return near, "curious"
	end
	amb.t = (amb.t or 0) - dt
	if not amb.goal and amb.t <= 0 then
		amb.t = 10 + math.random() * 12
		local a = math.random() * math.pi * 2
		local r = math.random() * amb.radius
		amb.goal = home + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
	end
	if amb.goal then
		return { Position = amb.goal, AssemblyLinearVelocity = Vector3.zero }, "stroll"
	end
	return nil
end

local function startCF()
	local s = Workspace:FindFirstChild("JourneySpawn")
	if s then
		return s.CFrame
	end
	local road = Workspace:FindFirstChild("RoadPreview")
	if road then
		for _, d in road:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("ArrivePoint") then
				return d.CFrame
			end
		end
	end
	return CFrame.new()
end

local function freeRideSpot()
	local n = 0
	for _, st in camels do
		if st.kind == "Ride" then
			n += 1
		end
	end
	return startCF() * CFrame.new(14 + (n % 3) * 9, 0, 4 + (n // 3) * 12)
end

local function giveCamel(player)
	if owned[player] then
		return
	end
	local st = CamelService.spawn("Ride", freeRideSpot(), player)
	owned[player] = st.model
	player:SetAttribute("CamelName", st.model.Name)
	JourneyService.join(st)
	if JourneyService.state.mode == "Depart" then
		CamelService.lineUp()
	end
end

local function setCharacterGroup(character)
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "Players"
		end
	end
	character.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			d.CollisionGroup = "Players"
		end
	end)
end

function CamelService.ownedBy(player)
	return owned[player]
end

local function setupGroups()
	for _, g in { "Camels", "Players" } do
		pcall(PhysicsService.RegisterCollisionGroup, PhysicsService, g)
	end
	PhysicsService:CollisionGroupSetCollidable("Camels", "Players", false)
	PhysicsService:CollisionGroupSetCollidable("Camels", "Camels", false)
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "Camels"
		folder.Parent = Workspace
	end
end

local stepping = false
local function stepAll()
	if stepping then
		return
	end
	stepping = true
	RunService.Heartbeat:Connect(function(dt)
		if CamelService.manual then
			return
		end
		for _, st in camels do
			local ok, err = pcall(CamelService.stepCamel, st, dt)
			if not ok then
				warn("[Kervan] camel step: " .. tostring(err))
			end
		end
	end)
end

-- lobby: only the courtyard's ambient camels (nobody rides, leads or calls a camel in the Han)
local function startLobby()
	setupGroups()
	local lobby = Workspace:FindFirstChild("Lobby")
	if lobby then
		for _, a in lobby:GetDescendants() do
			if a:IsA("BasePart") and a.Name == "LobbyCamel" then
				local wander = a:GetAttribute("Mode") == "Wander"
				local cf = CFrame.new(a.Position) * a.CFrame.Rotation
				CamelService.spawn(a:GetAttribute("Kind") or "Pack", cf, nil, { ambient = { wander = wander, radius = 7, leash = 24 } })
			end
		end
	end
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(setCharacterGroup)
	end)
	for _, p in Players:GetPlayers() do
		p.CharacterAdded:Connect(setCharacterGroup)
		if p.Character then
			setCharacterGroup(p.Character)
		end
	end
	stepAll()
end

function CamelService.start()
	if not Config.isJourney() then
		startLobby()
		return
	end
	setupGroups()

	if not JourneyService.state.sp then
		JourneyService.begin()
	end
	JourneyService.camelOf = CamelService.ownedBy
	local pack = CamelService.spawn("Pack", startCF() * CFrame.new(-14, 0, 6), nil)
	JourneyService.join(pack)
	CamelService.lineUp()
	JourneyService.onRider = CamelService.onRider

	local remotes = Net.server()
	remotes.Whistle.OnServerEvent:Connect(function(player)
		CamelService.whistle(player)
	end)

	local function added(player)
		player.CharacterAdded:Connect(setCharacterGroup)
		if player.Character then
			setCharacterGroup(player.Character)
		end
		task.defer(giveCamel, player)
	end
	Players.PlayerAdded:Connect(added)
	for _, p in Players:GetPlayers() do
		added(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		for _, st in camels do
			if st.leader == player then
				CamelService.release(st)
			end
			if st.whistle and st.whistle.player == player then
				st.whistle = nil
			end
		end
		if owned[player] then
			local st = camels[owned[player]]
			if st then
				JourneyService.leave(st)
			end
			CamelService.despawn(owned[player])
			owned[player] = nil
		end
		lastWhistle[player] = nil
	end)

	stepAll()
end

return CamelService
