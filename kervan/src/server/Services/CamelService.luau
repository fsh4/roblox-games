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

local C = Config.CAMEL
local CamelService = {}

local folder
local camels = {} -- model -> state
local owned = {} -- player -> riding camel model
local lastWhistle = {}
local slots = { ride = {}, pack = {} }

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

function CamelService.spawn(kind, cf, owner)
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
	}
	camels[model] = st
	model.Parent = folder
	place(st, cf)
	model.Root:SetNetworkOwner(nil)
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

	-- unridden: follow the whistle or the halter, else stand / rest
	local target, mode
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
		want = Camel.followSpeed(mode, d, st.fat.tired)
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

local function slotList(name)
	local out = {}
	local lobby = Workspace:FindFirstChild("Lobby")
	if lobby then
		for _, d in lobby:GetDescendants() do
			if d:IsA("BasePart") and d.Name == name then
				table.insert(out, d)
			end
		end
	end
	table.sort(out, function(a, b)
		return (a:GetAttribute("Slot") or 0) < (b:GetAttribute("Slot") or 0)
	end)
	return out
end

local function freeRideSpot()
	for _, s in slots.ride do
		local taken = false
		for _, st in camels do
			if st.slot == s then
				taken = true
			end
		end
		if not taken then
			return s.CFrame, s
		end
	end
	-- stable full: line up in the open yard in front of it
	local n = 0
	for _, st in camels do
		if st.kind == "Ride" and not st.slot then
			n += 1
		end
	end
	local base = slots.ride[1] and slots.ride[1].CFrame or CFrame.new(0, 0, 0)
	return base * CFrame.new(-10 + (n % 4) * 10, 0, -16 - (n // 4) * 12), nil
end

local function giveCamel(player)
	if owned[player] then
		return
	end
	local cf, slot = freeRideSpot()
	local st = CamelService.spawn("Ride", cf, player)
	st.slot = slot
	owned[player] = st.model
	player:SetAttribute("CamelName", st.model.Name)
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

function CamelService.start()
	for _, g in { "Camels", "Players" } do
		pcall(PhysicsService.RegisterCollisionGroup, PhysicsService, g)
	end
	PhysicsService:CollisionGroupSetCollidable("Camels", "Players", false)
	PhysicsService:CollisionGroupSetCollidable("Camels", "Camels", false)

	folder = Instance.new("Folder")
	folder.Name = "Camels"
	folder.Parent = Workspace

	slots.ride = slotList("CamelSlot")
	slots.pack = slotList("PackSlot")
	for _, s in slots.pack do
		local st = CamelService.spawn("Pack", s.CFrame, nil)
		st.slot = s
	end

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
			CamelService.despawn(owned[player])
			owned[player] = nil
		end
		lastWhistle[player] = nil
	end)

	RunService.Heartbeat:Connect(function(dt)
		for _, st in camels do
			local ok, err = pcall(CamelService.stepCamel, st, dt)
			if not ok then
				warn("[Kervan] camel step: " .. tostring(err))
			end
		end
	end)
end

return CamelService
