--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Layout = require(Shared.Pens)
local Rebirth = require(Shared.Rebirth)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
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
local Theme = require(script.Parent.UI.Theme)

type Rack = { Index: number, Tier: number, Owner: number, Part: MeshPart?, Folder: Folder, Name: TextLabel, Gain: TextLabel, Next: TextLabel, Sign: BillboardGui }
type Guest = { Clock: number, Index: number }

local Gym = { On = false, Hush = false }
local me = Players.LocalPlayer
local SCALE = Layout.Bar
local GRIP = 7.2 * SCALE
local TOP, HOLD = 0.42, 0.56
local LEAVE = 0.18
local folder = Instance.new("Folder")
folder.Name = "Gym"
folder.Parent = Workspace

local racks: { [number]: Rack } = {}
local guests: { [Player]: Guest } = {}
local cycle, clock, fast, away, reps = 0, 0, 0, 0, 0
local tapped, counted = false, false
local since = 0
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
	local made: Rack = { Index = index, Tier = 0, Owner = 0, Folder = home, Sign = gui, Name = Signs.line(gui, 0, 0.38, Theme.White), Gain = Signs.line(gui, 0.37, 0.35, Theme.Hand), Next = Signs.line(gui, 0.73, 0.27, Theme.White) }
	racks[index] = made
	return made
end

local function dress(item: Rack, tier: number, grew: boolean)
	if item.Part then
		item.Part:Destroy()
		item.Part = nil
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
	local name = "Bar" .. tier
	local part = Models.clone(name, SCALE)
	part.CastShadow = false
	part.CFrame = at * Models.offset(name, SCALE)
	part.Parent = item.Folder
	item.Part = part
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
	for _, side in { 1, -1 } do
		solid(at * CFrame.new(5.25 * SCALE * side, 6 * SCALE, 0), Vector3.new(2.6, 11 * SCALE, 2.6), blocks)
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
				item.Name.Text = Worlds.List[tier].Name .. " bar"
				item.Gain.Text = "+" .. Config.Train.Gain[tier] .. " Grip"
			end
		end
		item.Sign.Enabled = id == me.UserId and not Gym.On and not Gym.Hush
		if item.Sign.Enabled then
			local price = Config.Train.Price[tier + 1]
			item.Next.Text = if price then "Next: +" .. Config.Train.Gain[tier + 1] .. " for $" .. Util.short(price) else "Best bar"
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

local function hang(index: number, u: number, t: number): (CFrame, Pose.Pose)
	local pose = Pose.pull(u, t)
	local at = Layout.gym(index) * CFrame.new(0, GRIP + 0.12, 0)
	return at * CFrame.new(-Pose.grip(pose)), pose
end

function Gym.tap()
	if Gym.On then
		fast = clock + Config.Train.Quick
		tapped = true
	end
end

function Gym.begin()
	local index, character = me:GetAttribute("Pen"), me.Character
	if Gym.On or type(index) ~= "number" or not character then
		return
	end
	Gym.On = true
	cycle, clock, fast, away, reps, since, tapped, counted = 0, 0, 0, 0, 0, 0, false, false
	Net.send("Train", true)
	GymBar.show(true)
	Bubbles.begin()
	Audio.play("Grab", 1.1)
	local at = Layout.gym(index)
	Fx.burst("Dust", at * Vector3.new(0, 1, -3), 8, "ffffff");
	(Workspace.CurrentCamera :: Camera).CFrame = CFrame.lookAt(at * Vector3.new(9.6, 8.6, -8.6), at * Vector3.new(0, 6.2, 0))
end

function Gym.stop()
	if not Gym.On then
		return
	end
	Gym.On = false
	Net.send("Train", false)
	GymBar.show(false)
	Bubbles.stop()
	local index, character = me:GetAttribute("Pen"), me.Character
	if character and type(index) == "number" then
		Avatar.rest(character, Layout.gym(index) * CFrame.new(0, 3.1, -7))
		Avatar.free(character)
		Audio.play("Land", 1.15, 0.7)
	end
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
	cycle += dt / (if clock < fast then Config.Train.Quick else Config.Train.Beat)
	if cycle >= TOP and not counted then
		counted = true
		reps += 1
		since = 0
		local quick, tier = tapped, math.clamp((me:GetAttribute("Bar") :: any) or 1, 1, #Config.Train.Gain)
		tapped = false
		Net.send("Rep", quick)
		local bubble = Bubbles.kind()
		local times = if bubble then bubble.Times else 1
		local color = if bubble then bubble.Color else Worlds.List[tier].Color
		GymBar.rep(Config.Train.Gain[tier] * Rebirth.train((me:GetAttribute("Rebirths") :: any) or 0) * times, quick, if bubble then Util.hex(bubble.Color) else nil)
		Audio.play("Rep", (if quick then 1 + (reps % 6) * 0.035 else 0.94) + (times - 1) * 0.06)
		local at = Layout.gym(index)
		if bubble then
			Fx.burst("Spark", at * Vector3.new(0, GRIP, -1), 4 + times * 2, color)
			Flair.wave(at * CFrame.new(0, 1.4, 0), color, 12 + times * 2)
		end
		for _, side in { 1, -1 } do
			Fx.burst("Star", at * Vector3.new(side * 2, GRIP + 0.4, -0.6), if quick then 5 else 3, color)
		end
		if quick then
			Flair.wave(at * CFrame.new(0, 1.2, 0), color, 15)
		end
	end
	if cycle >= 1 then
		cycle -= 1
		counted = false
	end
	local root, pose = hang(index, curve(cycle), clock)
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
			local root, pose = hang(guest.Index, curve(guest.Clock / Config.Train.Beat % 1), guest.Clock)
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
		if Gym.On then
			GymBar.fill()
		end
	end
	if Gym.On then
		mine(dt)
	end
	theirs(dt)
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
		if Gym.On and clock > 0.6 then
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
