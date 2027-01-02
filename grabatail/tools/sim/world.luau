local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Engine = require("./engine")
local Instance, CFrame, Vector3, Color3 = Engine.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3

local World = { Clients = {}, Engine = Engine }
local game
local meshes = {}

function World.load(path, view, touch)
	local size = require("@lune/process").env.VIEW
	if size and not touch then
		local wide, high = string.match(size, "(%d+)x(%d+)")
		view = { tonumber(wide), tonumber(high) }
	end
	game = roblox.deserializePlace(fs.readFile(path))
	Engine.game = game
	local shell = game:GetService("GuiService")
	shell.TouchControlsEnabled, shell.ReducedMotionEnabled = true, false
	local workspace = game:GetService("Workspace")
	local camera = workspace:FindFirstChild("Camera")
	if not camera then
		camera = Instance.new("Camera")
		camera.Name = "Camera"
		camera.Parent = workspace
	end
	camera.CFrame = CFrame.new(0, 12, 74)
	camera.FieldOfView = 70
	camera.ViewportSize = roblox.Vector2.new(view and view[1] or 1280, view and view[2] or 720)
	Engine.Wide, Engine.High = view and view[1] or 1280, view and view[2] or 720
	game.JobId, game.PlaceId = "job-1", 17581720949
	local input = game:GetService("UserInputService")
	input.TouchEnabled, input.KeyboardEnabled, input.MouseEnabled, input.GamepadEnabled = touch == true, not touch, not touch, false
	World.game = game
	Engine.Physics = World.physics
	for _, folder in game:GetService("ReplicatedStorage").Models:GetChildren() do
		for _, part in folder:GetChildren() do
			if part.ClassName == "MeshPart" then
				meshes[part.MeshId] = { folder.Name, part.Name }
			end
		end
	end
	local assets = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Assets
	local list = {}
	if fs.isDir("assets/images") then
		for _, name in fs.readDir("assets/images") do
			local key = string.match(name, "^(.+)%.png$")
			if key then
				table.insert(list, `["{key}"] = "file:{key}"`)
			end
		end
	end
	assets.Source = "return { Images = {" .. table.concat(list, ",") .. "}, Sounds = setmetatable({}, { __index = function(_, k) return k end }) }"
	return game
end

local files: { [string]: string } = {}
for name, id in string.gmatch(string.split(fs.readFile("src/client/Assets.luau"), "Sounds")[1], '(%w+) = "(rbxassetid://%d+)"') do
	files[id] = "file:" .. name
end
local function fileOf(image: string): string
	return files[image] or image
end

local function part(parent, name, size, cf, color)
	local item = Instance.new("Part")
	item.Name = name
	item.Size = size
	item.CFrame = cf
	item.Color = color
	item.Parent = parent
	return item
end
local function motor(parent, name, a, b, c0, c1)
	local item = Instance.new("Motor6D")
	item.Name = name
	item.Part0, item.Part1, item.C0, item.C1 = a, b, c0, c1
	item.Parent = parent
end

local looks = {
	{ "f3c79a", "2f8fe8", "2b4c7e", "7a3f1c" },
	{ "c58c5a", "ff5e6c", "40394a", "1b1a22" },
	{ "ffd9b3", "7fd84f", "8a5a36", "ffc93c" },
	{ "8d5a3a", "9a63f2", "2b2a33", "40222b" },
}
local made = 0

function Engine.Body()
	made += 1
	local look = looks[(made - 1) % #looks + 1]
	local skin, shirt, pants, hair = Color3.fromHex(look[1]), Color3.fromHex(look[2]), Color3.fromHex(look[3]), Color3.fromHex(look[4])
	local model = Instance.new("Model")
	model.Name = "Body"
	local at = CFrame.new(0, 3, 0)
	local root = part(model, "HumanoidRootPart", Vector3.new(2, 2, 1), at, skin)
	root.Transparency = 1
	model.PrimaryPart = root
	local humanoid = Instance.new("Humanoid")
	humanoid.Health = 100
	humanoid.MaxHealth = 100
	humanoid.PlatformStand = false
	humanoid.MoveDirection = Vector3.zero
	humanoid.RigType = roblox.Enum.HumanoidRigType.R15
	humanoid.Sit = false
	Instance.new("Animator").Parent = humanoid
	local made = { HumanoidRootPart = root }
	for _, r in {
		{ "LowerTorso", 1.98, 0.4, 0.98, pants, "Root", "HumanoidRootPart", 0, -1, 0, -0.2 },
		{ "UpperTorso", 2, 1.6, 1, shirt, "Waist", "LowerTorso", 0, 0.2, 0, -0.8 },
		{ "Head", 1.2, 1.2, 1.2, skin, "Neck", "UpperTorso", 0, 0.8, 0, -0.586 },
		{ "RightUpperArm", 0.98, 1.1, 0.98, shirt, "RightShoulder", "UpperTorso", 1, 0.563, -0.5, 0.394 },
		{ "RightLowerArm", 0.94, 1.0, 0.94, skin, "RightElbow", "RightUpperArm", 0, -0.334, 0, 0.259 },
		{ "RightHand", 0.9, 0.3, 0.9, skin, "RightWrist", "RightLowerArm", 0, -0.501, 0, 0.125 },
		{ "LeftUpperArm", 0.98, 1.1, 0.98, shirt, "LeftShoulder", "UpperTorso", -1, 0.563, 0.5, 0.394 },
		{ "LeftLowerArm", 0.94, 1.0, 0.94, skin, "LeftElbow", "LeftUpperArm", 0, -0.334, 0, 0.259 },
		{ "LeftHand", 0.9, 0.3, 0.9, skin, "LeftWrist", "LeftLowerArm", 0, -0.501, 0, 0.125 },
		{ "RightUpperLeg", 0.97, 1.2, 0.97, pants, "RightHip", "LowerTorso", 0.5, -0.2, 0, 0.421 },
		{ "RightLowerLeg", 0.93, 1.19, 0.93, pants, "RightKnee", "RightUpperLeg", 0, -0.401, 0, 0.379 },
		{ "RightFoot", 0.95, 0.3, 1, hair, "RightAnkle", "RightLowerLeg", 0, -0.547, 0, 0.102 },
		{ "LeftUpperLeg", 0.97, 1.2, 0.97, pants, "LeftHip", "LowerTorso", -0.5, -0.2, 0, 0.421 },
		{ "LeftLowerLeg", 0.93, 1.19, 0.93, pants, "LeftKnee", "LeftUpperLeg", 0, -0.401, 0, 0.379 },
		{ "LeftFoot", 0.95, 0.3, 1, hair, "LeftAnkle", "LeftLowerLeg", 0, -0.547, 0, 0.102 },
	} do
		local limb = part(model, r[1], Vector3.new(r[2], r[3], r[4]), at, r[5])
		made[r[1]] = limb
		local s = Engine.Shape or Vector3.one
		limb.Size *= s
		motor(limb, r[6], made[r[7]], limb, CFrame.new(Vector3.new(r[8], r[9], 0) * s), CFrame.new(Vector3.new(r[10], r[11], 0) * s))
	end
	local head = made.Head
	local function deco(size, offset, color)
		local item = part(model, "Hair", size, head.CFrame * offset, color)
		Engine.data(item).offset = offset
		Engine.data(item).host = head
	end
	deco(Vector3.new(1.4, 0.45, 1.4), CFrame.new(0, 0.62, 0.02), hair)
	deco(Vector3.new(1.4, 0.9, 0.35), CFrame.new(0, 0.3, 0.58), hair)
	deco(Vector3.new(0.34, 0.9, 0.3), CFrame.new(-0.62, 0.35, -0.55), hair)
	deco(Vector3.new(0.34, 0.7, 0.3), CFrame.new(0.62, 0.4, -0.55), hair)
	deco(Vector3.new(0.16, 0.26, 0.06), CFrame.new(-0.22, 0.02, -0.61), Color3.fromHex("1b1a22"))
	deco(Vector3.new(0.16, 0.26, 0.06), CFrame.new(0.22, 0.02, -0.61), Color3.fromHex("1b1a22"))
	deco(Vector3.new(0.4, 0.09, 0.06), CFrame.new(0, -0.24, -0.61), Color3.fromHex("1b1a22"))
	humanoid.Parent = model
	return model
end

local function flex(model)
	local cache = Engine.data(model)
	if not cache.motors then
		cache.motors = {}
		for _, item in model:GetDescendants() do
			if item.ClassName == "Motor6D" then
				table.insert(cache.motors, item)
			end
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local done = { [root] = true }
	for _ = 1, 6 do
		for _, item in cache.motors do
			local a, b = item.Part0, item.Part1
			if done[a] and not done[b] then
				b.CFrame = a.CFrame * item.C0 * item.Transform * item.C1:Inverse()
				done[b] = true
			end
		end
	end
	for _, item in model:GetDescendants() do
		if item.Name == "Hair" then
			item.CFrame = Engine.data(item).host.CFrame * Engine.data(item).offset
		elseif item.ClassName == "Weld" then
			item.Part1.CFrame = item.Part0.CFrame * item.C0
		end
	end
end

function World.settle()
	for _, player in game:GetService("Players"):GetPlayers() do
		if player.Character and player.Character.Parent then
			flex(player.Character)
		end
	end
end

function World.physics(dt)
	for _, player in game:GetService("Players"):GetPlayers() do
		local model = player.Character
		if model and model.Parent then
			local root = model:FindFirstChild("HumanoidRootPart")
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local info = Engine.data(humanoid)
			if root and not root.Anchored then
				local v = info.v or Vector3.zero
				if info.goal then
					local flat = (info.goal - root.CFrame.Position) * Vector3.new(1, 0, 1)
					if flat.Magnitude < 0.8 then
						info.goal = nil
						v = Vector3.new(0, v.Y, 0)
					else
						local dir = flat.Unit * humanoid.WalkSpeed
						v = Vector3.new(dir.X, v.Y, dir.Z)
						root.CFrame = CFrame.lookAt(root.CFrame.Position, root.CFrame.Position + flat.Unit)
					end
				else
					v = Vector3.new(0, v.Y, 0)
				end
				v += Vector3.new(0, -120 * dt, 0)
				local position = root.CFrame.Position + v * dt
				local floor = World.floor(position) + 3
				if position.Y < floor then
					position = Vector3.new(position.X, floor, position.Z)
					v = Vector3.new(v.X, 0, v.Z)
				end
				root.CFrame = CFrame.new(position) * root.CFrame.Rotation
				info.v = v
				humanoid.MoveDirection = if info.goal then (v * Vector3.new(1, 0, 1)).Unit else Vector3.zero
				root.AssemblyLinearVelocity = v
			end
			flex(model)
		end
	end
end

function World.floor(position)
	local folder = game:GetService("Workspace"):FindFirstChild("Walk")
	local best = -200
	for _, item in folder:GetChildren() do
		local at, size = item.CFrame.Position, item.Size
		if item.Name ~= "Front" and math.abs(position.X - at.X) < size.X / 2 and math.abs(position.Z - at.Z) < size.Z / 2 then
			local top = at.Y + size.Y / 2
			if top < position.Y + 1 and top > best then
				best = top
			end
		end
	end
	return best
end
Engine.Floor = World.floor

function World.boot()
	Engine.Context = { side = "server", key = "server" }
	World.serverContext = Engine.Context
	Engine.in_(World.serverContext, function()
		Engine.run(game:GetService("ServerScriptService").Server.Main)
	end)
end

function World.join(id, name)
	local players = game:GetService("Players")
	local player = Instance.new("Player")
	player.Name = name
	player.DisplayName = name
	player.UserId = id
	Instance.new("PlayerGui").Parent = player
	Instance.new("PlayerScripts").Parent = player
	player.Parent = players
	Engine.Context = World.serverContext
	Engine.signal(players, "PlayerAdded"):Fire(player)
	return player
end

function World.client(player)
	local copy = game:GetService("StarterPlayer").StarterPlayerScripts.Client:Clone()
	copy.Parent = player:FindFirstChildOfClass("PlayerScripts")
	local context = { side = "client", key = "client" .. player.UserId, player = player, folder = copy }
	World.Clients[player] = context
	Engine.in_(context, function()
		Engine.run(copy.Main)
	end)
	return context
end

function World.module(context, path)
	local item = context.folder
	for _, name in string.split(path, ".") do
		item = item[name]
	end
	local before = Engine.Context
	Engine.Context = context
	local value = Engine.require(item)
	Engine.Context = before
	return value
end

function World.within(context, fn)
	local before = Engine.Context
	Engine.Context = context
	local value = fn()
	Engine.Context = before
	return value
end

function World.server(name)
	return World.within(World.serverContext, function()
		return Engine.require(game:GetService("ServerScriptService").Server[name])
	end)
end

function World.leave(player)
	Engine.Context = World.serverContext
	Engine.signal(game:GetService("Players"), "PlayerRemoving"):Fire(player)
	if player.Character then
		player.Character.Parent = nil
	end
	player.Parent = nil
end

World.Trails = {}
World.Watch = false
World.Past = {}
World.Boxes = {}
function World.run(seconds, rate, each)
	local dt = 1 / (rate or 30)
	local stop = Engine.Time + seconds
	while Engine.Time < stop - 1e-6 do
		Engine.step(dt)
		for _, item in World.Boxes do
			local list = World.Past[item] or {}
			World.Past[item] = list
			table.insert(list, { Engine.Time, item.CFrame })
			if #list > 150 then
				table.remove(list, 1)
			end
		end
		for _, item in if World.Watch then (if World.Watch == true then game:GetService("Workspace") else World.Watch):GetDescendants() else {} do
			if (item.Name == "Air" or item.Name == "Low") and item.CFrame.Position.Y > -500 then
				local list = World.Past[item] or {}
				World.Past[item] = list
				table.insert(list, { Engine.Time, item.CFrame })
				if #list > 90 then
					table.remove(list, 1)
				end
			end
			if item.ClassName == "Trail" then
				local list = World.Trails[item] or {}
				World.Trails[item] = list
				local host = item.Attachment0.Parent
				if item.Enabled and host.CFrame.Position.Y > -500 then
					table.insert(list, { Engine.Time, (host.CFrame * item.Attachment0.CFrame).Position, (host.CFrame * item.Attachment1.CFrame).Position })
				end
				while list[1] and Engine.Time - list[1][1] > item.Lifetime do
					table.remove(list, 1)
				end
			end
		end
		if each and each() == false then
			break
		end
	end
end

local function fire(context, kind, input)
	local service = game:GetService("UserInputService")
	for _, item in table.clone(Engine.signal(service, kind).list) do
		if item.ctx == context then
			Engine.in_(context, function()
				item.fn(input, false)
			end)
		end
	end
end

function World.key(context, name, on)
	local code = roblox.Enum.KeyCode[name]
	fire(context, if on then "InputBegan" else "InputEnded", { UserInputType = roblox.Enum.UserInputType.Keyboard, KeyCode = code, Position = Vector3.zero })
	for _, action in Engine.Actions do
		if action.ctx == context and table.find(action.keys, code) then
			Engine.in_(context, function()
				action.fn(action.id, roblox.Enum.UserInputState[if on then "Begin" else "End"], nil)
			end)
		end
	end
end

function World.touch(context, kind, input, x, y)
	input.UserInputType = roblox.Enum.UserInputType.Touch
	input.KeyCode = "Unknown"
	input.Position = Vector3.new(x, y, 0)
	fire(context, kind, input)
end

function World.button(context, path)
	local item = context.player:FindFirstChildOfClass("PlayerGui")
	for _, name in string.split(path, ".") do
		item = item:FindFirstChild(name, true) or error("no button " .. path)
	end
	for _, row in table.clone(Engine.signal(item, "Activated").list) do
		if row.ctx == context then
			Engine.in_(context, row.fn)
		end
	end
end

local function color(c)
	return { c.R, c.G, c.B }
end

local LARGE = require("@lune/process").env.LARGE_TEXT ~= nil
local NOLOCK = require("@lune/process").env.NOLOCK ~= nil
local function dumpGui(item)
	local class = item.ClassName
	if class == "BillboardGui" then
		return nil
	end
	local out = { c = class, n = item.Name }
	local kids = {}
	if item:IsA("GuiObject") then
		if not item.Visible then
			return nil
		end
		local p, s, a = item.Position, item.Size, item.AnchorPoint
		out.p = { p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset }
		out.s = { s.X.Scale, s.X.Offset, s.Y.Scale, s.Y.Offset }
		out.a = { a.X, a.Y }
		out.z = item.ZIndex
		out.r = item.Rotation
		out.o = item.LayoutOrder
		out.b = color(item.BackgroundColor3)
		out.t = item.BackgroundTransparency
		out.clip = item.ClipsDescendants
		out.auto = item.AutomaticSize.Name
	end
	if class == "ScrollingFrame" then
		out.cv = item.CanvasPosition.Y
	end
	if class == "TextLabel" or class == "TextButton" or class == "TextBox" then
		out.x = if class == "TextBox" and item.Text == "" then item.PlaceholderText else item.Text
		out.f = item.TextSize
		if LARGE and not item.TextScaled then
			local k, up = 1, item
			while up and up:IsA("GuiObject") do
				local own = up:FindFirstChildOfClass("UIScale")
				k *= if own then own.Scale else 1
				up = up.Parent
			end
			local limit = item:FindFirstChildOfClass("UITextSizeConstraint")
			out.f = math.min(item.TextSize * k + 13, if limit and not NOLOCK then limit.MaxTextSize else 1000) / k
		end
		out.tc = color(item.TextColor3)
		out.tt = item.TextTransparency
		out.xa = item.TextXAlignment.Name
		out.ya = item.TextYAlignment.Name
		out.w = item.TextWrapped
		out.sc = item.TextScaled
		local ok, font = pcall(function()
			return string.match(item.FontFace.Family, "families/(%a+)") .. item.FontFace.Weight.Name
		end)
		out.font = if ok then font else ""
		out.rich = item.RichText or nil
	elseif class == "ImageLabel" or class == "ImageButton" then
		local o, z = item.ImageRectOffset, item.ImageRectSize
		out.img = fileOf(item.Image)
		out.flip = z.X < 0
		out.rect = { math.min(o.X, o.X + z.X), o.Y, math.abs(z.X), z.Y }
		out.ic = color(item.ImageColor3)
		out.it = item.ImageTransparency
		out.tile = if item.ScaleType.Name == "Tile" then { item.TileSize.X.Offset, item.TileSize.Y.Offset } else nil
		out.fit2 = item.ScaleType.Name == "Fit" or nil
	elseif class == "UIStroke" then
		if item.Enabled == false then
			return nil
		end
		out.th, out.k, out.t, out.m = item.Thickness, color(item.Color), item.Transparency, item.ApplyStrokeMode.Name
		pcall(function()
			out.fit = item.StrokeSizingMode.Name == "ScaledSize"
		end)
	elseif class == "UIGradient" then
		local colors, clear = {}, {}
		for _, key in item.Color.Keypoints do
			table.insert(colors, { key.Time, color(key.Value) })
		end
		for _, key in item.Transparency.Keypoints do
			table.insert(clear, { key.Time, key.Value })
		end
		out.gc, out.gt, out.gr = colors, clear, item.Rotation
	elseif class == "UICorner" then
		out.rad = { item.CornerRadius.Scale, item.CornerRadius.Offset }
	elseif class == "UIScale" then
		out.scale = item.Scale
	elseif class == "UIGridLayout" then
		out.cell = { item.CellSize.X.Offset, item.CellSize.Y.Offset }
		out.gap = { item.CellPadding.X.Offset, item.CellPadding.Y.Offset }
		out.ha = item.HorizontalAlignment.Name
	elseif class == "UIListLayout" then
		out.dir = item.FillDirection.Name
		out.gap = { item.Padding.Offset, item.Padding.Offset }
		out.ha, out.va = item.HorizontalAlignment.Name, item.VerticalAlignment.Name
	elseif class == "UIPadding" then
		out.pad = { item.PaddingLeft.Offset, item.PaddingTop.Offset, item.PaddingRight.Offset, item.PaddingBottom.Offset }
	elseif class == "ScreenGui" then
		out.order = item.DisplayOrder
	end
	for _, child in item:GetChildren() do
		local dumped = dumpGui(child)
		if dumped then
			table.insert(kids, dumped)
		end
	end
	if item.Name == "TailsBar" then
		local function box(name, x, w, clear, list)
			return { c = "Frame", n = name, p = { 0, x, 0, 12 }, s = w, a = { 0, 0 }, z = 1, r = 0, o = 0, b = { 0.07, 0.07, 0.08 }, t = clear, clip = false, auto = "None", k2 = list }
		end
		local round = { c = "UICorner", rad = { 0.5, 0 }, k2 = {} }
		kids = { box("Roblox", 16, { 0, 44, 0, 44 }, 0.1, { round }), box("Chat", 68, { 0, 44, 0, 44 }, 0.1, { round }), box("Inset", 116, { 1, -116, 0, 46 }, 1, kids) }
	end
	out.k2 = kids
	return out
end
World.gui = dumpGui

local function parts(roots, focus, range)
	local items, simple = {}, {}
	local shine = {}
	for _, item in game:GetService("Workspace"):GetDescendants() do
		if item.ClassName == "Highlight" and item.Enabled and item.Adornee then
			for _, child in item.Adornee:GetDescendants() do
				shine[child] = { color(item.FillColor), 1 - item.FillTransparency, color(item.OutlineColor) }
			end
		end
	end
	local function visit(item)
		if item:IsA("BasePart") and item.Transparency < 0.98 and item.ClassName ~= "Terrain" then
			local size, cf = item.Size, item.CFrame
			local far = (cf.Position - focus).Magnitude - size.Magnitude / 2
			if cf.Position.Y > -1000 and (far < range or math.max(size.X, size.Z) > 90 and far < 3000) then
				if item.ClassName == "MeshPart" then
					local row = meshes[item.MeshId]
					if row then
						table.insert(items, { glb = row[1], node = row[2], cf = { cf:GetComponents() }, size = { size.X, size.Y, size.Z }, alpha = 1 - math.max(item.Transparency, 0), shadow = item.CastShadow, color = if item.TextureID == "" then color(item.Color) else nil, glow = shine[item] })
					end
				else
					local shape = "box"
					if item.ClassName == "WedgePart" then
						shape = "wedge"
					elseif item.ClassName == "Part" then
						local s = item.Shape.Name
						shape = if s == "Ball" then "ball" elseif s == "Cylinder" then "cyl" else "box"
					end
					table.insert(simple, { t = shape, s = { size.X, size.Y, size.Z }, c = { cf:GetComponents() }, k = color(item.Color), a = math.max(item.Transparency, 0), m = item.Material.Name, sh = item.CastShadow })
				end
			end
		end
		for _, child in item:GetChildren() do
			visit(child)
		end
	end
	for _, item in roots do
		visit(item)
	end
	return items, simple
end

function World.pieces(folder)
	local items, simple = parts({ folder }, Vector3.zero, 900)
	local lo, hi = Vector3.new(1e4, 1e4, 1e4), Vector3.new(-1e4, -1e4, -1e4)
	for _, item in folder:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 0.98 and item.CFrame.Position.Magnitude < 100 then
			local half = item.Size / 2
			local at = item.CFrame.Position
			lo = Vector3.new(math.min(lo.X, at.X - half.X), math.min(lo.Y, at.Y - half.Y), math.min(lo.Z, at.Z - half.Z))
			hi = Vector3.new(math.max(hi.X, at.X + half.X), math.max(hi.Y, at.Y + half.Y), math.max(hi.Z, at.Z + half.Z))
		end
	end
	return items, simple, { lo.X, lo.Y, lo.Z }, { hi.X, hi.Y, hi.Z }
end

function World.view(player)
	return Engine.camera(World.Clients[player])
end

function World.snapshot(name, player, options)
	options = options or {}
	World.settle()
	local workspace = game:GetService("Workspace")
	local lighting = game:GetService("Lighting")
	local camera = Engine.camera(World.Clients[player])
	local function mine(item)
		local owner = Engine.data(item).owner
		return owner == nil or player == nil or owner == player
	end
	if LARGE and player then
		local home = player:FindFirstChildOfClass("PlayerGui")
		for _, row in table.clone(Engine.signal(home, "DescendantAdded").list) do
			for _, item in home:GetDescendants() do
				Engine.in_(World.Clients[player], row.fn, item)
			end
		end
		World.run(1 / 30)
	end
	if player and options.cf then
		camera.CFrame = options.cf
		World.within(World.Clients[player], World.module(World.Clients[player], "Signs").step)
	end
	local everything = {}
	for _, item in workspace:GetChildren() do
		if mine(item) then
			table.insert(everything, item)
			for _, child in item:GetDescendants() do
				table.insert(everything, child)
			end
		end
	end
	if player then
		for _, item in player.PlayerGui:GetChildren() do
			if item.ClassName == "BillboardGui" or item.ClassName == "SurfaceGui" then
				table.insert(everything, item)
			end
		end
	end
	local orbit
	if player and camera.CameraType.Name ~= "Scriptable" and player.Character and not options.keep then
		local at = player.Character.HumanoidRootPart.CFrame.Position + Vector3.new(0, 1.5, 0)
		orbit = CFrame.lookAt(at + (options.orbit or Vector3.new(0, 4.4, 12)), at)
	end
	if orbit and options.settle then
		camera.CFrame = orbit
		World.run(0.8, 60, function()
			camera.CFrame = orbit
			return true
		end)
	end
	local cf = options.cf or orbit or camera.CFrame
	local boards, plates, decals, beams, flats, panels = {}, {}, {}, {}, {}, {}
	for _, item in everything do
		if item.ClassName == "BillboardGui" and item.Enabled then
			local at = (item.Adornee or item.Parent).CFrame.Position + item.StudsOffset + item.StudsOffsetWorldSpace
			local kids = {}
			for _, label in item:GetChildren() do
				if label.ClassName == "ImageLabel" and label.Size.X.Scale == 1 and label.ImageRectSize.X == 0 then
					table.insert(flats, { at = { at.X, at.Y, at.Z }, s = item.Size.X.Scale, h = item.Size.Y.Scale, img = label.Image, k = color(label.ImageColor3), a = 1 - label.ImageTransparency, r = -math.rad(label.Rotation) })
					continue
				end
				local dumped = dumpGui(label)
				if dumped then
					table.insert(kids, dumped)
				end
			end
			table.insert(boards, { at = { at.X, at.Y, at.Z }, w = item.Size.X.Scale, h = item.Size.Y.Scale, k2 = kids, far = item.MaxDistance })
		elseif item.ClassName == "SurfaceGui" then
			local host = item.Adornee or item.Parent
			if (host.CFrame.Position - cf.Position).Magnitude > item.MaxDistance then
				continue
			end
			local x, y, z = host.Size.X / 2, host.Size.Y / 2, host.Size.Z / 2
			local only = item:GetChildren()[1]
			if item.Name == "Panel" and only then
				local spots = {}
				for _, corner in if item.Face.Name == "Top" then { Vector3.new(-x, y, -z), Vector3.new(x, y, -z), Vector3.new(x, y, z), Vector3.new(-x, y, z) } else { Vector3.new(x, y, -z), Vector3.new(-x, y, -z), Vector3.new(-x, -y, -z), Vector3.new(x, -y, -z) } do
					local p = host.CFrame * corner
					table.insert(spots, { p.X, p.Y, p.Z })
				end
				if item.Enabled and host.CFrame.Position.Y > -500 then
					table.insert(panels, { q = spots, img = only.Image, k = color(only.ImageColor3), a = 1 - only.ImageTransparency, tile = if only.ScaleType.Name == "Tile" then 1 / only.TileSize.X.Scale else 1 })
				end
				continue
			end
			local spots = {}
			for _, corner in { Vector3.new(x, y, -z), Vector3.new(-x, y, -z), Vector3.new(-x, -y, -z), Vector3.new(x, -y, -z) } do
				local p = host.CFrame * corner
				table.insert(spots, { p.X, p.Y, p.Z })
			end
			local kids = {}
			for _, label in item:GetChildren() do
				local dumped = dumpGui(label)
				if dumped then
					table.insert(kids, dumped)
				end
			end
			table.insert(plates, { q = spots, w = item.CanvasSize.X, h = item.CanvasSize.Y, k2 = kids })
		elseif item.ClassName == "Beam" and item.Enabled and item.Attachment0 and item.Attachment0.Parent.CFrame.Position.Y > -500 then
			local host = item.Attachment0.Parent.CFrame
			local a, b = (host * item.Attachment0.CFrame).Position, (host * item.Attachment1.CFrame).Position
			local clear = {}
			for _, key in item.Transparency.Keypoints do
				table.insert(clear, { key.Time, 1 - key.Value })
			end
			table.insert(beams, { a = { a.X, a.Y, a.Z }, b = { b.X, b.Y, b.Z }, w = { item.Width0, item.Width1 }, k = color(item.Color.Keypoints[1].Value), t = clear, img = if item.Texture and item.Texture ~= "" and item.LightInfluence == 0 and item.Segments == 1 then string.gsub(item.Texture, "rbxassetid://", "pack/") else nil, tile = if item.TextureMode and item.TextureMode.Name == "Wrap" then item.TextureLength else nil, gain = item.Brightness, soft = item.LightEmission < 0.5, front = item.ZOffset })
		elseif item.ClassName == "Decal" and item.Parent:IsA("BasePart") and string.sub(item.Texture, 1, 5) == "file:" and item.Parent.CFrame.Position.Y > -500 then
			local host = item.Parent
			table.insert(decals, { cf = { host.CFrame:GetComponents() }, s = { host.Size.X, host.Size.Z }, img = item.Texture, k = color(item.Color3), a = item.Transparency })
		end
	end
	for item, list in World.Trails do
		if item.Parent then
			for index = 2, #list do
				local p, q = list[index - 1], list[index]
				local a, b = (p[2] + p[3]) / 2, (q[2] + q[3]) / 2
				local old = (Engine.Time - q[1]) / item.Lifetime
				if (a - b).Magnitude < 40 then
					table.insert(beams, { a = { a.X, a.Y, a.Z }, b = { b.X, b.Y, b.Z }, w = { (p[2] - p[3]).Magnitude * (1 - old * 0.8), (p[2] - p[3]).Magnitude * (1 - old * 0.8) }, k = color(item.Color.Keypoints[1].Value), t = { { 0, 0.9 * (1 - old) }, { 1, 0.9 * (1 - old) } }, q = if item.FaceCamera then nil else { { p[2].X, p[2].Y, p[2].Z }, { p[3].X, p[3].Y, p[3].Z }, { q[3].X, q[3].Y, q[3].Z }, { q[2].X, q[2].Y, q[2].Z } }, plain = true })
				end
			end
		end
	end
	local screens = {}
	if player and not options.bare then
		for _, item in player:FindFirstChildOfClass("PlayerGui"):GetChildren() do
			local dumped = if item.ClassName == "SurfaceGui" or (item.ClassName == "ScreenGui" and not item.Enabled) then nil else dumpGui(item)
			if dumped then
				table.insert(screens, dumped)
			end
		end
	end
	local puffs = flats
	local airs = {}
	for _, item in workspace:GetDescendants() do
		if item.ClassName == "ParticleEmitter" and item.Enabled and item.Rate > 0 and mine(item) then
			local spot = item.Parent
			local host = if spot:IsA("Attachment") then spot.Parent else spot
			if host:IsA("BasePart") and host.CFrame.Position.Y > -500 then
				table.insert(airs, { item, if spot:IsA("Attachment") then host.CFrame * spot.CFrame else host.CFrame, if spot:IsA("Attachment") then Vector3.zero else host.Size })
			end
		end
	end
	for _, air in airs do
		local item, home, box = air[1], air[2], air[3]
		local mean = (item.Lifetime.Min + item.Lifetime.Max) / 2
		local count = math.min(math.floor(item.Rate * mean + 0.5), 700)
		local face = if item.EmissionDirection.Name == "Bottom" then Vector3.new(0, -1, 0) else Vector3.new(0, 1, 0)
		for index = 1, count do
			local frame = home
			local slot = Engine.Time / mean + index / count
			local rng = Engine.Random.new(index * 131 + math.floor(slot) * 977)
			local x = slot % 1
			local age = x * mean
			local dir = (face + rng:NextUnitVector() * math.min(item.SpreadAngle.X, 180) / 90).Unit
			local speed = item.Speed.Min + (item.Speed.Max - item.Speed.Min) * rng:NextNumber()
			local start = Vector3.new(rng:NextNumber() - 0.5, rng:NextNumber() - 0.5, rng:NextNumber() - 0.5) * box
			local past = World.Past[item.Parent]
			if past and not item.LockedToPart then
				for k = #past, 1, -1 do
					if past[k][1] <= Engine.Time - age then
						frame = past[k][2]
						break
					end
				end
			end
			local at = frame * start + frame:VectorToWorldSpace(dir) * speed * age + item.Acceleration * age * age / 2
			local function curve(keys)
				for k = 1, #keys - 1 do
					if x >= keys[k].Time and x <= keys[k + 1].Time and keys[k + 1].Time > keys[k].Time then
						return keys[k].Value + (keys[k + 1].Value - keys[k].Value) * (x - keys[k].Time) / (keys[k + 1].Time - keys[k].Time)
					end
				end
				return keys[#keys].Value
			end
			local tones = item.Color.Keypoints
			table.insert(puffs, { at = { at.X, at.Y, at.Z }, s = curve(item.Size.Keypoints), img = string.gsub(item.Texture, "rbxassetid://", "pack/"), k = color(tones[math.min(#tones, 1 + math.floor(x * #tones))].Value), a = 1 - curve(item.Transparency.Keypoints), r = if item.Rotation.Max == item.Rotation.Min then 0 else rng:NextNumber() * 6, add = item.LightEmission > 0.6 })
		end
	end
	for _, row in Engine.Bursts do
		local age = Engine.Time - row.t
		if age < 2 then
			local item = row.item
			for index = 1, math.min(row.n, 40) do
				local rng = Engine.Random.new(math.floor(row.t * 1000) + index * 97)
				local life = item.Lifetime.Min + (item.Lifetime.Max - item.Lifetime.Min) * rng:NextNumber()
				if age < life then
					local dir = rng:NextUnitVector()
					if item.SpreadAngle.X < 100 then
						dir = (Vector3.new(0, 1, 0) + dir * item.SpreadAngle.X / 90).Unit
					end
					local speed = item.Speed.Min + (item.Speed.Max - item.Speed.Min) * rng:NextNumber()
					if row.cf then
						dir = row.cf:VectorToWorldSpace(dir)
					end
					local at = row.at + dir * speed * (1 - math.exp(-age * math.max(item.Drag, 0.01))) / math.max(item.Drag, 0.01) + item.Acceleration * age * age / 2
					local x = age / life
					local keys = item.Size.Keypoints
					local size = keys[#keys].Value
					for k = 1, #keys - 1 do
						if x >= keys[k].Time and x <= keys[k + 1].Time then
							size = keys[k].Value + (keys[k + 1].Value - keys[k].Value) * (x - keys[k].Time) / (keys[k + 1].Time - keys[k].Time)
						end
					end
					local shown = 1 - math.clamp((x - 0.6) / 0.4, 0, 1) * 0.9
					local fade = item.Transparency.Keypoints
					for k = 1, #fade - 1 do
						if x >= fade[k].Time and x <= fade[k + 1].Time and fade[k + 1].Time > fade[k].Time then
							shown = 1 - (fade[k].Value + (fade[k + 1].Value - fade[k].Value) * (x - fade[k].Time) / (fade[k + 1].Time - fade[k].Time))
						end
					end
					local cell = if item.FlipbookLayout and item.FlipbookLayout.Name == "Grid4x4" then math.min(15, math.floor(x * 16)) else nil
					table.insert(puffs, { at = { at.X, at.Y, at.Z }, s = size, img = string.gsub(item.Texture, "rbxassetid://", "pack/"), k = color(item.Color.Keypoints[1].Value), a = shown, r = rng:NextNumber() * 6, cell = cell, add = item.LightEmission > 0.6, flat = item.Orientation and item.Orientation.Name == "VelocityPerpendicular" or nil })
				end
			end
		end
	end
	local roots = {}
	for _, item in workspace:GetChildren() do
		if item.Name ~= "Walk" and mine(item) and not (options.only and not table.find(options.only, item.Name)) then
			table.insert(roots, item)
		end
	end
	local items, simple = parts(roots, cf.Position, options.range or 900)
	local air, tone = lighting.Air, lighting.Tone
	local function hex(c)
		return "#" .. c:ToHex()
	end
	local mood = game:GetService("Lighting"):FindFirstChild("Drama")
	local drama = if mood and mood.Enabled then { 1 + mood.Saturation, 1 + mood.Contrast, 1 + mood.Brightness } else nil
	World.Shots = World.Shots or {}
	table.insert(World.Shots, {
		name = name, w = camera.ViewportSize.X, h = camera.ViewportSize.Y,
		cam = { cf = { cf:GetComponents() }, fov = options.fov or camera.FieldOfView, t = { cf.Position.X, 0, cf.Position.Z - 60 } },
		items = items, parts = simple, boards = boards, plates = plates, decals = decals, beams = beams, puffs = puffs, screens = screens,
		drama = drama, panels = panels, dome = { lighting.Dome.SkyboxLf, lighting.Dome.SkyboxFt, lighting.Dome.SkyboxUp, lighting.Dome.SkyboxDn },
		light = { expo = lighting.ExposureCompensation, clock = lighting.ClockTime, ambient = hex(lighting.Ambient), outdoor = hex(lighting.OutdoorAmbient), bright = lighting.Brightness, haze = hex(air.Color), density = air.Density, tint = hex(tone.TintColor), sat = tone.Saturation },
	})
end

function World.write(path)
	fs.writeFile(path, serde.encode("json", World.Shots or {}))
end

function World.problems()
	for _, text in Engine.Log do
		print("  !! x" .. tostring(Engine.Errors[text]), string.sub(text, 1, 700))
	end
	local caught = 0
	for _, guard in Engine.Guards do
		if guard.Count > 0 then
			caught += 1
			print("  !! guarded x" .. guard.Count, string.sub(guard.Last, 1, 400))
		end
	end
	return #Engine.Log + caught
end

return World
