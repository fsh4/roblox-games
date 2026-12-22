-- E1 / E2 camels: spawn in the stable, halter (lead), riding, whistle (Q), kneel / rise, fatigue.
-- Unridden camels are driven here (server owns their physics). A rider gets network ownership and drives on the
-- client (CamelController); the server only classifies the gait, counts fatigue and checks the speed.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Camel = require(ReplicatedStorage.Shared.Creatures.Camel)
local Needs = require(ReplicatedStorage.Shared.Needs)
local Journey = require(ReplicatedStorage.Shared.Journey)
local remotesRef
local PlayerService = require(script.Parent.PlayerService)
local JourneyService = require(script.Parent.JourneyService)
local DataService = require(script.Parent.DataService)

local C = Config.CAMEL
local CamelService = {}

local folder
local camels = {} -- model -> state
local owned = {} -- player -> riding camel model
local lastWhistle = {}
local nextId = 0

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
local ledgeRay = RaycastParams.new()
ledgeRay.CollisionGroup = "Camels"
ledgeRay.RespectCanCollide = true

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
	p.GamepadKeyCode = if key == Enum.KeyCode.H then Enum.KeyCode.DPadRight else Enum.KeyCode.ButtonX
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
	st.leadPrompt:SetAttribute("Short", "LET GO")
end

-- kneel (if standing), then run fn, then rise
local function notify(player, tone, title, text)
	if remotesRef and typeof(player) == "Instance" then
		remotesRef.Notify:FireClient(player, tone, title, text, "warn")
	end
end

local function lieDown(st)
	if st.busy or st.gait == "Rest" or st.gait == "Kneel" then
		return
	end
	st.busy = true
	setGait(st, "Kneel", C.KNEEL_TIME)
	task.delay(C.KNEEL_TIME, function()
		if st.gait == "Kneel" then
			setGait(st, "Rest")
		end
		st.busy = false
	end)
end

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

function CamelService.stand(st)
	couchThen(st, function() end)
end

function CamelService.mount(st, player)
	local root, hum = hrp(player)
	if not root or st.rider or st.kind ~= "Ride" or st.owner ~= player or st.busy then
		return false
	end
	if (root.Position - st.model.Root.Position).Magnitude > 16 then
		return false
	end
	if st.model:GetAttribute("Down") then
		notify(player, "bad", "Camel too weak to ride", "feed it first")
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

-- a friend climbs on behind the rider: onto a waiting camel after it kneels, onto a ridden one while it stands
-- or walks slowly. They only sit there: the owner drives, and the camel obeys the owner's call as before.
function CamelService.mountGuest(st, player)
	local root, hum = hrp(player)
	local seat = st.model:FindFirstChild("Pillion")
	if not root or not seat or seat.Occupant or st.guestPending or st.busy or st.ambient or st.drive or not st.owner or st.owner == player or hum.Sit then
		return false
	end
	if (root.Position - st.model.Root.Position).Magnitude > 16 then
		return false
	end
	if st.model:GetAttribute("Down") then
		notify(player, "bad", "Camel too weak to ride", "it needs food first")
		return false
	end
	if st.rider and flat(st.model.Root.AssemblyLinearVelocity).Magnitude > C.WALK * 0.5 then
		notify(player, "warn", "Too fast to climb on", "ask them to stop")
		return false
	end
	st.guestPending = player
	local function sit()
		local r2, h2 = hrp(player)
		if r2 and seat.Parent and not seat.Occupant and (r2.Position - st.model.Root.Position).Magnitude < 18 then
			st.guestAllowed = player
			seat:Sit(h2)
		end
		st.guestPending = nil
	end
	if st.rider then
		sit()
	else
		couchThen(st, sit)
	end
	return true
end

-- one press of RIDE by any camel: your own takes you on the saddle, a friend's on the seat behind
function CamelService.board(player, model)
	local st = model and camels[model]
	if not st then
		return false
	end
	if st.owner == player then
		return CamelService.mount(st, player)
	end
	return CamelService.mountGuest(st, player)
end

-- take someone off a seat they may not use. Deferred: Seat:Sit marks them seated again after the Occupant event.
local function putOff(seat, hum)
	task.defer(function()
		if seat.Occupant == hum then
			local w = seat:FindFirstChild("SeatWeld")
			if w then
				w:Destroy()
			end
			hum.Sit = false
		end
	end)
end

local function onGuestChanged(st)
	local seat = st.model.Pillion
	local hum = seat.Occupant
	local player = hum and Players:GetPlayerFromCharacter(hum.Parent)
	if hum and (not player or st.guestAllowed ~= player) then
		putOff(seat, hum)
		return
	end
	if not hum then
		st.guestAllowed = nil
	end
	local was = st.guest
	st.guest = player
	st.model:SetAttribute("GuestId", if player then player.UserId else 0)
	-- a second body in the assembly must not take the camel's physics away from its rider
	local root = st.model.Root
	if root:IsDescendantOf(Workspace) then
		pcall(root.SetNetworkOwner, root, st.rider)
	end
	if player or was then
		PlayerService.markTeleport(player or was, 2)
	end
end

local function onSeatChanged(st)
	local hum = st.model.Saddle.Occupant
	local player = hum and Players:GetPlayerFromCharacter(hum.Parent)
	local root = st.model.Root
	if hum and player ~= st.owner then
		putOff(st.model.Saddle, hum) -- only the owner rides (E1)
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
			-- the rider's own client puts them on their feet beside the camel (CamelController.stepOff)
		end
	end
end

-- opts.ambient: a lobby camel (no prompts, no seat); opts.ambient.wander makes it stroll and come over to players
function CamelService.spawn(kind, cf, owner, opts)
	local name = (opts and opts.name) or (owner and (owner.DisplayName .. "'s camel")) or "Pack camel"
	local model = Camel.build(kind, name)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "Camels"
		end
	end
	model:SetAttribute("OwnerId", owner and owner.UserId or 0)
	local fit = opts and opts.fit
	if fit then
		CamelService.fit(model, fit)
	end
	if owner then
		CamelService.setNeeds(model, 100)
	end
	model:SetAttribute("RiderId", 0)
	model:SetAttribute("GuestId", 0)
	model:SetAttribute("LeaderId", 0)
	nextId += 1
	model:SetAttribute("CamelId", nextId)
	model:SetAttribute("TiedTo", 0)
	local st = {
		model = model,
		kind = kind,
		owner = owner,
		gait = "Rest",
		hold = 0,
		fat = { fatigue = 0, tired = false, mul = fit and fit.fatigue or 1 },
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
		for _, seatName in { "Saddle", "Pillion" } do
			local seat = model:FindFirstChild(seatName)
			if seat then
				seat.Disabled = true
			end
		end
		if st.ambient.wander then
			setGait(st, "Idle")
		end
		return st
	end
	st.leadPrompt = prompt(model.Root, "LeadPrompt", "Lead", "LEAD", Enum.KeyCode.H, C.LEAD_POINT, 6.5)
	st.leadPrompt.ObjectText = name
	st.leadPrompt.Triggered:Connect(function(player)
		if st.leader == player then
			CamelService.release(st)
		elseif st.tiedTo and player == owner and CamelService.untie then
			CamelService.untie(st)
			if st.gait == "Rest" then
				couchThen(st, function() end)
			end
			CamelService.lead(st, player)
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
			CamelService.board(player, model)
		end)
		model.Saddle:GetPropertyChangedSignal("Occupant"):Connect(function()
			onSeatChanged(st)
		end)
		model.Pillion:GetPropertyChangedSignal("Occupant"):Connect(function()
			onGuestChanged(st)
		end)
	end
	return st
end

-- breed and gear (Progress.loadout(...).camel): what the clients draw, how far it hears, what it eats, carries
function CamelService.fit(model, fit)
	model:SetAttribute("Breed", fit.breed)
	model:SetAttribute("SpeedMul", fit.speed)
	model:SetAttribute("NeedMul", fit.need)
	model:SetAttribute("CallMul", fit.call)
	model:SetAttribute("CamelSlots", fit.slots)
	model:SetAttribute("CamelKg", fit.kg)
	model:SetAttribute("Cover", fit.cover)
	model:SetAttribute("RideHeat", fit.heat)
	local st = camels[model]
	if st then
		st.fat.mul = fit.fatigue
	end
end

function CamelService.despawn(model)
	local st = camels[model]
	if not st then
		return
	end
	CamelService.release(st)
	if CamelService.lineOut then
		pcall(CamelService.lineOut, st, "A camel left the line")
	end
	camels[model] = nil
	if CamelService.beforeDespawn then
		pcall(CamelService.beforeDespawn, model)
	end
	local pillion = model:FindFirstChild("Pillion")
	if pillion and pillion.Occupant then
		pillion.Occupant.Sit = false
	end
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
	local model = CamelService.ownedBy(player)
	local st = model and camels[model]
	local root = hrp(player)
	if not st or not root or st.rider then
		return false
	end
	local d = flat(root.Position - st.model.Root.Position).Magnitude
	lastWhistle[player] = now
	if st.model:GetAttribute("Down") then
		notify(player, "bad", "Camel is down", "feed it where it lies")
		return false
	end
	if d > C.WHISTLE_RANGE * (st.model:GetAttribute("CallMul") or 1) then
		notify(player, "warn", "Camel can't hear you", string.format("%d m away", math.floor(d / 0.6 / 10 + 0.5) * 10))
		return false
	end
	if st.leader and st.leader ~= player then
		CamelService.release(st)
	end
	if st.tiedTo and CamelService.untie then
		CamelService.untie(st)
		notify(player, "warn", "Your camel left the line", "it comes to you")
	end
	st.whistle = { player = player, t = 0, limit = C.WHISTLE_TIME + d / C.TROT }
	player:SetAttribute("Whistled", now)
	if st.gait == "Rest" and not st.busy then
		couchThen(st, function() end)
	end
	return true
end

-- walls in the way: look along the wanted direction at chest height; if blocked, take the clearest
-- direction that still leads toward the target (tries 25..90 degrees either side, nearest side first)
local FEEL = 12
local function clear(origin, dir)
	return Workspace:Raycast(origin, dir * FEEL, rayParams) == nil
end
function CamelService.steer(root, to)
	local dir = to.Unit
	local origin = root.Position + Vector3.new(0, 0.6, 0)
	local reach = math.min(FEEL, to.Magnitude)
	if Workspace:Raycast(origin, dir * reach, rayParams) == nil then
		return dir
	end
	for _, a in { 25, 45, 65, 90 } do
		for _, sgn in { 1, -1 } do
			local r = math.rad(a * sgn)
			local c, sn = math.cos(r), math.sin(r)
			local cand = Vector3.new(dir.X * c - dir.Z * sn, 0, dir.X * sn + dir.Z * c)
			if clear(origin, cand) then
				return cand
			end
		end
	end
	return dir
end

-- one AI / bookkeeping step for one camel
-- the camel's one bar (journey camels with an owner): food and water both fill it, the road drains it, a well
-- tops it up, an empty bar slows it and then lays it down
local WARN = { 30, 10, 0 }
function CamelService.stepNeeds(st, dt, speed)
	local model = st.model
	if not st.owner or st.ambient or not Config.isJourney() then
		return
	end
	st.needT = (st.needT or 0) + dt
	st.needStuds = (st.needStuds or 0) + speed * dt
	if st.needT < 0.5 then
		return
	end
	local temp = Needs.temperature(Workspace:GetAttribute("Hour") or 12, Workspace:GetAttribute("Weather"), Workspace:GetAttribute("WeatherLevel"), false) + (Workspace:GetAttribute("AdminTemp") or 0)
	local cost = Needs.gaitCost(st.needStuds / st.needT, C.WALK, C.GALLOP)
	local drain = Needs.camelDrain(st.needStuds, Journey.KM, cost, temp) * (model:GetAttribute("NeedMul") or 1) * Needs.woundDrain(model:GetAttribute("Wound") or 0) * (if st.inLine then C.LINE_DRAIN else 1)
	local wound = model:GetAttribute("Wound") or 0
	if wound > 0 then
		-- v31: wounds close on their own, slowly (Camel Medicine is the quick way)
		st.healAcc = (st.healAcc or 0) + Needs.WOUND_HEAL * st.needT
		if st.healAcc >= 1 then
			local whole = math.floor(st.healAcc)
			st.healAcc -= whole
			CamelService.setWound(model, wound - whole)
		end
	end
	st.needT, st.needStuds = 0, 0
	local before = model:GetAttribute("Feed") or 100
	local v = math.max(0, before - drain)
	for _, w in CollectionService:GetTagged("Well") do
		if w:IsA("BasePart") and (w.Position - model.Root.Position).Magnitude < 26 then
			v = math.min(100, v + 25)
			break
		end
	end
	CamelService.setNeeds(model, v)
	local last = st.warnedFeed or 100
	for _, lv in WARN do
		if v <= lv and last > lv and remotesRef then
			local title = if lv == 0 then "Camel exhausted" else "Camel is getting weak"
			local text = if lv == 0 then "it can only crawl" else "feed or water it"
			remotesRef.Notify:FireClient(st.owner, if lv == 0 then "bad" else "warn", title, text, "warn")
		end
	end
	st.warnedFeed = v
	if v < Needs.CAMEL_PROMISE and not st.promised then
		st.promised = true
		if CamelService.onLow then
			task.spawn(CamelService.onLow, st.owner, "Feed", model.Root.Position)
		end
	elseif v > 45 then
		st.promised = nil
	end
end

-- wounds 0..100 (thorns, scorpions); the speed cap follows. Returns the new value
function CamelService.setWound(model, wound: number): number
	local v = math.floor(math.clamp(wound, 0, 100) + 0.5)
	model:SetAttribute("Wound", v)
	CamelService.setNeeds(model, model:GetAttribute("Feed") or 100)
	return v
end

-- a fresh hurt on the camel: wound it, flinch, tell the owner once in a while
function CamelService.hurt(model, amount: number, cause: string)
	local st = camels[model]
	if not st then
		return 0
	end
	local before = model:GetAttribute("Wound") or 0
	local v = CamelService.setWound(model, before + amount)
	model:SetAttribute("Hurt", (model:GetAttribute("Hurt") or 0) + 1)
	local now = os.clock()
	if st.owner and (st.toldHurt or 0) < now then
		st.toldHurt = now + 12
		local title = if cause == "Scorpion" then "A scorpion stung your camel" else "Thorns cut your camel"
		local text = if v >= Needs.WOUND_SLOW then "it can't run - use Camel Medicine" else "Camel Medicine heals it"
		notify(st.owner, if v >= Needs.WOUND_SLOW then "bad" else "warn", title, text)
	end
	return v
end

-- energy 0..100; "Water" mirrors it for older readers
function CamelService.setNeeds(model, energy)
	energy = math.clamp(energy, 0, 100)
	local v = math.floor(energy * 10) / 10
	model:SetAttribute("Feed", v)
	model:SetAttribute("Water", v)
	local wasDown = model:GetAttribute("Down") == true
	local wound = model:GetAttribute("Wound") or 0
	local hunger = Needs.camelCap(energy, wasDown and model:GetAttribute("DownWhy") ~= "Wound")
	local capName = Needs.woundCap(hunger, wound)
	local down = capName == "down"
	local cap = if down then 0 elseif capName == "crawl" then C.WALK * Needs.CAMEL_CRAWL elseif capName == "trot" then C.TROT else C.GALLOP
	if model:GetAttribute("NeedSpeed") ~= cap then
		model:SetAttribute("NeedSpeed", cap)
	end
	if down ~= wasDown then
		model:SetAttribute("Down", down)
		model:SetAttribute("DownWhy", if down then (if hunger == "down" then "Hunger" else "Wound") else nil)
		local st = camels[model]
		if st then
			if down then
				st.whistle = nil
				CamelService.release(st)
				if CamelService.lineOut and (st.tiedTo or st.inLine) then
					local who = if typeof(st.owner) == "Instance" then st.owner.DisplayName else "A traveller"
					task.defer(CamelService.lineOut, st, who .. "'s camel lay down")
				end
				lieDown(st)
				if hunger == "down" then
					notify(st.owner, "bad", "Camel lay down", "it needs food or water")
				else
					notify(st.owner, "bad", "Camel lay down", "too hurt - use Camel Medicine")
				end
			else
				if st.gait == "Rest" and not st.busy and not st.rider then
					couchThen(st, function() end)
				end
				notify(st.owner, "good", "Camel is up again")
			end
		end
	end
end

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

	CamelService.stepNeeds(st, dt, speed)
	local cap = model:GetAttribute("NeedSpeed") or C.GALLOP
	if st.rider then
		-- rider drives on the client: check the speed only
		local spur = if (model:GetAttribute("SpurUntil") or 0) > Workspace:GetServerTimeNow() then model:GetAttribute("SpurMul") or 1 else 1
		local limit = math.min(Camel.maxSpeed(st.fat.tired), cap) * (model:GetAttribute("LoadSpeed") or 1) * (Workspace:GetAttribute("AdminCamelSpeed") or 1) * spur + C.SPEED_SLACK
		if speed > limit then
			st.over = (st.over or 0) + dt
			if st.over > 0.6 then
				root.AssemblyLinearVelocity = vel.Unit * math.min(Camel.maxSpeed(st.fat.tired), cap) * (Workspace:GetAttribute("AdminCamelSpeed") or 1) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
				st.over = 0
				model:SetAttribute("SpeedFlags", (model:GetAttribute("SpeedFlags") or 0) + 1)
			end
		else
			st.over = 0
		end
		return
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
		if not target or st.whistle.t > (st.whistle.limit or C.WHISTLE_TIME) then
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
	-- katar: a tied camel keeps its place behind the camel in front
	local front = st.tiedTo
	if not target and front and front.model.Parent then
		target, mode = front.model.Root, "line"
		if front.model:GetAttribute("Gait") == "Rest" and flat(Camel.lineSlot(target.CFrame) - root.Position).Magnitude < 6 then
			target, mode = nil, nil
			if st.gait == "Idle" and not st.busy and speed < 1 then
				lieDown(st)
			end
		end
	end
	-- v27: a raider's camel is driven by its rider's AI (EnemyService): a spot to reach and a speed
	if st.drive then
		target, mode = root, "drive"
	end
	if model:GetAttribute("Down") then
		target = nil
	end
	local want = 0
	if target and st.gait == "Rest" and not st.busy then
		couchThen(st, function() end) -- someone wants it: get up straight away
	end
	if target and not st.busy and st.gait ~= "Rest" then
		-- aim a little ahead of a moving player: hides the network delay of their position
		local lineYaw
		local slot = if mode == "line" then Camel.lineSlot(target.CFrame) else nil
		local to = if mode == "drive"
			then flat(st.drive.point - root.Position)
			elseif slot then flat(slot - root.Position)
			else flat(target.Position + target.AssemblyLinearVelocity * 0.3 - root.Position)
		local d = to.Magnitude
		if mode == "line" then
			local fwd = Vector3.new(-math.sin(st.yaw), 0, -math.cos(st.yaw))
			want, lineYaw = Camel.lineDrive(root.Position, fwd, slot, flat(target.AssemblyLinearVelocity).Magnitude, st.fat.tired)
		elseif mode == "stroll" then
			want = if d > 1.5 then math.min(C.WALK * 0.5, math.sqrt(2 * C.ACCEL * 0.4 * d)) else 0
			if want == 0 then
				amb.goal = nil -- arrived: stand, chew, look around
			end
		elseif mode == "drive" then
			local gap = st.drive.gap or 4
			want = if d > gap then math.min(st.drive.speed, math.sqrt(2 * C.ACCEL * 1.5 * (d - gap)) + 2) else 0
		elseif mode == "curious" then
			want = math.min(Camel.followSpeed("lead", d, false), C.WALK * 0.7)
		else
			want = Camel.followSpeed(mode, d, st.fat.tired)
		end
		local mul = (model:GetAttribute("LoadSpeed") or 1) * (Workspace:GetAttribute("WeatherSpeed") or 1) * (Workspace:GetAttribute("AdminCamelSpeed") or 1)
		want = if mode == "line" then math.min(want, cap * mul) else math.min(want, cap) * mul
		if mode == "whistle" and want == 0 then
			st.whistle = nil
		end
		local lineCap = model:GetAttribute("LineCap")
		if mode == "lead" and lineCap then
			want = math.min(want, lineCap)
		end
		if mode == "line" then
			if lineYaw and d > 4 then
				local aim = CamelService.steer(root, to)
				st.yaw = Camel.turn(st.yaw, math.atan2(-aim.X, -aim.Z), math.rad(C.TURN_RATE) * dt)
			elseif lineYaw then
				st.yaw = Camel.turn(st.yaw, lineYaw, math.rad(C.TURN_RATE) * dt)
			else
				local tl = target.CFrame.LookVector
				if want > 0.5 then
					st.yaw = Camel.turn(st.yaw, math.atan2(-tl.X, -tl.Z), math.rad(C.TURN_RATE) * 0.5 * dt)
				end
			end
		elseif d > 0.5 then
			local aim = CamelService.steer(root, to)
			st.yaw = Camel.turn(st.yaw, math.atan2(-aim.X, -aim.Z), math.rad(C.TURN_RATE) * dt)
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
	if st.speedWant > 1.5 and os.clock() > (st.hopAt or 0) then
		local h = Camel.ledge(root, fwd, ledgeRay)
		if h and Camel.hop(root, h) then
			st.hopAt = os.clock() + Camel.STEP_GAP
		end
	end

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

local function rideSlot()
	local used = {}
	for _, st in camels do
		if st.kind == "Ride" and st.slot then
			used[st.slot] = true
		end
	end
	local i = 1
	while used[i] do
		i += 1
	end
	return i
end

local function giveCamel(player)
	if owned[player] then
		return
	end
	local fit = nil
	if CamelService.fitFor then
		local t = 0
		while typeof(player) == "Instance" and player.Parent and not DataService.isLoaded(player) and t < 8 do
			t += task.wait(0.25)
		end
		if owned[player] or (typeof(player) == "Instance" and not player.Parent) then
			return
		end
		fit = CamelService.fitFor(player)
	end
	local slot = rideSlot()
	local st = CamelService.spawn("Ride", JourneyService.startCF(slot), player, { fit = fit })
	st.slot = slot
	owned[player] = st.model
	player:SetAttribute("CamelName", st.model.Name)
	if CamelService.onCamelGiven then
		task.spawn(CamelService.onCamelGiven, player, st.model)
	end
end

function CamelService.positions()
	local out = {}
	for _, st in camels do
		local root = st.model and st.model:FindFirstChild("Root")
		if root then
			table.insert(out, root.Position)
		end
	end
	return out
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

-- 8c: its owner went to sleep: the camel lies down where it stands (calling or leading gets it up)
function CamelService.rest(model)
	local st = camels[model]
	if not st or st.rider or st.leader then
		return false
	end
	st.whistle = nil
	lieDown(st)
	return true
end

local function setupGroups()
	for _, g in { "Camels", "Players" } do
		pcall(PhysicsService.RegisterCollisionGroup, PhysicsService, g)
	end
	PhysicsService:CollisionGroupSetCollidable("Camels", "Players", false)
	PhysicsService:CollisionGroupSetCollidable("Camels", "Camels", false)
	pcall(PhysicsService.RegisterCollisionGroup, PhysicsService, "CamelPass")
	PhysicsService:CollisionGroupSetCollidable("Camels", "CamelPass", false)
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
	JourneyService.camelPositions = CamelService.positions

	local remotes = Net.server()
	remotesRef = remotes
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

	stepAll()
end

return CamelService
