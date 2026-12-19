-- v39 the wandering merchant (Shared/Wanderer): Zahir drives his cart behind two camels down the road toward the
-- caravan. The camels walk on their own (CamelService "drive"), the cart follows their yoke, its wheels turn, and he
-- sits on the bench. When a traveller comes close he pulls up, climbs down, waves and opens trade; when everyone has
-- gone on he climbs back up and drives away.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Journey = require(Shared.Journey)
local Wanderer = require(Shared.Wanderer)
local Cart = require(Shared.WandererCart)
local Sounds = require(Shared.Sounds)
local Trade = require(Shared.Trade)

local WandererService = {}

local JourneyService, CamelService, ShopService, TradeService, RoadService
local S = { km = nil, rig = nil, met = false, done = false }
WandererService.state = S

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Exclude

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function groundY(at: Vector3, skip: { Instance }): number?
	ground.FilterDescendantsInstances = skip
	local hit = Workspace:Raycast(at + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), ground)
	return hit and hit.Position.Y
end

WandererService.extra = nil :: (() -> { BasePart })?

local function travellers(): { BasePart }
	local out = if WandererService.extra then WandererService.extra() else {}
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hum and root and hum.Health > 0 then
			table.insert(out, root)
		end
	end
	return out
end

local function nearest(pos: Vector3): (BasePart?, number)
	local best, bd = nil, math.huge
	for _, r in travellers() do
		local d = flat(r.Position - pos).Magnitude
		if d < bd then
			best, bd = r, d
		end
	end
	return best, bd
end

local function sound(parent: Instance, id: number, volume: number, looped: boolean, far: number): Sound
	local s = Instance.new("Sound")
	s.SoundId = Sounds.asset(id)
	s.Volume = volume
	s.Looped = looped
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 10
	s.RollOffMaxDistance = far
	s.Parent = parent
	return s
end

-- the floating name over his head
local function nameTag(npc: Model)
	local head = npc:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	local g = Instance.new("BillboardGui")
	g.Name = "WandererTag"
	g.Size = UDim2.fromOffset(220, 54)
	g.StudsOffset = Vector3.new(0, 2.6, 0)
	g.MaxDistance = 90
	g.LightInfluence = 0
	g.Parent = head
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, 0, 0, 30)
	name.Font = Enum.Font.FredokaOne
	name.TextSize = 24
	name.TextColor3 = Color3.fromRGB(255, 226, 150)
	name.TextStrokeTransparency = 0.2
	name.Text = Trade.PLACES.Wanderer.title
	name.Parent = g
	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.fromOffset(0, 28)
	sub.Size = UDim2.new(1, 0, 0, 20)
	sub.Font = Enum.Font.FredokaOne
	sub.TextSize = 15
	sub.TextColor3 = Color3.fromRGB(80, 220, 200)
	sub.TextStrokeTransparency = 0.3
	sub.Text = "RARE TRADER"
	sub.Parent = g
end

local function track(npc: Model, key: string, looped: boolean)
	local hum = npc:FindFirstChildOfClass("Humanoid")
	local animator = hum and (hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum))
	if not animator then
		return nil
	end
	local a = Instance.new("Animation")
	a.AnimationId = Wanderer.ANIMS[key]
	local ok, tr = pcall(animator.LoadAnimation, animator, a)
	if ok and tr then
		tr.Looped = looped
		return tr
	end
	return nil
end

local function play(rig, key: string)
	for k, tr in rig.tracks do
		if k ~= key and tr.IsPlaying then
			tr:Stop(0.2)
		end
	end
	local tr = rig.tracks[key]
	if tr and not tr.IsPlaying then
		tr:Play(0.2)
	end
end

-- where the cart stands, from the camels' yoke: the pair's middle, their heading, the ground under the axle
local function cartFrame(rig): CFrame?
	local a = rig.camels[1].model:FindFirstChild("Root") :: BasePart?
	local b = rig.camels[2].model:FindFirstChild("Root") :: BasePart?
	if not a or not b then
		return nil
	end
	local mid = (a.Position + b.Position) / 2
	local fwd = flat(a.CFrame.LookVector + b.CFrame.LookVector)
	if fwd.Magnitude < 1e-3 then
		fwd = flat(rig.last.LookVector)
	end
	fwd = fwd.Unit
	local at = mid - fwd * (math.abs(Cart.POLE_Z) + 0.2)
	local y = groundY(at, { rig.cart, rig.camels[1].model, rig.camels[2].model, rig.npc }) or (rig.last.Position.Y)
	return CFrame.lookAt(Vector3.new(at.X, y, at.Z), Vector3.new(at.X, y, at.Z) + fwd)
end

local function placeCart(rig, cf: CFrame, dt: number)
	local prev = rig.last
	local moved = flat(cf.Position - prev.Position).Magnitude
	local k = math.min(1, dt * 8)
	cf = prev:Lerp(cf, k)
	rig.rolled += moved * k
	rig.spin = (rig.spin + moved * k / Cart.WHEEL_R) % (math.pi * 2)
	rig.last = cf
	local spinCF = CFrame.Angles(-rig.spin, 0, 0)
	local cfs = table.create(#rig.parts)
	for i, p in rig.parts do
		local off = rig.offsets[i]
		local axle = rig.axle[p]
		if axle then
			cfs[i] = cf * axle * spinCF * axle:Inverse() * off
		else
			cfs[i] = cf * off
		end
	end
	Workspace:BulkMoveTo(rig.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	-- the traces from the yoke to each camel's chest
	local tip = cf * rig.poleTip
	for i, st in rig.camels do
		local root = st.model:FindFirstChild("Root") :: BasePart?
		local rope = rig.ropes[i]
		if root and rope then
			local to = root.Position + root.CFrame.LookVector * 1.5 + Vector3.new(0, 0.5, 0)
			local from = tip.Position + tip.RightVector * (if i == 1 then -2.6 else 2.6)
			local d = (to - from).Magnitude
			rope.Size = Vector3.new(0.16, 0.16, math.max(0.2, d))
			rope.CFrame = CFrame.lookAt((from + to) / 2, to)
		end
	end
	return cf
end

local function seatCF(rig): CFrame
	return rig.last * rig.seat * CFrame.new(0, Wanderer.SEAT_UP, 0)
end

local function stepCF(rig): CFrame
	local p = (rig.last * rig.step).Position
	local y = groundY(p, { rig.cart, rig.npc }) or p.Y
	local root = rig.npc:FindFirstChild("HumanoidRootPart") :: BasePart
	local hum = rig.npc:FindFirstChildOfClass("Humanoid") :: Humanoid
	local up = hum.HipHeight + root.Size.Y / 2
	return CFrame.lookAt(Vector3.new(p.X, y + up, p.Z), Vector3.new(p.X, y + up, p.Z) - rig.last.RightVector)
end

-- an arc from one frame to another over t seconds, the root moved each frame
local function hop(rig, from: CFrame, to: CFrame, t: number, lift: number)
	local root = rig.npc:FindFirstChild("HumanoidRootPart") :: BasePart
	local t0 = os.clock()
	while os.clock() - t0 < t do
		local k = (os.clock() - t0) / t
		local e = k * k * (3 - 2 * k)
		local cf = from:Lerp(to, e)
		root.CFrame = cf + Vector3.new(0, math.sin(k * math.pi) * lift, 0)
		RunService.Heartbeat:Wait()
	end
	root.CFrame = to
end

local function faceNearest(rig)
	local root = rig.npc:FindFirstChild("HumanoidRootPart") :: BasePart
	local who = nearest(root.Position)
	if who then
		local look = flat(who.Position - root.Position)
		if look.Magnitude > 0.5 then
			root.CFrame = CFrame.lookAt(root.Position, root.Position + look.Unit)
		end
	end
end

local function climbDown(rig)
	rig.mode = "climbing"
	rig.loop.Playing = false
	play(rig, "jump")
	hop(rig, seatCF(rig), stepCF(rig), 0.75, 2.2)
	play(rig, "idle")
	faceNearest(rig)
	if rig.tracks.wave then
		rig.tracks.wave:Play(0.15)
	end
	rig.prompt.Enabled = true
	rig.mode = "open"
	rig.quiet = 0
	if not S.met then
		S.met = true
		rig.chime:Play()
	end
end

local function climbUp(rig)
	rig.mode = "climbing"
	rig.prompt.Enabled = false
	local root = rig.npc:FindFirstChild("HumanoidRootPart") :: BasePart
	local at = stepCF(rig)
	if flat(root.Position - at.Position).Magnitude > 0.5 then
		play(rig, "walk")
		hop(rig, root.CFrame, at, 0.8, 0)
	end
	play(rig, "jump")
	hop(rig, root.CFrame, seatCF(rig), 0.7, 2.4)
	play(rig, "sit")
	rig.mode = "travel"
	rig.loop.Playing = true
end

local function drive(rig, s: number, speed: number)
	for i, st in rig.camels do
		local side = if i == 1 then -2.6 else 2.6
		local p = Journey.at(JourneyService.state.sp, s, Wanderer.LANE + side)
		st.drive = st.drive or { point = p, speed = speed, gap = 1.5 }
		st.drive.point = p
		st.drive.speed = speed
	end
end

local function holdStill(rig)
	for _, st in rig.camels do
		local root = st.model:FindFirstChild("Root") :: BasePart?
		if root and st.drive then
			st.drive.point = root.Position
			st.drive.speed = 0
		end
	end
end

function WandererService.despawn()
	local rig = S.rig
	if not rig then
		return
	end
	S.rig = nil
	S.done = true
	for _, st in rig.camels do
		st.drive = nil
		if st.model.Parent then
			CamelService.despawn(st.model)
		end
	end
	rig.folder:Destroy()
end

-- the rig at road distance s, facing back down the road
function WandererService.spawn(s: number)
	if S.rig then
		return S.rig
	end
	local sp = JourneyService.state.sp
	local folder = Instance.new("Folder")
	folder.Name = "Wanderer"
	folder.Parent = Workspace
	local camels = {}
	for i, side in { -2.6, 2.6 } do
		local p, d = Journey.at(sp, s, Wanderer.LANE + side)
		local y = groundY(p, { folder }) or 0
		local at = Vector3.new(p.X, y + 3, p.Z)
		local st = CamelService.spawn("Pack", CFrame.lookAt(at, at - d), nil, { ambient = {}, name = "Zahir's camel" })
		st.model:SetAttribute("Wanderer", true)
		camels[i] = st
	end
	local cart = Cart.build()
	cart.Parent = folder
	local main = cart.PrimaryPart :: BasePart
	local parts, offsets, axle = {}, {}, {}
	for _, p in cart:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			table.insert(offsets, p.CFrame)
		end
	end
	for _, name in { "WheelL", "WheelR" } do
		local w = cart:FindFirstChild(name) :: Model?
		if w then
			for _, p in w:GetDescendants() do
				if p:IsA("BasePart") then
					axle[p] = w.WorldPivot
				end
			end
		end
	end
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 190, 110)
	light.Range = 16
	light.Brightness = 1.4
	light.Parent = cart:FindFirstChild("LanternFlame")
	local ropes = {}
	for i = 1, 2 do
		local r = Instance.new("Part")
		r.Name = "Trace" .. i
		r.Anchored = true
		r.CanCollide = false
		r.CanQuery = false
		r.CanTouch = false
		r.Color = Color3.fromRGB(206, 176, 120)
		r.Material = Enum.Material.SmoothPlastic
		r.Size = Vector3.new(0.16, 0.16, 4)
		r.Parent = cart
		ropes[i] = r
	end
	local dummy = Instance.new("Part")
	dummy.Anchored = true
	dummy.CFrame = CFrame.new(Journey.at(sp, s, Wanderer.LANE))
	local npc = ShopService.buildMerchant(dummy, Wanderer.LOOK)
	dummy:Destroy()
	if not npc then
		for _, st in camels do
			CamelService.despawn(st.model)
		end
		folder:Destroy()
		return nil
	end
	npc.Name = "Zahir"
	npc:SetAttribute("Wanderer", true)
	npc.Parent = folder
	nameTag(npc)
	local rig = {
		folder = folder,
		cart = cart,
		parts = parts,
		offsets = offsets,
		axle = axle,
		ropes = ropes,
		camels = camels,
		npc = npc,
		seat = (main:FindFirstChild("DriverSeat") :: Attachment).CFrame,
		step = (main:FindFirstChild("StepDown") :: Attachment).CFrame,
		poleTip = (main:FindFirstChild("PoleTip") :: Attachment).CFrame,
		spin = 0,
		rolled = 0,
		s = s,
		mode = "travel",
		quiet = 0,
		tracks = {},
	}
	rig.seat = main.CFrame * rig.seat
	rig.step = main.CFrame * rig.step
	rig.poleTip = main.CFrame * rig.poleTip
	local first = Journey.at(sp, s, Wanderer.LANE)
	local _, d = Journey.pointAt(sp, s)
	local y = groundY(first, { folder }) or 0
	rig.last = CFrame.lookAt(Vector3.new(first.X, y, first.Z), Vector3.new(first.X, y, first.Z) - d) * CFrame.new(0, 0, math.abs(Cart.POLE_Z))
	for _, key in { "sit", "walk", "jump", "wave", "idle" } do
		rig.tracks[key] = track(npc, key, key ~= "jump" and key ~= "wave")
	end
	rig.prompt = TradeService.register(npc, "Wanderer", { noIdle = true })
	rig.prompt.Enabled = false
	rig.loop = sound(main, Sounds.CART, 0.55, true, 90)
	rig.chime = sound(main, Sounds.CHIME, 0.9, false, 260)
	rig.loop.Playing = true
	S.rig = rig
	placeCart(rig, rig.last, 1)
	local root = npc:FindFirstChild("HumanoidRootPart") :: BasePart
	root.CFrame = seatCF(rig)
	play(rig, "sit")
	drive(rig, s, Wanderer.SPEED)
	if RoadService and RoadService.notify then
		RoadService.notify(nil, "announce", "A WANDERING MERCHANT", '<font color="#50DCC8">Zahir\'s cart</font> is coming down the road')
	end
	return rig
end

function WandererService.step(dt: number)
	local rig = S.rig
	if not rig then
		local sp = JourneyService.state.sp
		if S.km and not S.done and sp and JourneyService.state.progress >= S.km * Journey.KM - Wanderer.AHEAD then
			WandererService.spawn(math.min(S.km * Journey.KM, JourneyService.state.length - 300))
		end
		return
	end
	for _, st in rig.camels do
		if not st.model.Parent then
			WandererService.despawn()
			return
		end
	end
	local cf = cartFrame(rig)
	if cf then
		placeCart(rig, cf, dt)
	end
	local root = rig.npc:FindFirstChild("HumanoidRootPart") :: BasePart
	if rig.mode == "travel" then
		root.CFrame = seatCF(rig)
		local _, d = nearest(rig.last.Position)
		if d < Wanderer.STOP then
			holdStill(rig)
			rig.mode = "stopping"
			rig.stopT = 0
		else
			rig.s = math.max(0, rig.s - Wanderer.SPEED * dt)
			drive(rig, rig.s - 14, Wanderer.SPEED)
			if S.met and d > Wanderer.GONE or rig.s <= 0 then
				WandererService.despawn()
			end
		end
	elseif rig.mode == "stopping" then
		root.CFrame = seatCF(rig)
		rig.stopT += dt
		local a = rig.camels[1].model:FindFirstChild("Root") :: BasePart?
		local slow = a == nil or flat(a.AssemblyLinearVelocity).Magnitude < 1.2
		if slow or rig.stopT > 3 then
			rig.mode = "climbing"
			task.spawn(climbDown, rig)
		end
	elseif rig.mode == "open" then
		local _, d = nearest(root.Position)
		if d > Wanderer.LEAVE then
			rig.quiet += dt
			if rig.quiet > Wanderer.WAIT then
				local lead = rig.camels[1].model:FindFirstChild("Root") :: BasePart?
				rig.s = Journey.project(JourneyService.state.sp, if lead then lead.Position else rig.last.Position)
				task.spawn(climbUp, rig)
			end
		else
			rig.quiet = 0
			if not (rig.tracks.wave and rig.tracks.wave.IsPlaying) then
				faceNearest(rig)
			end
		end
	end
end

function WandererService.start()
	if not Config.isJourney() then
		return
	end
	JourneyService = require(script.Parent.JourneyService)
	CamelService = require(script.Parent.CamelService)
	ShopService = require(script.Parent.ShopService)
	TradeService = require(script.Parent.TradeService)
	RoadService = require(script.Parent.RoadService)
	local seed = Workspace:GetAttribute("JourneySeed") or 1
	local rng = Random.new(seed + 707)
	S.km = Wanderer.roll(rng:NextNumber(), rng:NextNumber())
	if Workspace:GetAttribute("ForceWanderer") then
		S.km = Wanderer.KM[1]
	end
	Workspace:SetAttribute("WandererKm", S.km or -1)
	RunService.Heartbeat:Connect(function(dt)
		if not JourneyService.state.sp then
			return
		end
		local ok, err = pcall(WandererService.step, dt)
		if not ok then
			warn("[Kervan] wanderer: " .. tostring(err))
		end
	end)
end

return WandererService
