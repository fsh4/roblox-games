--!strict
-- v27 oasis water on the client: a splash when someone (or a camel) steps into a pond, rings on the water while
-- they wade, the camel's gulps and a glint when it gets its treat, and small birds that come down to the edge to
-- drink by day and fly off when you come close.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Water = require(Shared:WaitForChild("Water"))
local SoundController = require(script.Parent:WaitForChild("SoundController"))
local BirdController = require(script.Parent:WaitForChild("BirdController"))
local Dust = require(script.Parent:WaitForChild("Dust"))

local WaterController = {}

local player = Players.LocalPlayer
local rng = Random.new()
local ponds: { [BasePart]: boolean } = {}
local fx: Folder? = nil

local DROP = "rbxasset://textures/particles/sparkles_main.dds"
local MIST = "rbxasset://textures/particles/smoke_main.dds"
local FOAM = Color3.fromRGB(226, 246, 250)
local BLUE = Color3.fromRGB(150, 220, 236)

local function holder(): Folder
	local f = fx
	if f and f.Parent then
		return f
	end
	local n = Instance.new("Folder")
	n.Name = "WaterFx"
	n.Parent = Workspace
	fx = n
	return n
end

local function add(d: Instance)
	if d:IsA("BasePart") and Water.big(d) then
		ponds[d] = true
	end
end

local function watch(root: Instance)
	for _, d in root:GetDescendants() do
		add(d)
	end
	root.DescendantAdded:Connect(add)
	root.DescendantRemoving:Connect(function(d)
		if d:IsA("BasePart") then
			ponds[d] = nil
		end
	end)
end

-- a ring spreading on the surface
function WaterController.ripple(at: Vector3, size: number)
	local r = Instance.new("Part")
	r.Name = "Ripple"
	r.Shape = Enum.PartType.Cylinder
	r.Anchored = true
	r.CanCollide = false
	r.CanQuery = false
	r.CanTouch = false
	r.CastShadow = false
	r.Material = Enum.Material.SmoothPlastic
	r.Color = FOAM
	r.Transparency = 0.45
	r.Size = Vector3.new(0.04, size, size)
	r.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90))
	r.Parent = holder()
	local t = TweenService:Create(r, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.04, size * 3.4, size * 3.4), Transparency = 1 })
	t:Play()
	task.delay(1.1, function()
		r:Destroy()
	end)
end

-- water thrown up where something stepped in
function WaterController.splash(at: Vector3, size: number)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(at)
	p.Parent = holder()
	local drops = Instance.new("ParticleEmitter")
	drops.Rate = 0
	drops.Texture = DROP
	drops.Color = ColorSequence.new(BLUE, FOAM)
	drops.LightEmission = 0.3
	drops.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22 * size), NumberSequenceKeypoint.new(1, 0.08) })
	drops.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	drops.Lifetime = NumberRange.new(0.5, 0.8)
	drops.Speed = NumberRange.new(9 * size, 15 * size)
	drops.SpreadAngle = Vector2.new(30, 30)
	drops.Acceleration = Vector3.new(0, -55, 0)
	drops.EmissionDirection = Enum.NormalId.Top
	drops.Parent = p
	local mist = Instance.new("ParticleEmitter")
	mist.Rate = 0
	mist.Texture = MIST
	mist.Color = ColorSequence.new(FOAM)
	mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6 * size), NumberSequenceKeypoint.new(1, 2.4 * size) })
	mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	mist.Lifetime = NumberRange.new(0.4, 0.7)
	mist.Speed = NumberRange.new(3, 6)
	mist.SpreadAngle = Vector2.new(80, 80)
	mist.Drag = 5
	mist.EmissionDirection = Enum.NormalId.Top
	mist.Parent = p
	drops:Emit(math.floor(18 * size + 6))
	mist:Emit(math.floor(4 * size + 2))
	WaterController.ripple(at, 1.6 * size)
	task.delay(1.2, function()
		p:Destroy()
	end)
end

local function surface(part: BasePart, pos: Vector3): Vector3
	return Vector3.new(pos.X, Water.top(part) + 0.03, pos.Z)
end

local function flatSpeed(part: BasePart): number
	local v = part.AssemblyLinearVelocity
	return Vector2.new(v.X, v.Z).Magnitude
end

-- someone or something in the water: a splash on the way in, rings and soft sloshing while it moves
type Wader = { pond: BasePart?, nextRing: number }
local waders: { [Instance]: Wader } = {}

local function stepWader(key: Instance, root: BasePart, size: number, now: number, loud: boolean)
	local w: Wader = waders[key] or { pond = nil :: BasePart?, nextRing = 0 }
	waders[key] = w
	local pond = Water.find(ponds, root.Position)
	if pond and not w.pond then
		WaterController.splash(surface(pond, root.Position), size)
		SoundController.playAt(root, "splash", if loud then 0.55 else 0.35, 60, rng:NextNumber(0.9, 1.15))
	end
	w.pond = pond
	if pond and now >= w.nextRing then
		local speed = flatSpeed(root)
		if speed > 2 then
			w.nextRing = now + (if speed > 14 then 0.2 else 0.32)
			WaterController.ripple(surface(pond, root.Position), size)
			if speed > 14 and rng:NextNumber() < 0.5 then
				WaterController.splash(surface(pond, root.Position), size * 0.45)
			end
			if loud and rng:NextNumber() < 0.45 then
				SoundController.playAt(root, "wade", 0.12, 40, rng:NextNumber(1.1, 1.4))
			end
		else
			w.nextRing = now + 1.1
			WaterController.ripple(surface(pond, root.Position), size * 0.6)
		end
	end
end

-- birds that drink at the edge ------------------------------------------------------------------------------------

type Drinker = { bird: any, from: Vector3, spot: Vector3, away: Vector3, t: number, state: string, stay: number, yaw: number, dip: number }
local drinkers: { Drinker } = {}
local nextFlock = 8
local birdParts: { BasePart } = {}
local birdCFrames: { CFrame } = {}

local function daytime(): boolean
	local t = Lighting.ClockTime
	return t > 6.5 and t < 18.3
end

local function nearestPond(p: Vector3, range: number): BasePart?
	local best, bestD = nil, range
	for part in ponds do
		if part.Parent then
			local d = (Vector3.new(part.Position.X, p.Y, part.Position.Z) - p).Magnitude
			if d < bestD then
				best, bestD = part, d
			end
		end
	end
	return best
end

local function flock(me: Vector3)
	local pond = nearestPond(me, 150)
	if not pond or not BirdController.makeBird then
		return
	end
	local roll = function()
		return rng:NextNumber()
	end
	for _ = 1, rng:NextInteger(2, 4) do
		local spot = Water.edge(ponds, pond, roll)
		if spot and (spot - me).Magnitude > 16 then
			local a = rng:NextNumber(0, math.pi * 2)
			local from = spot + Vector3.new(math.cos(a) * 50, rng:NextNumber(22, 32), math.sin(a) * 50)
			local b = rng:NextNumber(0, math.pi * 2)
			local away = spot + Vector3.new(math.cos(b) * 70, rng:NextNumber(30, 45), math.sin(b) * 70)
			local bird = BirdController.makeBird("Sparrow", holder(), rng:NextNumber(1.3, 1.6))
			table.insert(drinkers, {
				bird = bird,
				from = from,
				spot = spot + Vector3.new(0, 0.35, 0),
				away = away,
				t = -rng:NextNumber(0, 1.2),
				state = "in",
				stay = rng:NextNumber(7, 14),
				yaw = rng:NextNumber(0, math.pi * 2),
				dip = rng:NextNumber(0, 2),
			})
		end
	end
end

local function arc(a: Vector3, b: Vector3, k: number): Vector3
	local e = 1 - (1 - k) * (1 - k)
	return a:Lerp(b, e) + Vector3.new(0, math.sin(k * math.pi) * 4, 0)
end

local function stepBirds(dt: number, me: Vector3?)
	table.clear(birdParts)
	table.clear(birdCFrames)
	for i = #drinkers, 1, -1 do
		local d = drinkers[i]
		d.t += dt
		local bird = d.bird
		bird.flap += dt * bird.rate * math.pi * 2
		local cf: CFrame
		local lift = math.sin(bird.flap) * 50
		if d.state == "in" then
			local k = math.clamp(d.t / 3.2, 0, 1)
			local p = arc(d.from, d.spot, k)
			local ahead = arc(d.from, d.spot, math.min(k + 0.05, 1))
			local dir = Vector3.new(ahead.X - p.X, 0, ahead.Z - p.Z)
			cf = if dir.Magnitude > 0.01 then CFrame.lookAt(p, p + dir) else CFrame.new(p) * CFrame.Angles(0, d.yaw, 0)
			if k >= 1 then
				d.state, d.t = "drink", 0
				d.yaw = math.atan2(-(dir.X), -(dir.Z))
			end
		elseif d.state == "drink" then
			-- hop round a little and dip the head to the water
			d.dip -= dt
			local pitch = 0
			if d.dip < 0 then
				pitch = math.sin(math.clamp(-d.dip / 0.7, 0, 1) * math.pi) * 0.7
				if d.dip < -0.7 then
					d.dip = rng:NextNumber(0.6, 1.8)
					if rng:NextNumber() < 0.25 then
						d.yaw += rng:NextNumber(-1, 1)
					end
				end
			end
			cf = CFrame.new(d.spot) * CFrame.Angles(0, d.yaw, 0) * CFrame.Angles(-pitch, 0, 0)
			lift = -70
			local scared = me ~= nil and (me - d.spot).Magnitude < 9
			if d.t > d.stay or scared or not daytime() then
				d.state, d.t = "out", 0
				d.from = d.spot
			end
		else
			local k = math.clamp(d.t / 3, 0, 1)
			local p = d.from:Lerp(d.away, k * k)
			local dir = Vector3.new(d.away.X - d.from.X, 0, d.away.Z - d.from.Z)
			cf = CFrame.lookAt(p, p + (if dir.Magnitude > 0.01 then dir else Vector3.new(0, 0, -1)))
			if k >= 1 then
				bird.model:Destroy()
				table.remove(drinkers, i)
				continue
			end
		end
		BirdController.poseInto(bird, cf, lift, birdParts, birdCFrames)
	end
	if #birdParts > 0 then
		Workspace:BulkMoveTo(birdParts, birdCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- camels: gulps while drinking, a glint for the treat --------------------------------------------------------------

local function watchCamel(model: Model)
	model:GetAttributeChangedSignal("Treat"):Connect(function()
		local root = model:FindFirstChild("Root") :: BasePart?
		if not root then
			return
		end
		local mouth = (root.CFrame * CFrame.new(0, 1, -4)).Position
		Dust.glint(mouth, Color3.fromRGB(170, 232, 255))
		SoundController.playAt(root, "gulp", 0.6, 50, 0.8)
	end)
end

function WaterController.start()
	if Workspace:GetAttribute("Mode") ~= "Journey" then
		return
	end
	task.spawn(function()
		local j = Workspace:WaitForChild("Journey", 60)
		if j then
			watch(j)
		end
		Workspace.ChildAdded:Connect(function(c)
			if c.Name == "Journey" then
				watch(c)
			end
		end)
	end)
	task.spawn(function()
		local camels = Workspace:WaitForChild("Camels", 60)
		if not camels then
			return
		end
		for _, m in camels:GetChildren() do
			if m:IsA("Model") then
				watchCamel(m)
			end
		end
		camels.ChildAdded:Connect(function(m)
			if m:IsA("Model") then
				watchCamel(m)
			end
		end)
	end)
	local acc = 0
	local gulpT = 0
	RunService.Heartbeat:Connect(function(dt)
		local cam = Workspace.CurrentCamera
		local now = os.clock()
		local ch = player.Character
		local me = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if me and hum and hum.Health > 0 and not hum.Sit then
			stepWader(player, me, 1, now, true)
		end
		acc += dt
		if acc >= 0.1 then
			acc = 0
			local eye = cam and cam.CFrame.Position or Vector3.zero
			for _, p in Players:GetPlayers() do
				local r = p ~= player and p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if r and (r.Position - eye).Magnitude < 120 then
					stepWader(p, r, 1, now, false)
				end
			end
			local camels = Workspace:FindFirstChild("Camels")
			if camels then
				gulpT -= 0.1
				for _, m in camels:GetChildren() do
					local r = m:FindFirstChild("Root") :: BasePart?
					if r and (r.Position - eye).Magnitude < 140 then
						stepWader(m, r, 1.8, now, true)
						if gulpT <= 0 and m:GetAttribute("Drinking") and m:GetAttribute("InWater") then
							SoundController.playAt(r, "gulp", 0.3, 40, rng:NextNumber(0.75, 0.9))
							local w = waders[m]
							if w and w.pond then
								WaterController.ripple(surface(w.pond, (r.CFrame * CFrame.new(0, 0, -4)).Position), 0.8)
							end
						end
					end
				end
				if gulpT <= 0 then
					gulpT = 1.4
				end
			end
			for k in waders do
				if typeof(k) == "Instance" and not k.Parent then
					waders[k] = nil
				end
			end
		end
		nextFlock -= dt
		if nextFlock <= 0 then
			nextFlock = rng:NextNumber(20, 45)
			if me and daytime() and #drinkers < 4 then
				flock(me.Position)
			end
		end
		stepBirds(dt, if me then me.Position else nil)
	end)
end

return WaterController
