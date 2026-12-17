--!strict
-- Where a held weapon will land. While a club, scimitar or flintlock is in hand a small dot shows the aim: under the
-- mouse on a PC, a little above the middle of the screen on a phone or pad. An enemy near the reticle (and in range)
-- is locked: the reticle slides onto it, turns red and the enemy gets a thin outline, so the blow goes there.
-- Melee also locks the closest enemy right in front of you even off the reticle. With the flintlock in hand the
-- character keeps facing the aim; a blade turns you at the moment of the swing. A hit flashes an X on the reticle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Enemies = require(Shared.Enemies)

local AimController = {}

AimController.ASSIST_PX = { touch = 0.2, mouse = 0.07 } -- lock radius, a share of the screen height
AimController.TOUCH_Y = 0.42 -- the phone reticle sits this far down the screen

local player = Players.LocalPlayer
local held: string? = nil
local gui: ScreenGui? = nil
local ret: Frame? = nil
local ticks: { Frame } = {}
local mark: Frame? = nil
local ring: Frame? = nil
local outline: Highlight? = nil
local locked: Model? = nil
local aimPoint: Vector3? = nil
local screenPos = Vector2.new(0, 0)
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local RED = Color3.fromRGB(255, 72, 60)
local WHITE = Color3.fromRGB(255, 255, 255)

local function touchAim(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

local function rootOf(m: Model): BasePart?
	return (m:FindFirstChild("UpperTorso") or m:FindFirstChild("Torso") or m.PrimaryPart) :: BasePart?
end

local function alive(m: Model): boolean
	local h = m:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0 and m.Parent ~= nil
end

local function enemies(): { Model }
	local out = {}
	local f = Workspace:FindFirstChild("Enemies")
	if f then
		for _, m in f:GetChildren() do
			if m:IsA("Model") and alive(m) then
				table.insert(out, m)
			end
		end
	end
	return out
end

function AimController.range(id: string?): number
	local w = id and Enemies.WEAPONS[id]
	if not w then
		return 0
	end
	return if w.kind == "shot" then w.reach else w.reach + 2
end

-- the enemy the blow should go to: nearest to the reticle on screen within the lock radius and in range, else (melee)
-- the closest one right in front of you
function AimController.pick(cam: Camera, at: Vector2, me: BasePart, id: string): Model?
	local range = AimController.range(id)
	local w = Enemies.WEAPONS[id]
	local radius = cam.ViewportSize.Y * (if touchAim() then AimController.ASSIST_PX.touch else AimController.ASSIST_PX.mouse)
	local best, bestS = nil, math.huge
	local near, nearD = nil, math.huge
	for _, m in enemies() do
		local r = rootOf(m)
		if r then
			local v = r.Position - me.Position
			local flatD = Vector3.new(v.X, 0, v.Z).Magnitude
			if flatD <= range then
				local p, onScreen = cam:WorldToViewportPoint(r.Position)
				if onScreen then
					local s = (Vector2.new(p.X, p.Y) - at).Magnitude
					if s <= radius and s < bestS then
						best, bestS = m, s
					end
				end
				if w.kind == "melee" and flatD < nearD then
					local f = me.CFrame.LookVector
					local dir = Vector3.new(v.X, 0, v.Z)
					if flatD < 2 or dir.Unit:Dot(Vector3.new(f.X, 0, f.Z).Unit) > 0.2 then
						near, nearD = m, flatD
					end
				end
			end
		end
	end
	return best or near
end

local function build()
	local g = Instance.new("ScreenGui")
	g.Name = "KervanAim"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 4
	g.Enabled = false
	g.Parent = player:WaitForChild("PlayerGui")
	local f = Instance.new("Frame")
	f.Name = "Reticle"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(20, 20)
	f.BackgroundTransparency = 1
	f.Parent = g
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(6, 6)
	dot.BackgroundColor3 = WHITE
	dot.BorderSizePixel = 0
	dot.Parent = f
	Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
	local s = Instance.new("UIStroke")
	s.Thickness = 1
	s.Color = Color3.new(0, 0, 0)
	s.Transparency = 0.4
	s.Parent = dot
	for i, d in {} :: { Vector2 } do
		local t = Instance.new("Frame")
		t.Name = "Tick" .. i
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Size = if d.X == 0 then UDim2.fromOffset(3, 9) else UDim2.fromOffset(9, 3)
		t.Position = UDim2.new(0.5, d.X * 12, 0.5, d.Y * 12)
		t.BackgroundColor3 = WHITE
		t.BorderSizePixel = 0
		t.Parent = f
		local ts = Instance.new("UIStroke")
		ts.Thickness = 1
		ts.Color = Color3.new(0, 0, 0)
		ts.Transparency = 0.4
		ts.Parent = t
		table.insert(ticks, t)
	end
	local n = Instance.new("TextLabel")
	n.Name = "Rounds"
	n.AnchorPoint = Vector2.new(0, 0.5)
	n.Position = UDim2.new(0.5, 12, 0.5, 0)
	n.Size = UDim2.fromOffset(40, 18)
	n.BackgroundTransparency = 1
	n.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)
	n.TextSize = 15
	n.TextXAlignment = Enum.TextXAlignment.Left
	n.TextColor3 = WHITE
	n.TextStrokeTransparency = 0.4
	n.Visible = false
	n.Parent = f
	local c = Instance.new("Frame")
	c.Name = "Reload"
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Position = UDim2.fromScale(0.5, 0.5)
	c.Size = UDim2.fromOffset(16, 16)
	c.BackgroundTransparency = 1
	c.Visible = false
	c.Parent = f
	Instance.new("UICorner", c).CornerRadius = UDim.new(1, 0)
	local cs = Instance.new("UIStroke")
	cs.Thickness = 2
	cs.Color = WHITE
	cs.Transparency = 0.3
	cs.Parent = c
	local x = Instance.new("Frame")
	x.Name = "HitMark"
	x.AnchorPoint = Vector2.new(0.5, 0.5)
	x.Position = UDim2.fromScale(0.5, 0.5)
	x.Size = UDim2.fromOffset(14, 14)
	x.BackgroundTransparency = 1
	x.Visible = false
	x.Parent = f
	for _, a in { 45, -45 } do
		local b = Instance.new("Frame")
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromScale(0.5, 0.5)
		b.Size = UDim2.fromOffset(13, 2)
		b.Rotation = a
		b.BackgroundColor3 = RED
		b.BorderSizePixel = 0
		b.Parent = x
	end
	local h = Instance.new("Highlight")
	h.Name = "KervanAimLock"
	h.FillTransparency = 1
	h.OutlineColor = RED
	h.OutlineTransparency = 0.25
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Enabled = false
	h.Parent = g
	gui, ret, ring, mark, outline = g, f, c, x, h
end

-- what the player now has in hand (CargoController tells every frame)
function AimController.set(id: string?)
	local w = id and Enemies.WEAPONS[id]
	local was = held
	held = if w then id else nil
	if was == held then
		return
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.AutoRotate = not (held and Enemies.WEAPONS[held].kind == "shot")
	end
	if not held then
		locked = nil
		UserInputService.MouseIconEnabled = true
	end
end

-- the point and enemy the next blow goes to
function AimController.aim(): (Vector3?, Model?)
	return aimPoint, locked
end

function AimController.hit()
	local x = mark
	if not x then
		return
	end
	x.Visible = true
	x.Size = UDim2.fromOffset(40, 40)
	TweenService:Create(x, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(26, 26) }):Play()
	task.delay(0.22, function()
		if x then
			x.Visible = false
		end
	end)
end

-- 0..1 left of the weapon's reload (shown as a ring round the reticle)
function AimController.reload(k: number)
	local c = ring
	if not c then
		return
	end
	c.Visible = k > 0.02
	if c.Visible then
		local s = 22 + 26 * k
		c.Size = UDim2.fromOffset(s, s)
	end
end

local function step()
	local g, f = gui, ret
	if not g or not f then
		return
	end
	local ch = player.Character
	local me = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cam = Workspace.CurrentCamera
	local dead = player:GetAttribute("Dead")
	if not held or not me or not cam or dead then
		g.Enabled = false
		locked, aimPoint = nil, nil
		if outline then
			outline.Enabled = false
		end
		if not UserInputService.MouseIconEnabled then
			UserInputService.MouseIconEnabled = true
		end
		return
	end
	local id = held :: string
	local w = Enemies.WEAPONS[id]
	local touch = touchAim()
	local at: Vector2
	if touch then
		at = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y * AimController.TOUCH_Y)
	else
		at = UserInputService:GetMouseLocation()
		local inset = game:GetService("GuiService"):GetGuiInset()
		for _, o in player.PlayerGui:GetGuiObjectsAtPosition(at.X - inset.X, at.Y - inset.Y) do
			if o:IsA("GuiButton") and o.Visible and o.Active then
				g.Enabled = false
				UserInputService.MouseIconEnabled = true
				return
			end
		end
		UserInputService.MouseIconEnabled = false
	end
	local target = AimController.pick(cam, at, me, id)
	locked = target
	local tr = target and rootOf(target)
	if tr then
		aimPoint = tr.Position
		local p = cam:WorldToViewportPoint(tr.Position)
		at = Vector2.new(p.X, p.Y)
	else
		local ray = cam:ViewportPointToRay(at.X, at.Y)
		params.FilterDescendantsInstances = { ch :: Instance, Workspace:FindFirstChild("Camels") :: Instance }
		local hit = Workspace:Raycast(ray.Origin, ray.Direction * 400, params)
		aimPoint = if hit then hit.Position else ray.Origin + ray.Direction * 400
	end
	screenPos = if (screenPos - at).Magnitude > 200 then at else screenPos:Lerp(at, 0.45)
	g.Enabled = true
	f.Position = UDim2.fromOffset(screenPos.X, screenPos.Y)
	local color = if target then RED else WHITE
	local dotFrame = f:FindFirstChild("Dot")
	if dotFrame and dotFrame:IsA("Frame") then
		dotFrame.BackgroundColor3 = color
	end
	local roundsLabel = f:FindFirstChild("Rounds")
	if roundsLabel and roundsLabel:IsA("TextLabel") then
		local left = tonumber(player:GetAttribute("Rounds")) or 0
		roundsLabel.Visible = w.kind == "shot"
		roundsLabel.Text = tostring(left)
		roundsLabel.TextColor3 = if left > 0 then WHITE else RED
	end
	local spread = if target then 9 else if w.kind == "shot" then 12 else 14
	for i, t in ticks do
		t.BackgroundColor3 = color
		local d = ({ Vector2.new(0, -1), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(-1, 0) })[i]
		t.Position = UDim2.new(0.5, d.X * spread, 0.5, d.Y * spread)
	end
	local o = outline
	if o then
		o.Adornee = target
		o.Enabled = target ~= nil
	end
	-- the flintlock keeps you turned to the aim (a blade turns you on the swing)
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if w.kind == "shot" and hum and not hum.Sit and aimPoint then
		hum.AutoRotate = false
		local v = (aimPoint :: Vector3) - me.Position
		local flat = Vector3.new(v.X, 0, v.Z)
		if flat.Magnitude > 0.5 then
			local want = CFrame.lookAt(me.Position, me.Position + flat.Unit)
			me.CFrame = me.CFrame:Lerp(want, 0.35)
		end
	end
end

-- turn the body toward a point now (the swing faces where it lands)
function AimController.face(point: Vector3)
	local ch = player.Character
	local me = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not me or (hum and hum.Sit) then
		return
	end
	local v = point - me.Position
	local flat = Vector3.new(v.X, 0, v.Z)
	if flat.Magnitude > 0.3 then
		me.CFrame = CFrame.lookAt(me.Position, me.Position + flat.Unit)
	end
end

function AimController.start()
	build()
	RunService:BindToRenderStep("KervanAim", Enum.RenderPriority.Camera.Value + 1, step)
	player.CharacterAdded:Connect(function()
		held = nil
		locked = nil
	end)
end

return AimController
