--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Pens)
local Rebirth = require(Shared.Rebirth)
local Stations = require(Shared.Stations)
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Avatar = require(script.Parent.Avatar)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Models = require(script.Parent.Models)
local Net = require(script.Parent.Net)
local Pose = require(script.Parent.Pose)
local Signs = require(script.Parent.Signs)
local Audio = require(script.Parent.Sound)
local Store = require(script.Parent.Store)
local Bubbles = require(script.Parent.UI.Bubbles)
local GymBar = require(script.Parent.UI.GymBar)
local Nudge = require(script.Parent.UI.Nudge)
local Phone = require(script.Parent.UI.Phone)
local Theme = require(script.Parent.UI.Theme)

type Rack = { Index: number, Tier: number, Owner: number, Part: MeshPart?, Arm: MeshPart?, Turn: number, Folder: Folder, Name: TextLabel, Gain: TextLabel, Next: TextLabel, Sign: BillboardGui }
type Guest = { Clock: number, Index: number }

local Gym = { On = false, Party = 1, Hush = false, Reps = 0 }
local me = Players.LocalPlayer
local SCALE = Layout.Bar
local GRIP = 7.2 * SCALE
local TOP, HOLD = 0.42, 0.56
local LEAVE = 0.18
local FOOT = 2.6
local CLIMB = 7
local TIP = Vector3.new(11, 15.4, 0) * SCALE
local folder = Instance.new("Folder")
folder.Name = "Gym"
folder.Parent = Workspace

local racks: { [number]: Rack } = {}
local guests: { [Player]: Guest } = {}
local cycle, clock, fast, away, reps = 0, 0, 0, 0, 0
local tapped, counted = false, false
local since = 0
local turns, force = 0, 0
local VIEWS: { [string]: { Vector3 } } = {
	Bar = { Vector3.new(9.6, 8.6, -8.6), Vector3.new(0, 6.2, 0) },
	Rope = { Vector3.new(10, 9.5, -12.5), Vector3.new(0, 8.4, 0) },
	Wall = { Vector3.new(10.5, 9.5, -13), Vector3.new(0, 8.4, 0) },
	Spin = { Vector3.new(14, 11, -24), Vector3.new(0, 9.4, 0) },
}
local checked = 0

local function solid(at: CFrame, size: Vector3, parent: Instance)
	local part = Signs.spot(at, parent)
	part.Size = size
	part.CanCollide, part.CanQuery = true, true
end

local function rack(index: number): Rack
	local home = Instance.new("Folder")
	home.Name = "Rack" .. index
	home.Parent = folder
	local at = Layout.gym(index)
	local gui = Signs.bill(at * Vector3.new(0, 10.4 * SCALE, -5.4), 9, 4, 44, home, 32)
	gui.Enabled = false
	local made: Rack = { Index = index, Tier = 0, Owner = 0, Turn = index, Folder = home, Sign = gui, Name = Signs.line(gui, 0, 0.38, Theme.White), Gain = Signs.line(gui, 0.37, 0.35, Theme.Hand), Next = Signs.line(gui, 0.73, 0.27, Theme.White) }
	racks[index] = made
	return made
end

local function dress(item: Rack, tier: number, grew: boolean)
	if item.Part then
		item.Part:Destroy()
		item.Part = nil
	end
	if item.Arm then
		item.Arm:Destroy()
		item.Arm = nil
	end
	for _, child in item.Folder:GetChildren() do
		if child.Name == "Block" then
			child:Destroy()
		end
	end
	item.Tier = tier
	if tier == 0 then
		return
	end
	local at = Layout.gym(item.Index)
	local info = Stations.at(tier)
	local name = info.Model
	local part = Models.clone(name, SCALE)
	part.CastShadow = false
	part.CFrame = at * Models.offset(name, SCALE)
	part.Parent = item.Folder
	item.Part = part
	if info.Arm then
		local turner = Models.clone(info.Arm, SCALE)
		turner.CastShadow = false
		turner.CFrame = at * Models.offset(info.Arm, SCALE)
		turner.Parent = item.Folder
		item.Arm = turner
	end
	for level = 1, info.Level or 0 do
		local star = Models.clone("GymStar", SCALE)
		star.Name = "Block"
		star.CastShadow = false
		star.CFrame = at * CFrame.new((level - 1) * 3.4 - ((info.Level :: number) - 1) * 1.7, 0, -7.4) * Models.offset("GymStar", SCALE)
		star.Parent = item.Folder
	end
	local ring = Signs.spot(at * CFrame.new(0, 0.12, 0), item.Folder)
	ring.Name = "Block"
	ring.Size = Vector3.new(Layout.Ring * 2, 0.1, Layout.Ring * 2)
	local dash = Instance.new("Decal")
	dash.Face = Enum.NormalId.Top
	dash.Texture = Assets.Images.Dash or ""
	dash.Parent = ring
	local blocks = Instance.new("Folder")
	blocks.Name = "Block"
	blocks.Parent = item.Folder
	solid(at * CFrame.new(0, 0.5 * SCALE, 0), Vector3.new(15 * SCALE, SCALE, 9 * SCALE), blocks)
	if info.Kind == "Wall" then
		solid(at * CFrame.new(0, 12 * SCALE, 1.5 * SCALE), Vector3.new(13.5, 23, 2.6) * SCALE, blocks)
	elseif info.Kind == "Spin" then
		solid(at * CFrame.new(0, 8 * SCALE, 0), Vector3.new(3, 16, 3) * SCALE, blocks)
	else
		for _, side in { 1, -1 } do
			solid(at * CFrame.new(5.25 * SCALE * side, 6 * SCALE, 0), Vector3.new(2.6, 11 * SCALE, 2.6), blocks)
		end
	end
	if grew then
		for _, side in { 1, 0, -1 } do
			Fx.burst("Dust", at * Vector3.new(side * 6, 1, -2), 4, "ffe7bd")
			Fx.burst("Star", at * Vector3.new(side * 6, 9, -1), 12, "ffe36b")
		end
		Flair.wave(at * CFrame.new(0, 1.2, 0), "ffe36b", 24)
		if item.Owner == me.UserId then
			Fx.burst("Confetti", at * Vector3.new(0, 13, -2), 34)
			Audio.play("Build")
			Audio.play("New", 1.1, 0.8)
		end
	end
end

local function sync()
	local owners: { [number]: Player } = {}
	for _, player in Players:GetPlayers() do
		local index = player:GetAttribute("Pen")
		if type(index) == "number" and racks[index] then
			owners[index] = player
		end
	end
	for index, item in racks do
		local player = owners[index]
		local tier = if player then math.clamp((player:GetAttribute("Bar") :: any) or 1, 1, #Config.Train.Gain) else 0
		local id = if player then player.UserId else 0
		if item.Tier ~= tier or item.Owner ~= id then
			local grew = item.Owner == id and id ~= 0 and tier > item.Tier and item.Tier > 0
			item.Owner = id
			dress(item, tier, grew)
			if tier > 0 then
				item.Name.Text = Stations.at(tier).Name
				item.Gain.Text = "+" .. Util.short(Config.Train.Gain[tier]) .. " Grip"
			end
		end
		item.Sign.Enabled = id == me.UserId and not Gym.On and not Gym.Hush
		if item.Sign.Enabled then
			local price = Config.Train.Price[tier + 1]
			item.Next.Text = if price then "Next: " .. Stations.at(tier + 1).Name .. " $" .. Util.short(price) else "Best station"
			item.Next.TextColor3 = if price and Store.coins() >= price then Theme.Clover else Theme.White
		end
	end
end

local function curve(k: number): number
	if k < TOP then
		return 1 - (1 - k / TOP) ^ 2.4
	elseif k < HOLD then
		return 1
	end
	local u = (k - HOLD) / (1 - HOLD)
	return 1 - u * u * (3 - 2 * u)
end

local function bar(index: number, k: number, t: number): (CFrame, Pose.Pose)
	local pose = Pose.pull(curve(k), t)
	local at = Layout.gym(index) * CFrame.new(0, GRIP + 0.12, 0)
	return at * CFrame.new(-Pose.grip(pose)), pose
end

local function climb(index: number, wide: boolean, turn: number, k: number, t: number): (CFrame, Pose.Pose)
	local step = turn % (CLIMB + 1)
	local at = Layout.gym(index)
	local base = FOOT + 1.2
	if wide then
		at *= CFrame.new(0, 0, -1.5) * CFrame.Angles(0, math.pi, 0)
	else
		at *= CFrame.new(0, 0, 0.95)
	end
	if step == CLIMB then
		local top, u = base + CLIMB * Pose.Reach, k * k * (3 - 2 * k)
		local y = top + (base - top) * u
		if wide then
			local arc = math.sin(math.clamp(k, 0, 1) * math.pi)
			return at * CFrame.new(0, y + arc * 2.2, arc * 4.6) * CFrame.Angles(math.min(k * 1.15, 1) * math.pi * 2, 0, 0), Pose.leap(math.clamp(k * 1.15, 0, 1))
		end
		return at * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.sin(t * 9) * 0.05), Pose.slide(t, false)
	end
	local pose, u = Pose.climb(k, step % 2 == 0, wide, t)
	return at * CFrame.new(0, base + (step + u) * Pose.Reach, 0), pose
end

local function swing(index: number, k: number, t: number, turn: number, push: number): (CFrame, Pose.Pose)
	local pose = Pose.pull(curve(k) * 0.72, t)
	local at = Layout.gym(index) * CFrame.Angles(0, turn, 0) * CFrame.new(TIP) * CFrame.Angles(0, 0, 0.22 + push * 0.5)
	return at * CFrame.Angles(0, math.rad(16), 0) * CFrame.new(-Pose.grip(pose)), pose
end

local function hang(index: number, tier: number, turn: number, k: number, t: number, angle: number, push: number): (CFrame, Pose.Pose)
	local kind = Stations.at(tier).Kind
	if kind == "Rope" or kind == "Wall" then
		return climb(index, kind == "Wall", turn, k, t)
	elseif kind == "Spin" then
		return swing(index, k, t, angle, push)
	end
	return bar(index, k, t)
end

local function rank(player: Player): number
	return math.clamp((player:GetAttribute("Bar") :: any) or 1, 1, #Stations.List)
end

function Gym.tap()
	if Gym.On then
		fast = clock + Stations.beat(rank(me)).Quick
		tapped = true
	end
end

function Gym.begin()
	local index, character = me:GetAttribute("Pen"), me.Character
	if Gym.On or type(index) ~= "number" or not character then
		return
	end
	Gym.On = true
	Gym.Reps = 0
	cycle, clock, fast, away, reps, since, tapped, counted = 0, 0, 0, 0, 0, 0, false, false
	Net.send("Train", true)
	GymBar.show(true)
	Bubbles.begin()
	Audio.play("Grab", 1.1)
	turns, force = 0, 0
	local at, kind = Layout.gym(index), Stations.at(rank(me)).Kind
	local view = VIEWS[kind]
	Fx.burst("Dust", at * Vector3.new(0, 1, -3), 8, "ffffff");
	(Workspace.CurrentCamera :: Camera).CFrame = CFrame.lookAt(at * view[1], at * view[2])
end

function Gym.stop()
	if not Gym.On then
		return
	end
	Gym.On = false
	Net.send("Train", false)
	Phone.offer(false)
	GymBar.show(false)
	Bubbles.stop()
	local index, character = me:GetAttribute("Pen"), me.Character
	if character and type(index) == "number" then
		Avatar.rest(character, Layout.gym(index) * CFrame.new(0, 3.1, -7))
		Avatar.free(character)
		Audio.play("Land", 1.15, 0.7)
	end
end

local function spot(kind: string, item: Rack, at: CFrame): CFrame
	if kind == "Spin" then
		return at * CFrame.Angles(0, item.Turn, 0) * CFrame.new(TIP)
	elseif kind == "Bar" then
		return at * CFrame.new(0, GRIP, 0)
	end
	return at * CFrame.new(0, FOOT + 2.6 + math.min(turns % (CLIMB + 1), CLIMB) * Pose.Reach, -1.2)
end

local function mine(dt: number)
	local index, character = me:GetAttribute("Pen"), me.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if type(index) ~= "number" or not character or not humanoid then
		Gym.stop()
		return
	end
	clock += dt
	since += dt
	away = if humanoid.MoveDirection.Magnitude > 0.5 then away + dt else 0
	if (away > LEAVE and clock > 0.6) or (since > 6 and me:GetAttribute("Training") == nil) then
		Gym.stop()
		return
	end
	if me:GetAttribute("Auto") then
		Gym.tap()
	end
	local tier = rank(me)
	local info, beat = Stations.at(tier), Stations.beat(tier)
	local item = racks[index]
	cycle += dt / (if clock < fast then beat.Quick else beat.Slow)
	force += ((if clock < fast then 1 else 0) - force) * math.min(dt * 2.5, 1)
	if cycle >= TOP and not counted then
		counted = true
		reps += 1
		Gym.Reps = reps
		since = 0
		local quick = tapped
		tapped = false
		Net.send("Rep", quick)
		local bubble = Bubbles.kind()
		local big = reps % Config.Train.Every == 0
		local times = (if bubble then bubble.Times else 1) * (if big then Config.Train.Big else 1) * Gym.Party
		local color = if bubble then bubble.Color else info.Color
		GymBar.rep(Config.Train.Gain[tier] * Rebirth.train((me:GetAttribute("Rebirths") :: any) or 0) * times, quick, if bubble then Util.hex(bubble.Color) elseif big then Theme.Gold else nil)
		Audio.play("Rep", (if quick then 1 + (reps % 6) * 0.035 else 0.94) + (times / Gym.Party - 1) * 0.06)
		local at = Layout.gym(index)
		if big then
			Audio.play("Perfect", 1.1, 0.5)
			Fx.burst("Spark", at * Vector3.new(0, 7 * SCALE, -1), 10, "ffcf2e")
		end
		if info.Kind == "Rope" or info.Kind == "Wall" then
			local step = turns % (CLIMB + 1)
			if step == CLIMB - 1 then
				Audio.play(if info.Kind == "Rope" then "Bell" else "Perfect", 1.2, 0.8)
				Fx.burst("Spark", at * Vector3.new(3 * SCALE, 18 * SCALE, -1), 14, info.Color)
				Fx.burst("Confetti", at * Vector3.new(0, 18 * SCALE, -1), 14)
			elseif step == CLIMB then
				Audio.play("Leap", 1.1, 0.6)
			end
		elseif info.Kind == "Spin" then
			Audio.play("Swing", 0.9 + force * 0.3, 0.5)
		end
		if bubble then
			Fx.burst("Spark", at * Vector3.new(0, GRIP, -1), 4 + times * 2, color)
			Flair.wave(at * CFrame.new(0, 1.4, 0), color, 12 + times * 2)
		end
		local where = spot(info.Kind, item, at)
		for _, side in { 1, -1 } do
			Fx.burst("Star", where * CFrame.new(side * 1.6, 0.4, -0.6).Position, if quick then 5 else 3, color)
		end
		if quick then
			Flair.wave(at * CFrame.new(0, 1.2, 0), color, 15)
		end
	end
	if cycle >= 1 then
		cycle -= 1
		turns += 1
		counted = false
	end
	item.Turn += dt * (1.1 + force * 1.9)
	local root, pose = hang(index, tier, turns, cycle, clock, item.Turn, force)
	if clock < 0.25 then
		root *= CFrame.new(0, -(1 - clock / 0.25) * 2, 0)
	end
	Avatar.set(character, root, pose, true)
end

local function theirs(dt: number)
	for player, guest in guests do
		local character = player.Character
		if not player.Parent or player:GetAttribute("Training") == nil or not character then
			guests[player] = nil
			if character then
				Avatar.free(character)
			end
		else
			guest.Clock += dt
			local tier = rank(player)
			local beats = guest.Clock / Stations.beat(tier).Slow
			local item = racks[guest.Index]
			item.Turn += dt * 1.5
			local root, pose = hang(guest.Index, tier, math.floor(beats), beats % 1, guest.Clock, item.Turn, 0.2)
			Avatar.set(character, root, pose, true)
		end
	end
	for _, player in Players:GetPlayers() do
		local index = player:GetAttribute("Pen")
		if player ~= me and not guests[player] and player:GetAttribute("Training") and type(index) == "number" and player.Character then
			guests[player] = { Clock = 0, Index = index }
		end
	end
end

function Gym.step(dt: number)
	checked += dt
	if checked > 0.25 then
		checked = 0
		sync()
		Nudge.check(not Gym.On and not Gym.Hush and not me:GetAttribute("Running"))
		if Gym.On then
			GymBar.fill()
			Phone.offer(not Gym.Hush)
		end
	end
	if Gym.On then
		mine(dt)
		Phone.step(dt)
	end
	theirs(dt)
	for index, item in racks do
		local turner = item.Arm
		if turner then
			item.Turn += dt * 0.25
			turner.CFrame = Layout.gym(index) * CFrame.Angles(0, item.Turn, 0) * Models.offset(Stations.at(item.Tier).Arm :: string, SCALE)
		end
	end
end

function Gym.start()
	Bubbles.Popped = function(kind)
		local index = me:GetAttribute("Pen")
		if Gym.On and type(index) == "number" then
			local at = Layout.gym(index)
			Flair.wave(at * CFrame.new(0, 1.2, 0), kind.Color, 14 + kind.Times * 4)
			Fx.burst("Star", at * Vector3.new(0, GRIP - 2, -1.4), 8 + kind.Times * 4, kind.Color)
			Fx.burst("Spark", at * Vector3.new(0, GRIP - 2, -1.4), 6 + kind.Times * 3, kind.Color)
			if kind.Times >= 5 then
				Fx.burst("Confetti", at * Vector3.new(0, 13, -2), 30)
			end
		end
	end
	for index = 1, Layout.Count do
		rack(index)
	end
	UserInputService.JumpRequest:Connect(function()
		local typed = UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch
		if Gym.On and clock > 0.6 and not (typed and Phone.busy()) then
			Gym.stop()
		end
	end)
	UserInputService.InputBegan:Connect(function(input, used)
		if not used and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			Gym.tap()
		end
	end)
	Store.watch(function()
		if Gym.On then
			GymBar.fill()
		end
	end)
	me.CharacterRemoving:Connect(function()
		Gym.stop()
	end)
end

return Gym
