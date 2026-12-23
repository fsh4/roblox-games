--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Data = require(Shared.Data.World) :: any
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Beast = require(script.Parent.Beast)
local Fx = require(script.Parent.Fx)
local Marks = require(script.Parent.Marks)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Net = require(script.Parent.Net)
local Others = require(script.Parent.Others)
local RoadView = require(script.Parent.RoadView)
local Run = require(script.Parent.Run)
local Store = require(script.Parent.Store)
local Kit = require(script.Parent.UI.Kit)
local Menu = require(script.Parent.UI.Menu)
local Panels = require(script.Parent.UI.Panels)

local Hub = {}
local me = Players.LocalPlayer

local folder = Instance.new("Folder")
folder.Name = "HubLive"
folder.Parent = Workspace

type Pad = { World: number, At: CFrame, Beast: Beast.Beast?, Board: BillboardGui, Title: TextLabel, Line: TextLabel, Name: string }
local pads: { Pad } = {}
local statue: Beast.Beast?
local clock = 0
local nap = 0
local CANNON = Vector3.new(-31, 1, 15)
local STALL = Vector3.new(35, 1, 19)

local function spot(name: string): { any }
	for _, row in Data.Hub.props do
		if row[1] == name then
			return row
		end
	end
	return { name, 0, 0, 0, 0, 1 }
end

local function base(row: { any }): CFrame
	return CFrame.new(row[2], row[3], row[4]) * CFrame.Angles(0, math.rad(row[5]), 0)
end

local function place(name: string): MeshPart
	local part = Models.clone(name)
	part.Parent = folder
	return part
end

local function sign(at: Vector3, w: number, h: number): (BillboardGui, TextLabel, TextLabel)
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide, holder.CanTouch, holder.CanQuery, holder.CastShadow = false, false, false, false
	holder.Transparency = 1
	holder.Size = Vector3.one
	holder.CFrame = CFrame.new(at)
	holder.Parent = folder
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(w, h)
	gui.LightInfluence = 0
	gui.MaxDistance = 170
	gui.Adornee = holder
	gui.Parent = holder
	local function line(y: number, tall: number, color: Color3): TextLabel
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0, y)
		label.Size = UDim2.fromScale(1, tall)
		label.Font = Kit.Title
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = ""
		label.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Color = Kit.Navy
		stroke.Thickness = 3
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		stroke.Parent = label
		return label
	end
	return gui, line(0, 0.58, Kit.White), line(0.58, 0.42, Kit.Yellow)
end

local function board(row: { any }, title: string): Frame
	local scale = row[6]
	local part = Instance.new("Part")
	part.Name = "Screen"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(16 * 1.1 * scale, 12.8 * 1.1 * scale, 0.2)
	part.CFrame = base(row) * CFrame.new(0, 10.4 * scale, -0.55 * scale)
	part.Parent = folder
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(660, 528)
	gui.LightInfluence = 0
	gui.Adornee = part
	gui.Parent = part
	local list = Kit.new("Frame", { Position = UDim2.fromOffset(24, 84), Size = UDim2.new(1, -48, 1, -96), Parent = gui })
	local head = Kit.new("TextLabel", { Text = title, Font = Kit.Title, TextSize = 58, TextColor3 = Kit.Yellow, Size = UDim2.new(1, 0, 0, 80), Position = UDim2.fromOffset(0, 6), Parent = gui })
	local _ = head
	return list
end

local boards: { [string]: Frame } = {}

local function fill(list: Frame, rows: { any }, unit: string)
	for _, item in list:GetChildren() do
		item:Destroy()
	end
	for index = 1, 8 do
		local row = rows[index]
		local y = (index - 1) * 53
		local color = if index == 1 then Kit.Yellow elseif index == 2 then Color3.fromHex("dfe6f5") elseif index == 3 then Color3.fromHex("f0a56a") else Kit.White
		Kit.new("TextLabel", { Text = tostring(index), Font = Kit.Title, TextSize = 38, TextColor3 = color, Size = UDim2.fromOffset(50, 50), Position = UDim2.fromOffset(0, y), Parent = list })
		Kit.new("TextLabel", { Text = if row then row[1] else "...", Font = Kit.Title, TextSize = 36, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.fromOffset(340, 50), Position = UDim2.fromOffset(62, y), Parent = list })
		Kit.new("TextLabel", { Text = if row then Util.comma(row[2]) .. unit else "", Font = Kit.Title, TextSize = 36, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(200, 50), Position = UDim2.new(1, -200, 0, y), Parent = list })
	end
end

local spin: { { Part: MeshPart, Step: (number) -> CFrame } } = {}
local statueLine: TextLabel
local cannonLine: TextLabel

local function moving()
	local mill = base(spot("Windmill"))
	local sails = place("Windmill_Sails")
	local hub = Models.Infos.Windmill_Sails
	table.insert(spin, { Part = sails, Step = function(t: number)
		return mill * CFrame.new(hub.pivot) * CFrame.Angles(0, 0, t * 0.7) * CFrame.new(hub.centre)
	end })
	local ferris = base(spot("Ferris"))
	local wheel = place("Ferris_Wheel")
	local axle = Models.Infos.Ferris_Wheel
	table.insert(spin, { Part = wheel, Step = function(t: number)
		return ferris * CFrame.new(axle.pivot) * CFrame.Angles(0, 0, t * 0.22) * CFrame.new(axle.centre)
	end })
	local cabinInfo = Models.Infos.Ferris_Cabin
	for index = 1, 8 do
		local cabin = place("Ferris_Cabin")
		table.insert(spin, { Part = cabin, Step = function(t: number)
			local a = t * 0.22 + (index - 1) * math.pi / 4
			return ferris * CFrame.new(axle.pivot + Vector3.new(math.cos(a), math.sin(a), 0) * 22.8) * CFrame.Angles(0, 0, math.sin(t * 1.3 + index) * 0.06) * CFrame.new(cabinInfo.centre)
		end })
	end
	local cannon = base(spot("Cannon"))
	local barrel = place("Cannon_Barrel")
	local tube = Models.Infos.Cannon_Barrel
	table.insert(spin, { Part = barrel, Step = function(t: number)
		return cannon * CFrame.new(tube.pivot) * CFrame.Angles(0.55 + math.sin(t * 0.8) * 0.05, math.sin(t * 0.5) * 0.12, 0) * CFrame.new(tube.centre)
	end })
	local balloon = place("Balloon")
	local air = Models.Infos.Balloon
	table.insert(spin, { Part = balloon, Step = function(t: number)
		return CFrame.new(22 + math.sin(t * 0.11) * 8, 46 + math.sin(t * 0.5) * 2.4, 128) * CFrame.Angles(0, t * 0.08, math.sin(t * 0.4) * 0.03) * CFrame.new(air.centre)
	end })
end

local function build()
	moving()
	for index, world in Worlds.List do
		local at: CFrame
		if index == 1 then
			at = CFrame.new(0, 0, 34)
		else
			local gate = Data.Hub.gates[world.Name]
			local front = CFrame.new(gate.x, 0, gate.z) * CFrame.Angles(0, math.rad(gate.yaw), 0)
			local one = front * CFrame.new(0, 0, -13)
			local two = front * CFrame.new(0, 0, 13)
			local middle = Vector3.new(0, 0, 96)
			at = if (one.Position - middle).Magnitude < (two.Position - middle).Magnitude then one * CFrame.Angles(0, math.pi, 0) else two
		end
		local gui, title, line = sign(at.Position + Vector3.new(0, if index == 1 then 13 else 12, 0), 15, 4.6)
		pads[index] = { World = index, At = at, Board = gui, Title = title, Line = line, Name = "" }
	end
	pads[1].Board.Enabled = false
	local _, podium, sub = sign(Vector3.new(0, 17, 78), 17, 4.8)
	podium.Text = "GOLDEN ANIMAL OF THE DAY"
	podium.TextColor3 = Kit.Yellow
	sub.TextColor3 = Kit.White
	statueLine = sub
	local _, cannonTitle, cannonSub = sign(CANNON + Vector3.new(0, 9.5, 0), 14, 4.2)
	cannonTitle.Text = "RIDE TOGETHER"
	cannonLine = cannonSub
	local rows = {}
	for _, row in Data.Hub.props do
		if row[1] == "Board" then
			table.insert(rows, row)
		end
	end
	boards.Best = board(rows[1], "FARTHEST RIDES")
	boards.Tails = board(rows[2], "MOST TAILS")
	fill(boards.Best, {}, "")
	fill(boards.Tails, {}, "")
end

local function refresh()
	local profile, offers = Store.Profile, Store.Offers
	if not profile then
		return
	end
	for index, pad in pads do
		local world = Worlds.List[index]
		local open = index == 1 or profile.Best >= world.From
		pad.Title.Text = world.Show
		pad.Title.TextColor3 = Util.hex(world.Color):Lerp(Kit.White, 0.45)
		pad.Line.Text = if open then "Start from " .. Util.comma(world.From) .. " m" else "Reach " .. Util.comma(world.From) .. " m to unlock"
		pad.Line.TextColor3 = if open then Kit.Lime else Kit.Yellow
		local offer = if offers then offers[index] else nil
		local want = if open and offer and Run.State ~= "Run" then offer.Name .. offer.Variant else ""
		if pad.Name ~= want then
			if pad.Beast then
				pad.Beast:free()
				pad.Beast = nil
			end
			pad.Name = want
			if want ~= "" and offer then
				local beast = Beast.new(offer.Name, offer.Variant, folder)
				beast:face("Sleep")
				beast.Fold = 1
				pad.Beast = beast
			end
		end
	end
	if not statue then
		local info = Animals.ByName[profile.Gold]
		local beast = Beast.new(profile.Gold, 2, folder)
		beast:face("Run")
		statue = beast
		statueLine.Text = info.Show .. ": 5x golden chance"
	end
end

local function near(at: Vector3): number
	local character = me.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root then ((root.Position - at) * Vector3.new(1, 0, 1)).Magnitude else math.huge
end

local function choose()
	if not Menu.free() or Run.State ~= "Hub" then
		return
	end
	local best, pick = 38, nil
	for _, pad in pads do
		if pad.Beast then
			local far = near(pad.At.Position) + (if pad.World == 1 then 0 else 21)
			if far < best then
				best, pick = far, pad
			end
		end
	end
	if pick then
		local index = pick.World
		Menu.ask("GRAB!", Kit.Lime, function()
			Run.begin(index)
		end)
		return
	end
	if near(CANNON) < 14 then
		local id = Others.best()
		local player = if id then Players:GetPlayerByUserId(id) else nil
		if player and id then
			Menu.ask("RIDE WITH " .. string.upper(player.DisplayName), Kit.Pink, function()
				Run.follow(id)
			end)
		else
			Menu.ask("NOBODY IS RIDING", Kit.Grey, function() end)
		end
		return
	end
	if near(STALL) < 13 then
		Menu.ask("OPEN SHOP", Kit.Pink, Panels.openShop)
		return
	end
	Menu.ask(nil)
end

local function step(dt: number)
	clock += dt
	for _, item in spin do
		Mover.put(item.Part, item.Step(clock))
	end
	nap -= dt
	local puff = nap <= 0
	if puff then
		nap = 1.1
	end
	for _, pad in pads do
		local beast = pad.Beast
		if beast then
			beast:pose(pad.At, 0, 0, 0, dt)
			if puff and near(pad.At.Position) < 90 then
				Fx.burst("Sleep", beast.Head.Position + Vector3.new(0, 1.5, 0), 1)
			end
		end
	end
	if statue then
		statue:pose(CFrame.new(0, 3.2, 78) * CFrame.Angles(0, clock * 0.6, 0), 9, 0, 0, dt)
		if puff then
			Fx.burst("Glow", Vector3.new(0, 8, 78) + Vector3.new(math.random(-4, 4), math.random(-3, 4), math.random(-4, 4)), 2, "ffe27a")
		end
	end
	local first = pads[1].Beast
	if first and Run.State == "Hub" and Menu.free() then
		Marks.target(first, true, dt)
	end
	Others.step(Run.road(), -60, dt)
	RoadView.step(0, dt)
	Fx.step(dt)
	Mover.flush()
end

function Hub.start()
	build()
	Run.Sleeper = function(index: number)
		local pad = pads[index]
		local beast = pad.Beast
		pad.Beast = nil
		pad.Name = ""
		return beast
	end
	table.insert(Run.Changed, function(state)
		local on = state == "Hub"
		Menu.show(on)
		refresh()
	end)
	Store.watch(function(_, keys)
		if keys.All then
			local r = Run.road()
			RoadView.reset(r, 0)
			RoadView.sync(r, 0, {})
		end
		refresh()
	end)
	Net.on("Boards", function(data)
		fill(boards.Best, data.Best or {}, " m")
		fill(boards.Tails, data.Tails or {}, "")
	end)
	RunService.PreRender:Connect(function(dt)
		if Run.State == "Hub" and Store.Profile then
			step(math.min(dt, 0.1))
			local r = Run.road()
			RoadView.sync(r, 0, {})
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.12)
			choose()
			local label = cannonLine
			if Run.State == "Hub" then
				local id = Others.best()
				local player = if id then Players:GetPlayerByUserId(id) else nil
				label.Text = if player then player.DisplayName .. " is at " .. Util.comma(math.max(0, (Others.Views[id :: number] :: any).S)) .. " m" else "Nobody is riding right now"
			end
		end
	end)
end

return Hub
