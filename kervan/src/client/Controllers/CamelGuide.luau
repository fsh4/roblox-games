-- Journey: tells a player which camel is theirs: a camel badge and a "YOUR CAMEL" pill float over your own camel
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

-- v10 marker over your camel: a round badge with the camel icon and a pill under it ("YOUR CAMEL 24 m",
-- or "BRING IT HERE" while the loading ring is up). Fixed pixel size, so it reads the same near and far.
local function board(root, name, top)
	local b = Instance.new("BillboardGui")
	b.Name = name
	b.Adornee = root
	b.Size = UDim2.fromOffset(150, 78)
	b.StudsOffsetWorldSpace = Vector3.new(0, top, 0)
	b.AlwaysOnTop = true
	b.MaxDistance = 600
	b.LightInfluence = 0
	b.ResetOnSpawn = false
	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.AnchorPoint = Vector2.new(0.5, 0)
	badge.Position = UDim2.new(0.5, 0, 0, 0)
	badge.Size = UDim2.fromOffset(42, 42)
	badge.BackgroundColor3 = T.woodBottom
	badge.BackgroundTransparency = 0.1
	badge.Parent = b
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(1, 0)
	bc.Parent = badge
	local bs = Instance.new("UIStroke")
	bs.Name = "Ring"
	bs.Color = T.gold
	bs.Thickness = 3
	bs.Parent = badge
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.52)
	icon.Size = UDim2.fromOffset(32, 32)
	icon.Image = T.IMG.camel
	icon.Parent = badge
	local pill = Instance.new("TextLabel")
	pill.Name = "Tag"
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.new(0.5, 0, 0, 48)
	pill.Size = UDim2.fromOffset(140, 24)
	pill.BackgroundColor3 = T.woodBottom
	pill.BackgroundTransparency = 0.1
	pill.FontFace = T.title
	pill.TextSize = 15
	pill.TextColor3 = T.gold
	pill.Text = "YOUR CAMEL"
	pill.Parent = b
	local pc = Instance.new("UICorner")
	pc.CornerRadius = UDim.new(1, 0)
	pc.Parent = pill
	local ps = Instance.new("UIStroke")
	ps.Color = T.ink
	ps.Thickness = 2
	ps.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ps.Parent = pill
	b:SetAttribute("Bob", true)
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
				boards[m] = board(root, "YourCamelTag", 7.5)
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
				local tag = b:FindFirstChild("Tag")
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				local root = m:FindFirstChild("Root")
				local dist = if hrp and root then (hrp.Position - root.Position).Magnitude else 0
				if tag then
					if r then
						local inside = dist <= r + 1
						local carrying = (player:GetAttribute("Carry") or "") ~= ""
						tag.Text = if not inside then "BRING IT HERE" elseif carrying then "LOADING..." else "IN REACH"
						tag.TextColor3 = if inside then Color3.fromRGB(143, 229, 138) else T.gold
					else
						tag.Text = if dist > 20 then string.format("YOUR CAMEL  %d m", math.floor(dist * 0.28 + 0.5)) else "YOUR CAMEL"
						tag.TextColor3 = T.gold
					end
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
