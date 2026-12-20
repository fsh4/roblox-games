-- tap-to-play things in hand (v39): the darbuka plays a beat pattern on each tap, the whip cracks. The local player
-- hears and sees it at once and tells the server; the server tells everyone else, who play the same here. Every
-- whip in hand on screen gets a lash: a verlet rope from the handle tip that hangs, trails and snaps on a crack.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local Cargo = require(Shared.Cargo)
local Config = require(Shared.Config)
local SoundController = require(script.Parent.SoundController)
local PoseController = require(script.Parent.PoseController)
local HudController = require(script.Parent.HudController)

local PlayController = {}

local player = Players.LocalPlayer
local remotes
local last, beatAt, beatI = 0, 0, 0

local SEGMENTS = 12
local SEG_LEN = 0.38
local RANGE = 140
local GRAVITY = Vector3.new(0, -60, 0)
local LASH_COLOR = Color3.fromRGB(96, 58, 32)
local POPPER = Color3.fromRGB(214, 196, 150)
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local PUFF = "rbxasset://textures/particles/smoke_main.dds"

local folder: Folder
local lashes = setmetatable({}, { __mode = "k" }) -- handle model -> lash
local fxParams = RaycastParams.new()
fxParams.FilterType = Enum.RaycastFilterType.Exclude

local function emitter(parent: Instance, texture: string, color: Color3, size: number, speed: number, life: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.6
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.7, life)
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(50, 50)
	e.Acceleration = Vector3.new(0, 2, 0)
	e.Rate = 0
	e.Parent = parent
	return e
end

local function burst(at: Vector3, texture: string, color: Color3, n: number, size: number, speed: number, life: number)
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	a.Parent = Workspace.Terrain
	local e = emitter(a, texture, color, size, speed, life)
	e:Emit(n)
	task.delay(life + 0.2, function()
		a:Destroy()
	end)
end

local function newLash(handle: Model)
	local parts, pos, prev = {}, {}, {}
	local tip = handle:FindFirstChild("Tip") :: BasePart?
	local start = if tip then tip.Position else handle:GetPivot().Position
	for i = 1, SEGMENTS do
		local p = Instance.new("Part")
		p.Name = "Lash"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = if i == SEGMENTS then POPPER else LASH_COLOR:Lerp(Color3.new(0, 0, 0), (i % 2) * 0.12)
		local w = 0.13 - 0.08 * (i / SEGMENTS)
		p.Size = Vector3.new(w, w, SEG_LEN)
		p.Parent = folder
		parts[i] = p
	end
	for i = 0, SEGMENTS do
		pos[i] = start - Vector3.new(0, i * SEG_LEN, 0)
		prev[i] = pos[i]
	end
	local l = { parts = parts, pos = pos, prev = prev, tip = tip, handle = handle }
	lashes[handle] = l
	return l
end

local function dropLash(handle)
	local l = lashes[handle]
	if l then
		for _, p in l.parts do
			p:Destroy()
		end
		lashes[handle] = nil
	end
end

local function groundY(at: Vector3, skip: Instance): number
	fxParams.FilterDescendantsInstances = { skip, folder }
	local hit = Workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), fxParams)
	return if hit then hit.Position.Y + 0.06 else -math.huge
end

local function stepLash(l, dt: number)
	local tip = l.tip
	if not tip or not tip.Parent then
		-- the handle can arrive before its tip does: look again every frame until it is there
		tip = l.handle:FindFirstChild("Tip") :: BasePart?
		l.tip = tip
		l.ready = false
		if not tip then
			return
		end
	end
	local pos, prev = l.pos, l.prev
	if not l.ready then
		l.ready = true
		for i = 0, SEGMENTS do
			pos[i] = tip.Position - Vector3.new(0, i * SEG_LEN, 0)
			prev[i] = pos[i]
		end
	end
	pos[0] = tip.Position
	local g = l.ground or -math.huge
	local damp = if l.snapT and os.clock() - l.snapT < 0.5 then 0.995 else 0.965
	for i = 1, SEGMENTS do
		local v = (pos[i] - prev[i]) * damp
		prev[i] = pos[i]
		pos[i] = pos[i] + v + GRAVITY * dt * dt
		if pos[i].Y < g then
			pos[i] = Vector3.new(pos[i].X, g, pos[i].Z)
			prev[i] = prev[i]:Lerp(pos[i], 0.5)
		end
	end
	for _ = 1, 6 do
		pos[0] = tip.Position
		for i = 1, SEGMENTS do
			local a, b = pos[i - 1], pos[i]
			local d = b - a
			local len = d.Magnitude
			if len > 1e-4 then
				local fix = d * ((len - SEG_LEN) / len)
				if i == 1 then
					pos[i] = b - fix
				else
					pos[i - 1] = a + fix * 0.5
					pos[i] = b - fix * 0.5
				end
			end
		end
	end
	local cfs, list = table.create(SEGMENTS), table.create(SEGMENTS)
	for i = 1, SEGMENTS do
		local a, b = pos[i - 1], pos[i]
		local mid = (a + b) / 2
		cfs[i] = if (b - a).Magnitude > 1e-3 then CFrame.lookAt(mid, b) else CFrame.new(mid)
		list[i] = l.parts[i]
	end
	Workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- the crack: the lash is thrown along where the player faces, the tip last and fastest
local function snap(l, root: BasePart)
	l.snapT = os.clock()
	local fwd = root.CFrame.LookVector
	task.delay(0.16, function()
		if not l.tip or not l.tip.Parent then
			return
		end
		for i = 1, SEGMENTS do
			local k = i / SEGMENTS
			local v = (fwd * 34 + Vector3.new(0, 26 - 40 * k, 0)) * (0.4 + k)
			l.prev[i] = l.pos[i] - v * (1 / 60)
		end
	end)
end

function PlayController.show(p: Player, id: string, beat: string)
	local ch = p.Character
	local held = ch and ch:FindFirstChild("Held_" .. id) :: Model?
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not ch or not held or not root then
		return
	end
	PoseController.hit(ch, beat)
	if id == "Darbuka" then
		local head = (held:FindFirstChild("Head") or held.PrimaryPart) :: BasePart?
		if head then
			SoundController.playAt(head, beat, if beat == "doum" then 1 else 0.85, 90, if beat == "tek" then 1.02 else 1)
			burst(head.Position + head.CFrame.UpVector * 0.2, SPARK, Color3.fromRGB(255, 214, 120), if beat == "doum" then 6 else 3, 0.35, 5, 0.6)
		end
	elseif id == "CactusTap" then
		task.delay(0.35, function()
			local at = root.Position + root.CFrame.LookVector * 2.4
			SoundController.playAt(root, "splash", 0.5, 50, 1.3)
			burst(at, PUFF, Color3.fromRGB(150, 205, 235), 12, 0.6, 5, 0.6)
			burst(at + Vector3.new(0, 1, 0), SPARK, Color3.fromRGB(200, 235, 255), 5, 0.3, 4, 0.5)
		end)
	elseif id == "Shovel" then
		task.delay(0.3, function()
			local at = root.Position + root.CFrame.LookVector * 2.6 - Vector3.new(0, 2.6, 0)
			SoundController.playAt(root, "sandstep", 1, 60, 0.8)
			burst(at, PUFF, Color3.fromRGB(226, 196, 140), 10, 1.2, 7, 0.7)
		end)
	else
		local l = lashes[held] or newLash(held)
		snap(l, root)
		task.delay(0.28, function()
			local tipPos = l.pos[SEGMENTS]
			if not tipPos or not l.parts[SEGMENTS] then
				return
			end
			SoundController.playAt(l.parts[SEGMENTS], "crack", 1, 110)
			burst(tipPos, PUFF, Color3.fromRGB(236, 214, 170), 8, 0.9, 6, 0.5)
			burst(tipPos, SPARK, Color3.fromRGB(255, 240, 200), 4, 0.25, 9, 0.25)
		end)
	end
end

-- things that only open on this screen when tapped (the map): id -> function, set by their controllers
PlayController.opens = {} :: { [string]: () -> () }

-- the local player taps: play now, tell the server
function PlayController.play(id: string): boolean
	local rule = Cargo.PLAY[id]
	local now = os.clock()
	if not rule or now - last < rule.gap then
		return rule ~= nil
	end
	last = now
	if rule.client then
		local open = PlayController.opens[id]
		if open then
			open()
		end
		return true
	end
	local beat = if id == "Shovel" then "dig" elseif id == "CactusTap" then "tap" else "crack"
	if id == "CactusTap" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local j = Workspace:FindFirstChild("Journey")
		if not root or not Cargo.cactusNear(j and j:FindFirstChild("Sites"), root.Position) then
			remotes.Cargo:FireServer("play", beat)
			return true
		end
	end
	if id == "Darbuka" then
		if now - beatAt > Cargo.BEAT_RESET then
			beatI = 0
		end
		beatI = beatI % #Cargo.BEATS + 1
		beat = Cargo.BEATS[beatI]
		beatAt = now
	end
	PlayController.show(player, id, beat)
	remotes.Cargo:FireServer("play", beat)
	return true
end

-- the hourglass anywhere on you: how long until night (19:00) or dawn (5:30); an hour of the road's clock is 20 s
local SECONDS_PER_HOUR = 20
local clockAcc = 0
local function hourglass(dt: number)
	clockAcc += dt
	if clockAcc < 0.25 then
		return
	end
	clockAcc = 0
	local refs = HudController.refs
	local pill = refs and refs.clock
	if not pill then
		return
	end
	local mine = string.find(player:GetAttribute("Bag") or "", "Hourglass", 1, true) ~= nil or string.find(player:GetAttribute("Carry") or "", "Hourglass", 1, true) ~= nil
	pill.Visible = mine
	if not mine then
		return
	end
	local h = game:GetService("Lighting").ClockTime
	local night = h >= 19 or h < 5.5
	local left = (if night then (5.5 - h) % 24 else 19 - h) * SECONDS_PER_HOUR
	refs.clockWord.Text = if night then "DAWN IN" else "NIGHT IN"
	refs.clockText.Text = string.format("%d:%02d", math.floor(left / 60), math.floor(left % 60))
	refs.clockIcon.ImageColor3 = if night then Color3.fromRGB(255, 210, 120) else Color3.fromRGB(190, 204, 250)
end

local function step(dt: number)
	hourglass(dt)
	local cam = Workspace.CurrentCamera
	local seen = {}
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local held = ch and ch:FindFirstChild("Held_Whip") :: Model?
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if held and root and (root.Position - cam.CFrame.Position).Magnitude < RANGE then
			seen[held] = true
			local l = lashes[held] or newLash(held)
			l.ground = groundY(root.Position, ch :: Instance)
			stepLash(l, math.min(dt, 1 / 30))
		end
	end
	for handle in lashes do
		if not seen[handle] then
			dropLash(handle)
		end
	end
end

function PlayController.start()
	if not Config.isJourney() then
		return
	end
	remotes = Net.client()
	folder = Instance.new("Folder")
	folder.Name = "Lashes"
	folder.Parent = Workspace
	remotes.Cargo.OnClientEvent:Connect(function(kind: string, who: any, id: any, beat: any)
		if kind == "play" and typeof(who) == "Instance" and who:IsA("Player") and type(id) == "string" and type(beat) == "string" then
			PlayController.show(who, id, beat)
		end
	end)
	RunService.PreRender:Connect(step)
end

return PlayController
