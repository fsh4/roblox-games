-- Journey: tells a player which camel is theirs. "YOUR CAMEL" with a bobbing arrow floats over your own riding camel
-- (hidden while you ride it). v9: while you carry something heavy (or just tried to load from too far away) a gold
-- ring lies on the sand around your camel - the place where things load - with a gold line from you to it and
-- "BRING IT HERE" over it. Client-only, journey only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ui"):WaitForChild("Theme"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Cargo = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Cargo"))

local player = Players.LocalPlayer
local CamelGuide = {}

local function label(parent, text, size, y, color)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, 0, size + 6)
	t.Position = UDim2.new(0, 0, 0, y)
	t.FontFace = T.title
	t.Text = text
	t.TextSize = size
	t.TextColor3 = color
	t.TextStrokeColor3 = T.ink
	t.TextStrokeTransparency = 0.1
	t.Parent = parent
	return t
end

local function arrow(parent)
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(0, 30, 0, 30)
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, 44)
	holder.Parent = parent
	local d = Instance.new("Frame")
	d.Size = UDim2.new(0, 20, 0, 20)
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	d.Position = UDim2.new(0.5, 0, 0.3, 0)
	d.Rotation = 45
	d.BackgroundColor3 = T.gold
	d.BorderSizePixel = 0
	d.Parent = holder
	local s = Instance.new("UIStroke")
	s.Color = T.ink
	s.Thickness = 3
	s.Parent = d
	return holder
end

local function board(root, name, top, mine)
	local b = Instance.new("BillboardGui")
	b.Name = name
	b.Adornee = root
	b.Size = if mine then UDim2.new(0, 220, 0, 92) else UDim2.new(0, 200, 0, 56)
	b.StudsOffsetWorldSpace = Vector3.new(0, top, 0)
	b.AlwaysOnTop = mine
	b.MaxDistance = if mine then 400 else 60
	b.LightInfluence = 0
	b.ResetOnSpawn = false
	if mine then
		label(b, "YOUR CAMEL", 30, 0, T.gold)
		local hint = label(b, "BRING IT HERE", 18, 26, T.cream)
		hint.Name = "Bring"
		hint.Visible = false
		b:SetAttribute("Bob", true)
		arrow(b).Name = "Arrow"
	else
		label(b, "PACK CAMEL", 22, 0, T.cream)
		label(b, "follows you", 16, 26, T.cream)
	end
	b.Parent = player:WaitForChild("PlayerGui")
	return b
end

local boards = {}

-- the loading ring and the line to it ------------------------------------------------------------------------
local ring, disc, beam, a0, a1
local function ringParts()
	if ring and ring.Parent then
		return
	end
	local pg = player:WaitForChild("PlayerGui")
	ring = Instance.new("CylinderHandleAdornment")
	ring.Name = "CamelLoadRing"
	ring.Color3 = T.gold
	ring.Transparency = 0.1
	ring.Height = 0.25
	ring.ZIndex = 1
	ring.Parent = pg
	disc = Instance.new("CylinderHandleAdornment")
	disc.Name = "CamelLoadDisc"
	disc.Color3 = T.gold
	disc.Transparency = 0.82
	disc.Height = 0.12
	disc.ZIndex = 0
	disc.Parent = pg
	beam = Instance.new("Beam")
	beam.Name = "CamelLoadLine"
	beam.Color = ColorSequence.new(T.gold)
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.55) })
	beam.Width0, beam.Width1 = 0.45, 0.25
	beam.FaceCamera = true
	beam.LightEmission = 0.6
	beam.Segments = 12
	beam.CurveSize0, beam.CurveSize1 = 2, -2
	beam.Parent = Workspace
end

local function hideRing()
	if ring then
		ring.Adornee, disc.Adornee = nil, nil
		ring.Visible, disc.Visible = false, false
		beam.Enabled = false
	end
end

-- r: ring radius, or nil for none
local function showRing(camel, r, t)
	local root = camel:FindFirstChild("Root")
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not root or not hrp then
		hideRing()
		return
	end
	ringParts()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { camel, ch, Workspace:FindFirstChild("Camels") }
	local hit = Workspace:Raycast(root.Position, Vector3.new(0, -30, 0), params)
	local dy = if hit then hit.Position.Y - root.Position.Y else -4
	local flat = CFrame.new(root.Position) * CFrame.new(0, dy + 0.12, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	local rel = root.CFrame:ToObjectSpace(flat)
	local pulse = 1 + math.sin(t * 4) * 0.04
	ring.Adornee, disc.Adornee = root, root
	ring.CFrame, disc.CFrame = rel, rel
	ring.Radius, ring.InnerRadius = r * pulse, r * pulse - 0.5
	disc.Radius, disc.InnerRadius = r * pulse, 0
	ring.Visible, disc.Visible = true, true
	if not a0 or a0.Parent ~= hrp then
		if a0 then
			a0:Destroy()
		end
		a0 = Instance.new("Attachment")
		a0.Name = "CamelLine"
		a0.Position = Vector3.new(0, -1.5, 0)
		a0.Parent = hrp
	end
	if not a1 or a1.Parent ~= root then
		if a1 then
			a1:Destroy()
		end
		a1 = Instance.new("Attachment")
		a1.Name = "CamelLine"
		a1.Parent = root
	end
	a1.Position = Vector3.new(0, dy + 0.5, 0)
	beam.Attachment0, beam.Attachment1 = a0, a1
	local far = Vector3.new(hrp.Position.X - root.Position.X, 0, hrp.Position.Z - root.Position.Z).Magnitude > r
	beam.Enabled = far
	local within = not far
	ring.Color3 = if within then Color3.fromRGB(143, 209, 138) else T.gold
end

-- why the ring is up: carrying a heavy thing (it loads inside AUTO_LOAD), or a recent "walk to your camel"
local function ringRadius()
	if player:GetAttribute("Carry") and player:GetAttribute("Carry") ~= "" then
		return Cargo.AUTO_LOAD
	end
	local untilT = player:GetAttribute("CamelRingUntil")
	if untilT and os.clock() < untilT then
		return Cargo.REACH
	end
	return nil
end

local function scan()
	local folder = Workspace:FindFirstChild("Camels")
	if not folder then
		return
	end
	for _, m in folder:GetChildren() do
		local root = m:FindFirstChild("Root")
		if root and not boards[m] then
			if m:GetAttribute("OwnerId") == player.UserId then
				boards[m] = board(root, "YourCamelTag", 7.5, true)
			end
		end
	end
	for m, b in boards do
		if not m.Parent then
			b:Destroy()
			boards[m] = nil
		end
	end
end

function CamelGuide.start()
	if not Config.isJourney() then
		return
	end
	local t, scanT = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		scanT -= dt
		if scanT <= 0 then
			scanT = 1
			scan()
		end
		local ringFor = nil
		for m, b in boards do
			if b:GetAttribute("Bob") then
				local riding = m:GetAttribute("RiderId") == player.UserId
				b.Enabled = not riding
				b.StudsOffsetWorldSpace = Vector3.new(0, 7.5 + math.sin(t * 3) * 0.5, 0)
				local r = not riding and ringRadius()
				local bring = b:FindFirstChild("Bring")
				if bring then
					bring.Visible = r ~= nil and r ~= false
				end
				local arr = b:FindFirstChild("Arrow")
				if arr then
					arr.Position = UDim2.new(0.5, 0, 0, if r then 52 else 44)
				end
				if r then
					ringFor = m
					showRing(m, r, t)
				end
			else
				b.Enabled = m:GetAttribute("RiderId") == 0 or m:GetAttribute("RiderId") == nil
			end
		end
		if not ringFor then
			hideRing()
		end
	end)
end

CamelGuide.boards = boards
return CamelGuide
