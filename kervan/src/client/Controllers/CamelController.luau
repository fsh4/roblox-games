-- Camels on the client: builds and animates every camel's look, moves riders with the body (RiderSync),
-- drives the camel you ride (the server hands you its physics), shows each prompt only in its zone
-- (Lead in front of the head, Ride beside or behind, nothing while riding) and whistles (Q). Phones have one
-- camel button instead of the Ride prompt: RIDE beside a camel, CALL while yours is off but can hear you.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Progress = require(Shared.Progress)
local Camel = require(Shared.Creatures.Camel)
local CamelUse = require(Shared.Creatures.CamelUse)
local RigAnimator = require(Shared.Creatures.RigAnimator)
local Players_ = Players
local HudController = require(script.Parent.HudController)
local InputController = require(script.Parent.InputController)
local LineController = require(script.Parent.LineController)
local RiderSync = require(script.Parent.RiderSync)
local SoundController = require(script.Parent.SoundController)
local Dust = require(script.Parent.Dust)
local Props = require(Shared.ShowroomProps)
local Hud = require(Shared.Ui.Hud)

local C = Config.CAMEL
local player = Players.LocalPlayer
local CamelController = {}

local anims = {} -- server model -> { anim, look, clip, variant, idleT, nextVar, rope }
local looks -- local folder for the camels' looks (never replicated)
local remotes
local controls
local drive = { speed = 0, yaw = nil }
local hopAt = 0
local ledgeRay = RaycastParams.new()
ledgeRay.CollisionGroup = "Camels"
ledgeRay.RespectCanCollide = true
local riding = nil -- the camel you drive
local guestOn = nil -- the friend's camel you sit on the back of
local toldTired = false
local toldLine = false

local ANIM_RANGE = 260
local frame = 0
CamelController.LOD = { near = 70, mid = 150, offscreen = 30 }

-- how many frames between updates of a camel at pos: 1 near, 2 further, 4 far or out of view
function CamelController.every(pos: Vector3, cam: Camera): number
	local L = CamelController.LOD
	local d = (pos - cam.CFrame.Position).Magnitude
	if d < L.offscreen then
		return 1
	end
	local _, onScreen = cam:WorldToViewportPoint(pos)
	if not onScreen then
		return 4
	end
	return if d < L.near then 1 elseif d < L.mid then 2 else 4
end

-- the padlock and bell a traveller fixed on their camel on the road (server attributes Locked / Belled)
local WORN = { Locked = "Padlock", Belled = "Bell" }
local function dress(model, rec)
	rec.worn = rec.worn or {}
	for attr, gear in WORN do
		local on = model:GetAttribute(attr) == true
		local have = rec.worn[attr]
		if on and not have then
			local parts = {}
			for _, p in Props.gear(gear) do
				p.part.Parent = rec.look.Model
				rec.look:Attach(p.bone, p.part, p.cf)
				table.insert(parts, p.part)
			end
			rec.worn[attr] = parts
		elseif not on and have then
			for _, part in have do
				rec.look:Detach(part)
				part:Destroy()
			end
			rec.worn[attr] = nil
		end
	end
end

local function track(model)
	if anims[model] or not model:GetAttribute("Camel") then
		return
	end
	anims[model] = false -- building
	task.spawn(function()
		if not model:WaitForChild("Root", 10) then
			anims[model] = nil
			return
		end
		local t = 0
		while model:GetAttribute("OwnerId") ~= 0 and model:GetAttribute("Breed") == nil and t < 3 do
			t += task.wait(0.2)
		end
		local breed = Progress.BY.Camels[model:GetAttribute("Breed") or ""]
		local look = Camel.visual(model:GetAttribute("Kind") or "Ride", breed and breed.colors)
		look.Model.Name = model.Name
		look.Model.Parent = looks
		local rec = { anim = RigAnimator.new(Camel.CLIPS), look = look, clip = nil, idleT = 0, nextVar = 4 + math.random() * 6, phase = math.random(0, 3) }
		anims[model] = rec
		dress(model, rec)
		for attr in WORN do
			model:GetAttributeChangedSignal(attr):Connect(function()
				if anims[model] == rec then
					dress(model, rec)
				end
			end)
		end
	end)
end

local function untrack(model)
	local rec = anims[model]
	anims[model] = nil
	for _, seatName in { "Saddle", "Pillion" } do
		local seat = model:FindFirstChild(seatName)
		if seat then
			RiderSync.clear(seat)
		end
	end
	if rec then
		if rec.rope then
			rec.rope:Destroy()
		end
		rec.look:Destroy()
	end
end

local function pickVariant()
	local total = 0
	for _, v in Camel.IDLE_VARIANTS do
		total += v[2]
	end
	local r = math.random() * total
	for _, v in Camel.IDLE_VARIANTS do
		r -= v[2]
		if r <= 0 then
			return v[1]
		end
	end
	return Camel.IDLE_VARIANTS[1][1]
end

-- a camel by its CamelId (the katar's TiedTo points at the camel in front)
local byIdCache = {}
function CamelController.byId(id: number): Model?
	if id == 0 then
		return nil
	end
	local m = byIdCache[id]
	if m and m.Parent and m:GetAttribute("CamelId") == id then
		return m
	end
	byIdCache[id] = nil
	local folder = Workspace:FindFirstChild("Camels")
	if folder then
		for _, c in folder:GetChildren() do
			if c:GetAttribute("CamelId") == id then
				byIdCache[id] = c
				return c
			end
		end
	end
	return nil
end

-- rope from the halter ring to the leader's right hand, or to the tail of the camel in front (drawn locally)
local function updateRope(model, rec)
	local id = model:GetAttribute("LeaderId") or 0
	local leader = id ~= 0 and Players_:GetPlayerByUserId(id)
	local ch = leader and leader.Character
	local hand = ch and (ch:FindFirstChild("RightHand") or ch:FindFirstChild("Right Arm"))
	local a1 = hand and (hand:FindFirstChild("RightGripAttachment") or hand:FindFirstChildOfClass("Attachment"))
	if not a1 then
		local front = CamelController.byId(model:GetAttribute("TiedTo") or 0)
		local frec = front and anims[front]
		a1 = frec and frec.look and frec.look.Back or nil
	end
	if not a1 then
		if rec.rope then
			rec.rope:Destroy()
			rec.rope = nil
		end
		return
	end
	if not rec.rope then
		local beam = Instance.new("Beam")
		beam.Name = "LeadRope"
		beam.Width0, beam.Width1 = 0.16, 0.16
		beam.Segments = 12
		beam.FaceCamera = true
		beam.Color = ColorSequence.new(Color3.fromRGB(196, 160, 104))
		beam.LightInfluence = 1
		beam.Attachment0 = rec.look.Ring
		beam.Parent = rec.look.Model
		rec.rope = beam
	end
	rec.rope.Attachment1 = a1
	local d = (a1.WorldPosition - rec.look.Ring.WorldPosition).Magnitude
	local sag = math.max(0, 11 - d) * 0.35 -- slack rope sags, a taut one is straight
	rec.rope.CurveSize0, rec.rope.CurveSize1 = -sag, sag
end

local function moveVector()
	if not controls then
		local ok, pm = pcall(function()
			return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
		end)
		controls = ok and pm:GetControls() or false
	end
	return controls and controls:GetMoveVector() or Vector3.zero
end

local function mountedCamel()
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if seat and seat:GetAttribute("CamelSeat") then
		if seat.Name == "Pillion" then
			return nil, seat.Parent
		end
		return seat.Parent, nil
	end
	return nil, nil
end

-- keyboard riding is "tank" style like a horse in most Roblox games: W / S forward and back, A / D turn,
-- the camera swings in behind. Touch and gamepad sticks steer toward where you push, seen from the camera.
local function keyboardInput()
	local t = UserInputService:GetLastInputType()
	return t == Enum.UserInputType.Keyboard
		or t == Enum.UserInputType.MouseMovement
		or t == Enum.UserInputType.MouseButton1
		or t == Enum.UserInputType.MouseButton2
		or t == Enum.UserInputType.MouseWheel
end
CamelController.keyboardInput = keyboardInput

local function stepDrive(model, dt)
	local root = model:FindFirstChild("Root")
	if not root then
		return
	end
	local gaitAttr = model:GetAttribute("Gait")
	local tired = model:GetAttribute("Tired") == true
	local mv = moveVector()
	local cam = Workspace.CurrentCamera
	local want = 0
	local dir
	local steering = false
	local full = if InputController.wantRun() then C.GALLOP else C.WALK
	if tired then
		full = C.WALK
	end
	full = math.min(full, model:GetAttribute("NeedSpeed") or C.GALLOP)
	local spur = if (model:GetAttribute("SpurUntil") or 0) > workspace:GetServerTimeNow() then model:GetAttribute("SpurMul") or 1 else 1
	local load = (model:GetAttribute("LoadSpeed") or 1) * (workspace:GetAttribute("WeatherSpeed") or 1) * (workspace:GetAttribute("AdminCamelSpeed") or 1) * spur
	drive.yaw = drive.yaw or select(2, root.CFrame:ToEulerAnglesYXZ())
	local front = CamelController.byId(model:GetAttribute("TiedTo") or 0)
	local frontRoot = front and front:FindFirstChild("Root") :: BasePart?
	local free = gaitAttr ~= "Kneel" and gaitAttr ~= "Rise" and frontRoot == nil
	if frontRoot and mv.Magnitude > 0.3 then
		steering = true
	end
	if free and keyboardInput() then
		local ahead, turn = -mv.Z, mv.X
		if math.abs(turn) > 0.08 then
			steering = true
			local rate = math.rad(C.TURN_RATE) * (if math.abs(drive.speed) > C.TROT then 0.45 else 0.6)
			drive.yaw -= math.sign(turn) * rate * dt
		end
		if ahead > 0.08 then
			steering = true
			want = full * load
		elseif ahead < -0.08 then
			steering = true
			want = -C.BACK
		end
	elseif free and mv.Magnitude > 0.08 then
		local look = cam.CFrame.LookVector
		local yaw = math.atan2(-look.X, -look.Z)
		local rel = CFrame.Angles(0, yaw, 0):VectorToWorldSpace(Vector3.new(mv.X, 0, mv.Z))
		dir = Vector3.new(rel.X, 0, rel.Z)
		local mag = math.min(dir.Magnitude, 1)
		dir = dir.Unit
		steering = true
		want = full * mag * load
	end
	if tired and not toldTired then
		toldTired = true
		HudController.showHint("Your camel is tired - it can only walk", 3)
	elseif not tired then
		toldTired = false
	end
	if dir then
		drive.yaw = Camel.turn(drive.yaw, math.atan2(-dir.X, -dir.Z), math.rad(C.TURN_RATE) * dt)
	end
	-- katar: a tied camel walks in its place behind the camel in front; the rider's hands stay free
	if frontRoot and gaitAttr ~= "Kneel" and gaitAttr ~= "Rise" then
		if steering and not toldLine then
			toldLine = true
			HudController.showHint("Your camel follows the line - UNTIE to steer it yourself", 3)
		end
		local y0 = drive.yaw :: number
		local fwd = Vector3.new(-math.sin(y0), 0, -math.cos(y0))
		local fv = frontRoot.AssemblyLinearVelocity
		local slot = Camel.lineSlot(frontRoot.CFrame)
		local kw, kyaw = Camel.lineDrive(root.Position, fwd, slot, Vector3.new(fv.X, 0, fv.Z).Magnitude, tired)
		want = math.min(kw, (model:GetAttribute("NeedSpeed") or C.GALLOP) * load)
		if kyaw then
			drive.yaw = Camel.turn(drive.yaw, kyaw, math.rad(C.TURN_RATE) * dt)
		elseif kw > 0.5 then
			local fl = frontRoot.CFrame.LookVector
			drive.yaw = Camel.turn(drive.yaw, math.atan2(-fl.X, -fl.Z), math.rad(C.TURN_RATE) * 0.5 * dt)
		end
	elseif not frontRoot then
		toldLine = false
		local cap = model:GetAttribute("LineCap")
		if cap and want > cap then
			want = cap
		end
	end
	local step = C.ACCEL * dt
	drive.speed += math.clamp(want - drive.speed, -step * 1.6, step)
	local fwd = Vector3.new(-math.sin(drive.yaw), 0, -math.cos(drive.yaw))
	root.Move.PlaneVelocity = Vector2.new(fwd.X, fwd.Z) * drive.speed
	root.Face.CFrame = CFrame.Angles(0, drive.yaw, 0)
	if drive.speed > 1.5 and os.clock() > hopAt then
		local h = Camel.ledge(root, fwd, ledgeRay)
		if h and Camel.hop(root, h) then
			hopAt = os.clock() + Camel.STEP_GAP
		end
	end
end

local function setOn(p, on)
	if p and p.Enabled ~= on then
		p.Enabled = on
	end
end

local function onPhone()
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

-- the rope prompt: hidden from a newcomer still in the tutorial and while TIE ON is the thing to press
function CamelController.leadFits(model): boolean
	local held = model:GetAttribute("LeaderId") == player.UserId
	if (held and LineController.mode() == "tie") or (not held and HudController.tutorialActive) then
		return false
	end
	local owner = Players:GetPlayerByUserId(model:GetAttribute("OwnerId") or 0)
	local ch = owner and owner.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local at = ch and ch:FindFirstChild("HumanoidRootPart")
	return CamelUse.leadFits(model, player.UserId, if at and hum and hum.Health > 0 then at.Position else nil)
end

function CamelController.buttonMode(): (string?, Instance?)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local folder = Workspace:FindFirstChild("Camels")
	if not hrp or not hum or hum.Health <= 0 or hum.Sit or riding or guestOn or not folder then
		return nil, nil
	end
	return CamelUse.button(folder, player:GetAttribute("CamelName"), player.UserId, hrp.Position)
end

-- Lead lives in front of the head, Ride beside or behind; a dead band between them keeps the two apart
local function updatePrompts(model, root, rec)
	-- v32: looked up once; ambient, pack and raider camels have none (indexing a missing one froze every camel)
	if rec.prompts == nil or (rec.prompts.lead == nil and rec.prompts.ride == nil and os.clock() > rec.prompts.retry) then
		rec.prompts = { lead = root:FindFirstChild("LeadPrompt", true), ride = root:FindFirstChild("RidePrompt", true), retry = os.clock() + 2 }
	end
	local lead, ride = rec.prompts.lead, rec.prompts.ride
	if not lead and not ride then
		return
	end
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local z = math.huge
	local x = 0
	if hrp then
		local p = root.CFrame:PointToObjectSpace(hrp.Position)
		x, z = p.X, p.Z
	end
	local free = riding == nil and guestOn == nil and hrp ~= nil
	local inFront = z < -C.COLLIDER.Z * 0.5 - 0.4 and math.abs(x) < 4.5
	local atSide = z > -C.COLLIDER.Z * 0.5 + 0.6
	if lead then
		setOn(lead, free and inFront and lead:GetAttribute("Off") ~= true and CamelController.leadFits(model))
	end
	if ride then
		setOn(ride, free and atSide and not onPhone() and CamelUse.canBoard(model, player.UserId))
	end
end

CamelController.updatePrompts = updatePrompts

-- a standing camel turns its head toward the nearest player (procedural layer on top of the clip)
local LOOK_RANGE = 16
local LOOK_MAX = math.rad(65)
local HEAD_SHARE = { neck1 = 0.25, neck2 = 0.35, head = 0.4 }
local function lookAtPlayer(rec, root, pose, clip, dt)
	local want = 0
	if clip == "Idle" or clip == "Chew" or clip == "Look" or clip == "Rest" then
		local best
		for _, p in Players:GetPlayers() do
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if r then
				local d = (r.Position - root.Position).Magnitude
				if d < LOOK_RANGE and (not best or d < best[1]) then
					best = { d, r.Position }
				end
			end
		end
		if best then
			local lp = root.CFrame:PointToObjectSpace(best[2])
			want = math.clamp(math.atan2(-lp.X, -lp.Z), -LOOK_MAX, LOOK_MAX)
		end
	end
	rec.headYaw = (rec.headYaw or 0) + (want - (rec.headYaw or 0)) * math.min(1, dt * 4)
	if math.abs(rec.headYaw) < 1e-3 then
		return pose
	end
	local out = rec.out or {}
	rec.out = out
	for k, v in pose do
		out[k] = v
	end
	for bone, share in HEAD_SHARE do
		out[bone] = CFrame.Angles(0, rec.headYaw * share, 0) * (pose[bone] or CFrame.identity)
	end
	return out
end

local dustRay = RaycastParams.new()
dustRay.FilterType = Enum.RaycastFilterType.Include

local function kickDust(model, rec, root, speed, dt)
	local k = math.clamp((speed - C.WALK * 0.8) / (C.GALLOP - C.WALK * 0.8), 0, 1)
	local d = rec.dust
	if k <= 0 then
		if d then
			d.emit.Rate = 0
		end
		return
	end
	if not d then
		local part = Instance.new("Part")
		part.Name = "CamelDust"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part.Size = Vector3.new(3, 0.2, 5)
		part.Parent = rec.look.Model
		d = { part = part, emit = Dust.emitter(part, "kick"), y = root.Position.Y - 6, t = 0 }
		rec.dust = d
	end
	d.t -= dt
	if d.t <= 0 then
		d.t = 0.3
		local floor = Workspace:FindFirstChild("Journey") and Workspace.Journey:FindFirstChild("Floor")
		dustRay.FilterDescendantsInstances = { floor or Workspace.Terrain }
		local hit = Workspace:Raycast(root.Position, Vector3.new(0, -30, 0), dustRay)
		if hit then
			d.y = hit.Position.Y
		end
	end
	local back = root.CFrame * CFrame.new(0, 0, 3)
	d.part.CFrame = CFrame.new(back.Position.X, d.y + 0.3, back.Position.Z) * root.CFrame.Rotation
	d.emit.Rate = 10 + 34 * k
end

-- a folded blanket under a friend on the back, so they never sit on thin air when the camel carries nothing
local CUSHION = {
	{ Vector3.new(2.1, 0.9, 1.9), Vector3.new(0, 7.55, 2.5), Color3.fromRGB(47, 63, 120) },
	{ Vector3.new(2.16, 0.3, 1.96), Vector3.new(0, 7.55, 2.5), Color3.fromRGB(224, 168, 58) },
}
local function cushion(rec, on: boolean)
	if on == (rec.cushion ~= nil) then
		return
	end
	if not on then
		for _, p in rec.cushion do
			rec.look:Detach(p)
			p:Destroy()
		end
		rec.cushion = nil
		return
	end
	rec.cushion = {}
	for _, c in CUSHION do
		local p = Instance.new("Part")
		p.Name = "Cushion"
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Material = Enum.Material.Fabric
		p.Size, p.Color = c[1], c[3]
		p.Parent = rec.look.Model
		rec.look:Attach("body", p, CFrame.new(c[2]))
		table.insert(rec.cushion, p)
	end
end

local function animate(model, rec, dt, mine)
	local root = model:FindFirstChild("Root")
	if not root then
		return
	end
	local cam = Workspace.CurrentCamera
	local far = (root.Position - cam.CFrame.Position).Magnitude > ANIM_RANGE
	if far and not mine then
		if rec.look.Model.Parent then
			rec.look.Model.Parent = nil -- out of sight: no work at all
		end
		return
	elseif not rec.look.Model.Parent then
		rec.look.Model.Parent = looks
	end
	local v = root.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local gait = model:GetAttribute("Gait") or "Idle"
	if mine and gait ~= "Kneel" and gait ~= "Rise" and gait ~= "Rest" then
		gait = Camel.gaitFor(math.abs(drive.speed)) -- no network delay for your own mount
		speed = math.abs(drive.speed)
	end
	kickDust(model, rec, root, speed, dt)
	local a = rec.anim
	-- now and then a standing camel chews the cud, looks around, grazes or drinks
	local clip = gait
	if gait == "Idle" and not mine then
		if rec.variant then
			rec.varT -= dt
			if rec.varT <= 0 then
				rec.variant = nil
				rec.nextVar = 6 + math.random() * 8
			end
		else
			rec.idleT += dt
			if rec.idleT > rec.nextVar then
				rec.idleT = 0
				rec.variant = pickVariant()
				local len = a.Clips[rec.variant].Length / RigAnimator.FPS
				rec.varT = Camel.LOOP[rec.variant] and len * (1 + math.random(0, 1)) or len
			end
		end
		clip = rec.variant or "Idle"
	else
		rec.variant, rec.idleT = nil, 0
	end
	if rec.clip ~= clip then
		rec.clip = clip
		a:Play(clip, Camel.LOOP[clip] ~= false, (clip == "Kneel" or clip == "Rise") and 0.3 or 0.35)
		if (clip == "Kneel" or clip == "Rise") and root then
			SoundController.playAt(root, "grunt", 0.6)
		end
	end
	local stride = Camel.STRIDE[clip]
	if stride then
		a.Rate = math.clamp(speed / stride, 0.55, 2)
	elseif clip == "Kneel" or clip == "Rise" then
		a.Rate = a.Clips[clip].Length / RigAnimator.FPS / (if clip == "Kneel" then C.KNEEL_TIME else C.RISE_TIME)
	else
		a.Rate = 1
	end
	rec.look:Update(root.CFrame, lookAtPlayer(rec, root, a:Step(dt), clip, dt))
	local seat = model:FindFirstChild("Saddle")
	if seat then
		RiderSync.set(seat, rec.look:Delta("body", C.SEAT))
	end
	local pillion = model:FindFirstChild("Pillion")
	if pillion then
		RiderSync.set(pillion, rec.look:Delta("body", C.PILLION))
		cushion(rec, (model:GetAttribute("GuestId") or 0) ~= 0)
	end
	updateRope(model, rec)
end

local function callCamel()
	if not Config.isJourney() then
		return
	end
	remotes.Whistle:FireServer()
	HudController.showHint("You whistle for your camel", 1.5)
end

-- the client look of a camel (RigVisual), once built
function CamelController.lookOf(model)
	local rec = anims[model]
	return rec and rec.look or nil
end

function CamelController.start()
	remotes = Net.client()
	RiderSync.start()
	looks = Instance.new("Folder")
	looks.Name = "CamelLooks"
	looks.Parent = Workspace
	task.spawn(function()
		local folder = Workspace:WaitForChild("Camels", 8) -- journey servers only
		if not folder then
			Players.LocalPlayer:SetAttribute("KervanCamelsReady", true)
			folder = Workspace:WaitForChild("Camels", 60)
		end
		if folder then
			folder.ChildAdded:Connect(track)
			for _, m in folder:GetChildren() do
				track(m)
			end
			folder.ChildRemoved:Connect(untrack)
			-- the loading screen waits for this: every camel here now has its look built
			local t = os.clock()
			repeat
				local busy = false
				for _, m in folder:GetChildren() do
					if m:GetAttribute("Camel") and anims[m] == false then
						busy = true
					end
				end
				task.wait(0.1)
			until not busy or os.clock() - t > 20
		end
		Players.LocalPlayer:SetAttribute("KervanCamelsReady", true)
	end)

	ContextActionService:BindAction("KervanWhistle", function(_, state)
		if state == Enum.UserInputState.Begin then
			callCamel()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.Q, Enum.KeyCode.ButtonY)
	local function bindCall()
		local b = HudController.refs and HudController.refs.call
		if b and not b:GetAttribute("Bound") then
			b:SetAttribute("Bound", true)
			b.Activated:Connect(function()
				local mode, model = CamelController.buttonMode()
				if mode == "ride" then
					remotes.Katar:FireServer("ride", model)
					SoundController.play("click", 0.5, 1.1)
				elseif mode == "call" then
					callCamel()
				end
			end)
		end
	end
	bindCall()
	local buttonT = 0
	RunService.Heartbeat:Connect(function(dt)
		buttonT += dt
		if buttonT < 0.12 then
			return
		end
		buttonT = 0
		local refs = HudController.refs
		if refs and refs.call then
			Hud.camelButton(refs, (CamelController.buttonMode()))
		end
	end)
	HudController.gui.DescendantAdded:Connect(function(d)
		if d.Name == "CallButton" then
			task.defer(bindCall)
		end
	end)

	RunService:BindToRenderStep("KervanRideCam", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if riding and drive.yaw and keyboardInput() and math.abs(drive.speed) > 1 and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			local cam = Workspace.CurrentCamera
			local look = cam.CFrame.LookVector
			local camYaw = math.atan2(-look.X, -look.Z)
			local target = drive.yaw
			local d = (target - camYaw + math.pi) % (2 * math.pi) - math.pi
			local turn = d * math.min(1, dt * 2.4)
			local focus = cam.Focus.Position
			cam.CFrame = CFrame.new(focus) * CFrame.Angles(0, turn, 0) * CFrame.new(-focus) * cam.CFrame
		end
	end)

	RunService.PreRender:Connect(function(dt)
		local mount, guest = mountedCamel()
		if mount ~= riding then
			if riding and not mount then
				CamelController.stepOff(riding)
			end
			riding = mount
			drive.speed, drive.yaw = 0, nil
			HudController.setRiding(mount ~= nil)
		end
		if guest ~= guestOn then
			if guestOn and not guest then
				CamelController.stepOff(guestOn)
			end
			guestOn = guest
			HudController.setGuest(guest ~= nil)
		end
		if riding then
			stepDrive(riding, dt)
		end
		frame += 1
		local cam = Workspace.CurrentCamera
		for model, rec in anims do
			if rec and model.Parent then
				local mine = model == riding
				local root = model:FindFirstChild("Root") :: BasePart?
				-- v32: near camels every frame, far or unseen ones less often (their time adds up, so clips keep pace)
				rec.dtAcc = (rec.dtAcc or 0) + dt
				local every = if mine or not root or not cam then 1 else CamelController.every(root.Position, cam)
				if (frame + (rec.phase or 0)) % every == 0 then
					local step = rec.dtAcc
					rec.dtAcc = 0
					local ok, err = pcall(animate, model, rec, step, mine)
					if ok and root then
						ok, err = pcall(updatePrompts, model, root, rec)
					end
					if not ok and not rec.warned then
						rec.warned = true
						warn("[Kervan] camel " .. model.Name .. ": " .. tostring(err))
					end
				end
			end
		end
	end)
end

-- getting off: land on your feet on the camel's left side, on the ground, facing where it faces
function CamelController.stepOff(model)
	local root = model:FindFirstChild("Root")
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not root or not hrp or not hum then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ch, model, looks }
	local spot
	for _, side in { -4.6, 4.6, 0 } do
		local at = root.CFrame * Vector3.new(side, 0, if side == 0 then 6 else 0)
		local hit = Workspace:Raycast(at + Vector3.new(0, 6, 0), Vector3.new(0, -30, 0), params)
		if hit then
			spot = hit.Position
			break
		end
	end
	if not spot then
		return
	end
	local lift = hum.HipHeight + hrp.Size.Y / 2 + 0.1
	local _, yaw = root.CFrame:ToEulerAnglesYXZ()
	task.defer(function()
		if not hrp.Parent then
			return
		end
		local from = hrp.CFrame
		local goal = CFrame.new(spot + Vector3.new(0, lift, 0)) * CFrame.Angles(0, yaw, 0)
		local T = 0.55
		local t = 0
		hrp.Anchored = true
		player:SetAttribute("Dismounting", true)
		while t < T and hrp.Parent do
			t += RunService.PreRender:Wait()
			local e = math.clamp(t / T, 0, 1)
			local s = e * e * (3 - 2 * e)
			local arc = math.sin(e * math.pi) * 1.6
			local cf = from:Lerp(goal, s)
			hrp.CFrame = CFrame.new(cf.Position + Vector3.new(0, arc, 0)) * goal.Rotation
		end
		if hrp.Parent then
			hrp.CFrame = goal
			hrp.Anchored = false
			hrp.AssemblyLinearVelocity = Vector3.zero
			hum:ChangeState(Enum.HumanoidStateType.Landed)
		end
		task.delay(0.35, function()
			player:SetAttribute("Dismounting", nil)
		end)
		SoundController.play("land", 0.5)
	end)
end

return CamelController
