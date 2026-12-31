--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Intro = require(Shared.Intro)
local Rules = require(Shared.Tug)
local Util = require(Shared.Util)
local Avatar = require(script.Parent.Avatar)
local Beast = require(script.Parent.Beast)
local BigTail = require(script.Parent.BigTail)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Net = require(script.Parent.Net)
local Out = require(script.Parent.EventRunners)
local Pose = require(script.Parent.Pose)
local Signs = require(script.Parent.Signs)
local Audio = require(script.Parent.Sound)
local Store = require(script.Parent.Store)
local Theme = require(script.Parent.UI.Theme)
local TugBar = require(script.Parent.UI.TugBar)

type Brick = { Part: Part, At: Vector3, Size: Vector3 }
type Guest = { Beat: number, At: number, Lean: number, Seat: number, Fell: boolean }
type Show = {
	Id: string, Serial: number, Folder: Folder, Bricks: { Brick }, Rope: BigTail.Tail, Round: number, Fill: number, Risen: number, Open: number, Win: number?, Jolt: number,
	Beast: Beast.Beast?, Name: string, High: number, Born: boolean, Landed: boolean, Told: boolean, Gone: boolean, Title: TextLabel, Many: TextLabel, Sign: BillboardGui, Solid: boolean,
}

local TailTug = { On = false, Shown = false }
local me = Players.LocalPlayer
local HOLE = Rules.Hole
local CELL, THICK, LOOSE = 2, { 1.7, 2.2, 2.9 }, 2.6
local PULL, RISE, FLAT = 3.2, 0.9, 0.22
local POP, LAND, LEAVE = 0.12, 0.95, 4.4
local DIRT = { "8a5a34", "7a4d2b", "9a683e" }
local GRASS = { "56c83c", "48b532" }
local AWAY, SPEED = 0.35, 62
local now: Show? = nil
local guests: { [Player]: Guest } = {}
local tapped, away, sent, joined = -1, 0, 0, 0
local view, wide = 0, 5

local function brick(parent: Instance, at: Vector3, size: Vector3, color: string): Brick
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Material = Enum.Material.Plastic
	part.TopSurface = Enum.SurfaceType.Studs
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Color = Util.hex(color)
	part.Size = size
	part.CFrame = CFrame.new(at - Vector3.yAxis * 40)
	part.Parent = parent
	return { Part = part, At = at, Size = size }
end

local function mound(parent: Instance): { Brick }
	local list = {}
	local rng = Random.new(5)
	for x = -3, 3 do
		for z = -4, 4 do
			local far = math.sqrt((x / 3.6) ^ 2 + (z / 4.6) ^ 2)
			if far < 1 then
				local high = math.max(1, math.floor((1 - far * far) * 4.6 + rng:NextNumber(0, 0.9))) * CELL
				local at = HOLE + Vector3.new(x * CELL + 3, 0, z * CELL)
				local low = if math.abs(z) <= 1 and x <= 1 then 5 else 0
				if low > 0 then
					high = math.max(high, 7)
				end
				table.insert(list, brick(parent, at + Vector3.yAxis * ((high + low) / 2), Vector3.new(CELL, high - low, CELL), DIRT[rng:NextInteger(1, #DIRT)]))
				if high >= 4 then
					table.insert(list, brick(parent, at + Vector3.yAxis * (high + 0.3), Vector3.new(CELL, 0.6, CELL), GRASS[rng:NextInteger(1, #GRASS)]))
				end
			end
		end
	end
	local dark = brick(parent, HOLE + Vector3.new(4, 2.5, 0), Vector3.new(0.4, 5, 6), "1d120c")
	dark.Part.TopSurface = Enum.SurfaceType.Smooth
	table.insert(list, dark)
	return list
end

local function create(id: string): Show
	local folder = Instance.new("Folder")
	folder.Name = "TailTug"
	folder.Parent = Workspace
	local sign = Signs.bill(HOLE + Vector3.new(3, 12, 0), 13, 4.4, 130, folder, 22)
	return {
		Id = id, Serial = tonumber(id) or 0, Folder = folder, Bricks = mound(folder), Rope = BigTail.new(folder), Round = 0, Fill = 0, Risen = 0, Open = 1, Win = nil, Jolt = 0,
		Beast = nil, Name = "Pig", High = 4, Born = false, Landed = false, Told = false, Gone = false, Sign = sign, Title = Signs.line(sign, 0, 0.5, Theme.White), Many = Signs.line(sign, 0.5, 0.5, Theme.Hand), Solid = false,
	}
end

local function drop(show: Show)
	if show.Beast then
		show.Beast:free()
		show.Beast.Folder.Parent = nil
		show.Beast = nil
	end
end

local function clean(show: Show)
	drop(show)
	if show.Win == nil and show.Round > 0 then
		Fx.burst("Dust", HOLE + Vector3.new(0, 3, 0), 14, "c79a68")
		Audio.at("Slide", HOLE, 160, 0.7)
	end
	show.Folder:Destroy()
end

local function dig(show: Show, dt: number)
	local up = Util.toward(show.Risen, 1, dt / RISE)
	local open = Util.approach(show.Open, if show.Win then FLAT else 1, 14, dt)
	local jolt = math.max(0, show.Jolt - dt * 4)
	if up == show.Risen and math.abs(open - show.Open) < 0.002 and jolt == show.Jolt then
		return
	end
	show.Risen, show.Open, show.Jolt = up, open, jolt
	local rise = 1 - (1 - up) ^ 3
	for index, item in show.Bricks do
		local shake = if jolt > 0 then math.sin(index * 7.3 + jolt * 30) * 0.12 * jolt else 0
		local low = item.At.Y - item.Size.Y / 2
		local tall = item.Size.Y * (if item.Size.Y > 1 then open else 1)
		item.Part.Size = Vector3.new(item.Size.X, tall, item.Size.Z)
		item.Part.CFrame = CFrame.new(item.At.X, (low * open + tall / 2 + shake) - (1 - rise) * 12, item.At.Z)
	end
end

local function solid(show: Show)
	local body = me.Character and me.Character.PrimaryPart
	if show.Solid or show.Risen < 1 or not body or ((body.CFrame.Position - HOLE - Vector3.new(3, 0, 0)) * Vector3.new(1, 0, 1)).Magnitude < 13 then
		return
	end
	show.Solid = true
	for _, item in show.Bricks do
		item.Part.CanCollide = true
	end
end

local girth = 2
local function lean(guest: Guest): number
	local age = os.clock() - guest.At
	local goal = if age < 0.12 then age / 0.12 elseif age < 0.34 then 1 else math.max(0.12, 1 - (age - 0.34) / 0.5)
	return goal
end

local function stand(seat: number, back: number, pose: Pose.Pose, tilt: number): CFrame
	local at = Rules.seat(seat)
	local side = (math.abs(at.Z - HOLE.Z) + girth * 0.42) * math.sign(at.Z - HOLE.Z)
	local floor = CFrame.new(at.X - back, 0, HOLE.Z + side) * at.Rotation * CFrame.Angles(tilt, 0, 0)
	return floor * CFrame.new(0, -Pose.sole(pose), 0)
end

local height, reach = 2.5, HOLE.X - 5
local function act(show: Show, player: Player, guest: Guest, t: number?, clock: number)
	local character = player.Character
	if not character then
		return
	end
	local back = PULL * show.Fill
	if t then
		local fall = math.clamp(t / 0.32, 0, 1)
		local slide = back + 2.6 * (1 - (1 - fall) ^ 2)
		if t < 2.2 then
			local pose = Pose.mix(Pose.heave(1, clock), Pose.sit(clock), fall)
			Avatar.set(character, stand(guest.Seat, slide, pose, 0.1 * fall) * CFrame.new(0, math.sin(fall * math.pi) * 0.9, 0), pose)
		else
			local pose = Pose.mix(Pose.sit(clock), Pose.cheer(clock + guest.Seat), math.clamp((t - 2.2) / 0.25, 0, 1))
			Avatar.set(character, stand(guest.Seat, slide, pose, 0), pose)
		end
		if not guest.Fell and fall >= 1 then
			guest.Fell = true
			Fx.burst("Dust", Rules.seat(guest.Seat).Position - Vector3.new(slide, 2.8, 0), 6, "e9cf9a")
		end
		return
	end
	guest.Fell = false
	guest.Lean += (lean(guest) - guest.Lean) * 0.5
	local k = guest.Lean
	local pose = Pose.heave(k, clock)
	local root = stand(guest.Seat, back + k * 0.5, pose, 0.12 + k * 0.32)
	Avatar.set(character, root, pose)
	height += ((root * Pose.grip(pose)).Y - height) * 0.3
end

local function crew(show: Show, t: number?)
	local clock = os.clock()
	for _, player in Players:GetPlayers() do
		local seat = player:GetAttribute("Tugging")
		local guest = guests[player]
		if type(seat) == "number" and player.Character then
			if not guest then
				guest = { Beat = -1, At = 0, Lean = 0, Seat = seat, Fell = false }
				guests[player] = guest
			end
			guest.Seat = seat
			local beat = player:GetAttribute("TugPull")
			if player ~= me and type(beat) == "number" and beat ~= guest.Beat then
				guest.Beat, guest.At = beat, clock
			end
			act(show, player, guest, t, clock)
		end
	end
end

local function loose()
	for player, _ in guests :: { [Player]: Guest } do
		if player.Parent == nil then
			guests[player] = nil
		elseif not player:GetAttribute("Tugging") then
			guests[player] = nil
			local character = player.Character
			if character and not player:GetAttribute("Running") then
				local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					local flat = root.CFrame.LookVector * Vector3.new(1, 0, 1)
					Avatar.rest(character, CFrame.lookAlong(Vector3.new(root.CFrame.X, 3.1, root.CFrame.Z), if flat.Magnitude > 0.1 then flat.Unit else Vector3.xAxis))
				end
				Avatar.free(character)
			end
		end
	end
end

local function run(show: Show, at: Vector3)
	local beast = show.Beast :: Beast.Beast
	show.Beast = nil
	local pack = Instance.new("Model")
	pack.Name = "TugRunner"
	beast.Folder.Parent = pack
	pack.Parent = Workspace
	beast.Stroll = false
	beast:face("Run");
	(Out :: any).add(pack, at, Workspace:GetServerTimeNow(), SPEED, 0, function(cf: CFrame, delta: number, _, speed: number)
		beast:pose(cf, speed, 0, 0, delta)
	end, function()
		beast:free()
		beast.Folder.Parent = nil
		pack:Destroy()
	end)
end

local function finale(show: Show, t: number, dt: number)
	if show.Gone then
		return
	end
	if t >= POP and not show.Born then
		show.Born = true
		show.Rope:hide()
		local beast = Beast.new(show.Name, 1, show.Folder)
		beast:resize(show.High / math.max(beast.High / beast.Scale, 0.1))
		beast:fade(0, 1)
		beast:face("Wake")
		show.Beast = beast
		Fx.burst("Dust", HOLE + Vector3.new(0, 4, 0), 22, "c79a68")
		Fx.burst("Star", HOLE + Vector3.new(0, 6, 0), 16, "ffe36b")
		Audio.at("Pop", HOLE, 170, 1, 0.8)
		Audio.at("Smash", HOLE, 170, 0.5)
		if TailTug.On then
			Fx.shake(0.5)
		end
	end
	local beast = show.Beast
	if not beast then
		return
	end
	local rest = HOLE + Vector3.new(2 + beast.Long / 2, 1, 0)
	local u = math.clamp((t - POP) / (LAND - POP), 0, 1)
	local hop = if t > LAND then math.max(0, math.sin((t - LAND) * 5.2)) * math.max(0, 1 - (t - LAND) / 2.4) * math.min(show.High * 0.16, 1.4) else 0
	local at = HOLE + (rest - HOLE) * u + Vector3.yAxis * ((8 + show.High * 0.6) * 4 * u * (1 - u) + hop)
	local turn = (1 - u) * math.pi * 2
	if t >= LAND and not show.Landed then
		show.Landed = true
		beast:face("Idle")
		beast:roar()
		Fx.burst("Dust", rest, 16, "c79a68")
		Fx.burst("Confetti", rest + Vector3.yAxis * (show.High + 3), 40)
		Flair.wave(CFrame.new(rest + Vector3.yAxis * 0.4), "ffe36b", 26)
		Audio.at("Stomp", rest, 170, if show.High > 6 then 0.8 else 0.4, if show.High > 6 then 0.9 else 1.4)
		Audio.call(show.Name, rest, 200, 0.9)
		if TailTug.On then
			Audio.play("New", 1.05, 0.8)
		end
	end
	if t >= Rules.Show - 1.4 or t >= LEAVE then
		show.Gone = true
		run(show, rest * Vector3.new(1, 0, 1))
		return
	end
	beast:pose(CFrame.lookAlong(at, Vector3.new(-1, 0, 0)) * CFrame.Angles(0, turn, 0), 0, 0, 0, dt)
end

function TailTug.near(): boolean
	local show, body = now, me.Character and me.Character.PrimaryPart
	if not show or not body or show.Win or show.Risen < 1 or not Intro.on(Store.Profile, "Shop") then
		return false
	end
	return ((body.CFrame.Position - Rules.Site) * Vector3.new(1, 0, 1)).Magnitude <= Rules.Reach
end

function TailTug.join()
	if now and not TailTug.On and os.clock() - sent > 0.6 then
		sent = os.clock()
		Net.send("TugIn", now.Id)
	end
end

function TailTug.leave()
	if TailTug.On then
		Net.send("TugOut")
		me:SetAttribute("Tugging", nil)
		TailTug.On = false
		TugBar.show(false)
		Signs.hush(nil)
		loose()
	end
end

function TailTug.tap()
	local show = now
	local start = Workspace:GetAttribute("TugStart")
	if not show or not TailTug.On or show.Win or type(start) ~= "number" then
		return
	end
	local beat, gap = Rules.beat(Workspace:GetServerTimeNow(), start)
	if beat < 0 or beat <= tapped then
		return
	end
	tapped = beat
	Net.send("TugPull", show.Id)
	local guest = guests[me]
	if guest then
		guest.At = os.clock()
	end
	show.Jolt = 1
	local good = Rules.good(gap)
	TugBar.say(if good then "HEAVE!" else "Wait for the ring!", good)
	Audio.play(if good then "Rep" else "Step", if good then 0.9 + show.Fill * 0.4 else 0.9)
	if good then
		Fx.burst("Dust", Rules.seat(if guest then guest.Seat else 1).Position - Vector3.new(PULL * show.Fill, 2.8, 0), 4, "e9cf9a")
	end
end

local function mine(show: Show, dt: number)
	local on = me:GetAttribute("Tugging") ~= nil
	view = Util.toward(view, if on then 1 else 0, dt * 2.2)
	wide = Util.approach(wide, if show.Win then show.High else 5, 3, dt)
	if on ~= TailTug.On then
		TailTug.On = on
		TugBar.show(on)
		Signs.hush(if on then show.Folder else nil)
		away, joined = 0, os.clock()
		if on then
			tapped = -1
			Audio.play("Grab", 1.1)
		end
	end
	if not on then
		return
	end
	local humanoid = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
	away = if humanoid and humanoid.MoveDirection.Magnitude > 0.5 then away + dt else 0
	if away > AWAY and os.clock() - joined > 0.8 then
		TailTug.leave()
		return
	end
	local start = Workspace:GetAttribute("TugStart")
	TugBar.show(show.Win == nil)
	TugBar.fill(show.Fill, math.max(show.Round, 1))
	if type(start) == "number" then
		local beat, gap = Rules.beat(Workspace:GetServerTimeNow(), start)
		TugBar.beat(gap, show.Win == nil and beat >= 0, tapped >= beat)
	end
end

function TailTug.step(dt: number)
	local id = Workspace:GetAttribute("TugId") :: any
	if now and now.Id ~= id then
		clean(now)
		now = nil
	end
	if not now and type(id) == "string" then
		now = create(id)
		Audio.at("Rumble", HOLE, 200, 0.5, 1.2)
		Fx.burst("Dust", HOLE + Vector3.new(0, 1, 0), 18, "c79a68")
	end
	local show = now
	if not show then
		view = Util.toward(view, 0, dt * 2.2)
		if TailTug.On then
			TailTug.On = false
			TugBar.show(false)
			Signs.hush(nil)
		end
		loose()
		return
	end
	local round = (Workspace:GetAttribute("TugRound") or 0) :: any
	if round > 0 and round ~= show.Round then
		drop(show)
		show.Round, show.Fill, show.Win, show.Born, show.Landed, show.Told, show.Gone = round, 0, nil, false, false, false, false
		show.Name, show.High = Rules.animal(show.Serial, round)
		girth = THICK[round] or 2
		show.Rope:dress(show.Name, girth)
		tapped = -1
		Fx.burst("Dust", HOLE + Vector3.new(-3, 2, 0), 10, "c79a68")
	end
	local win = Workspace:GetAttribute("TugWin")
	show.Win = if type(win) == "number" then win else nil
	TailTug.Shown = show.Win ~= nil
	show.Fill += ((if show.Win then 1 else (Workspace:GetAttribute("TugFill") or 0) :: any) - show.Fill) * math.min(1, dt * 8)
	dig(show, dt)
	solid(show)
	local t = if show.Win then Workspace:GetServerTimeNow() - show.Win else nil
	mine(show, dt)
	crew(show, t)
	loose()
	if t then
		finale(show, t, dt)
	end
	if show.Round > 0 and (not t or t < POP) and show.Risen > 0.6 then
		local back = PULL * show.Fill
		local last, latest = HOLE.X - 5, 0
		for _, guest in guests do
			last = math.min(last, Rules.seat(guest.Seat).X - LOOSE)
			latest = math.max(latest, guest.At)
		end
		reach = Util.approach(reach, last, 5, dt)
		show.Rope:draw(HOLE + Vector3.new(3, 0, 0), height, reach - back, os.clock(), (os.clock() - latest) * 2.6, if next(guests) then 1 else 0.8)
	end
	show.Sign.Enabled = not TailTug.On
	show.Title.Text = if t and t > LAND then "It was" else "What is on this tail?"
	show.Many.Text = if t and t > LAND then Util.article(Animals.ByName[show.Name].Show) .. "!" else math.floor(show.Fill * 100 + 0.5) .. "%"
	show.Sign.StudsOffsetWorldSpace = Vector3.yAxis * (if t and t > POP then math.max(0, show.High - 9) else 0)
end

local function shot()
	local camera = Workspace.CurrentCamera
	if not camera or view <= 0 or me:GetAttribute("Running") or camera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local far = 1 + math.max(wide - 5, 0) * 0.045
	local aim = HOLE + Vector3.new(-9, 1.2 + wide * 0.3, 0)
	local goal = CFrame.lookAt(aim + Vector3.new(-14, 7.4, 17) * far, aim)
	camera.CFrame = camera.CFrame:Lerp(goal, view * view * (3 - 2 * view))
end

function TailTug.start()
	TugBar.Leave = TailTug.leave
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB then
			TailTug.leave()
		end
	end)
	RunService:BindToRenderStep("TailTugShot", Enum.RenderPriority.Camera.Value + 3, shot)
	UserInputService.JumpRequest:Connect(function()
		if TailTug.On and os.clock() - joined > 0.8 then
			TailTug.tap()
		end
	end)
	UserInputService.InputBegan:Connect(function(input, used)
		if not used and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			TailTug.tap()
		end
	end)
	me.CharacterRemoving:Connect(TailTug.leave)
end

return TailTug
