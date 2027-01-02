--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Grip = require(Shared.Grip)
local Intro = require(Shared.Intro)
local Data = require(Shared.Data.World) :: any
local Layout = require(Shared.Pens)
local Potions = require(Shared.Potions)
local Stampede = require(Shared.Stampede)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Beast = require(script.Parent.Beast)
local Board = require(script.Parent.Board)
local Camera = require(script.Parent.Camera)
local Crate = require(script.Parent.Crate)
local Fit = require(script.Parent.Fit)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Guard = require(script.Parent.Guard)
local Guide = require(script.Parent.Guide)
local Gym = require(script.Parent.Gym)
local Lobby = require(script.Parent.Lobby)
local Marks = require(script.Parent.Marks)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Lab = require(script.Parent.Lab)
local ChampPanel = require(script.Parent.UI.Champ)
local LabPanel = require(script.Parent.UI.Lab)
local Nest = require(script.Parent.Nest)
local Net = require(script.Parent.Net)
local Others = require(script.Parent.Others)
local Input = require(script.Parent.Input)
local Pen = require(script.Parent.Pen)
local RoadView = require(script.Parent.RoadView)
local Run = require(script.Parent.Run)
local Rifts = require(script.Parent.Rifts)
local Signs = require(script.Parent.Signs)
local Audio = require(script.Parent.Sound)
local Stage = require(script.Parent.Stage)
local Store = require(script.Parent.Store)
local Unlocks = require(script.Parent.Unlocks)
local Eggs = require(script.Parent.UI.Eggs)
local Events = require(script.Parent.UI.Events)
local Full = require(script.Parent.UI.Full)
local Goal = require(script.Parent.UI.Goal)
local Haul = require(script.Parent.UI.Haul)
local Menu = require(script.Parent.UI.Menu)
local Kit = require(script.Parent.UI.Kit)
local Modal = require(script.Parent.UI.Modal)
local Nudge = require(script.Parent.UI.Nudge)
local PetInfo = require(script.Parent.UI.PetInfo)
local Pets = require(script.Parent.UI.Pets)
local Result = require(script.Parent.UI.Result)
local Rebirth = require(script.Parent.UI.Rebirth)
local Reveal = require(script.Parent.UI.Reveal)
local Riders = require(script.Parent.UI.Riders)
local Shop = require(script.Parent.UI.Shop)
local Theme = require(script.Parent.UI.Theme)
local GymParty = require(script.Parent.GymParty)
local Heist = require(script.Parent.Heist)
local Invite = require(script.Parent.UI.Invite)
local PetRace = require(script.Parent.PetRace)
local Banner = require(script.Parent.UI.Banner)
local TailTug = require(script.Parent.TailTug)
local Spot = require(script.Parent.UI.Spot)
local Toast = require(script.Parent.UI.Toast)
local Wipe = require(script.Parent.UI.Wipe)

local Hub = { Fine = false }
local me = Players.LocalPlayer
local GRAB, SHUT, CLOSE = 22, 13, 11
local LINE = Data.Hub.line
local told = 0
local WAIT = 3.2
local RISE = 3.4
local ROAD = CFrame.new(0, 3.2, 47)
local FACE = CFrame.new(0, 3.2, 1.5)
local STAND = Lobby.spot("Podium")[6]
local STATUE = Lobby.base(Lobby.spot("Podium")) * CFrame.new(0, 4 * STAND, 0)
local SCALE = Lobby.spot("PortalSnow")[6]

local folder = Instance.new("Folder")
folder.Name = "HubLive"
folder.Parent = Workspace

type Zone = { Name: string, Text: string, Paint: string, Icon: string, Host: number, Pitch: number, Open: () -> (), In: boolean, Seen: boolean }
type Gate = { World: number, At: CFrame, Beast: Beast.Beast?, Title: TextLabel, Line: TextLabel, Board: BillboardGui, Name: string, Shut: MeshPart?, Mouth: CFrame }
local gates: { Gate } = {}
local statue: Beast.Beast?
local statueLine: TextLabel?
local clock = 0
local nap = 0

local function root(): BasePart?
	local character = me.Character
	return if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end

local function near(at: Vector3): number
	local part = root()
	return if part then ((part.CFrame.Position - at) * Vector3.new(1, 0, 1)).Magnitude else math.huge
end

local function within(name: string): boolean
	local spot, part = Data.Hub.spots[name], root()
	if not part or not spot then
		return false
	end
	local at = part.CFrame.Position
	return math.abs(at.X - spot.x) < spot.w and math.abs(at.Z - spot.z) < spot.d
end

local zones: { Zone } = {
	{ Name = "Gloves", Text = "Shop", Paint = "Pink", Icon = "GloveCowboy", Host = 1, Pitch = 0.8, In = false, Seen = false, Open = function()
		Shop.open("Gloves")
	end },
	{ Name = "Trade", Text = "Sell", Paint = "Blue", Icon = "Tag", Host = 2, Pitch = 1.25, In = false, Seen = false, Open = function()
		Pets.sell()
	end },
}

local function watch()
	local free = Run.State == "Hub" and Menu.free()
	for _, zone in zones do
		zone.In = within(zone.Name)
		if not zone.In then
			zone.Seen = false
		elseif free and not zone.Seen then
			zone.Seen = true
			Lobby.greet(zone.Host)
			Audio.play("Hello", zone.Pitch)
			zone.Open()
			return
		end
	end
end

local function build()
	for index, world in Worlds.List do
		local at, mouth, high = CFrame.new(0, 0, 30), CFrame.new(), 13
		if index > 1 then
			local gate = Data.Hub.gates[world.Name]
			mouth = CFrame.new(gate.x, 0, gate.z) * CFrame.Angles(0, math.rad(gate.yaw), 0)
			at = CFrame.new(mouth * Vector3.new(0, 0, -13)) * CFrame.Angles(0, math.rad(gate.yaw) + math.pi, 0)
			high = 27 * SCALE
		end
		local gui = Signs.bill(if index == 1 then at.Position + Vector3.new(0, high, 0) else mouth * Vector3.new(0, high, -6), 13, 3.9, 62, folder, nil, 46)
		Signs.drop(gui, 9 * SCALE)
		local title = Signs.line(gui, 0, 0.6, Theme.White)
		local line = Signs.line(gui, 0.6, 0.4, Theme.Gold)
		gates[index] = { World = index, At = at, Title = title, Line = line, Board = gui, Name = "", Mouth = mouth }
	end
	gates[1].Board.Enabled = false
	local gui = Signs.bill(STATUE.Position + Vector3.new(0, 15.5 * STAND, 0), 10, 2.9, 66, folder, nil, 46)
	local top = Signs.line(gui, 0, 0.52, Theme.Gold)
	top.Text = "Animal of the Day"
	statueLine = Signs.line(gui, 0.52, 0.42, Theme.White)
end

local function refresh()
	local profile, offers = Store.Profile, Store.Offers
	if not profile then
		return
	end
	if Run.State == "Run" or Run.State == "Follow" then
		return
	end
	for index, gate in gates do
		local world = Worlds.List[index]
		local lock = Rifts.locked(index)
		local open = index == 1 or (profile.Best >= world.From and not lock)
		gate.Title.Text = world.Show
		gate.Title.TextColor3 = Util.hex(world.Color):Lerp(Theme.White, 0.42)
		local need = Grip.ready(index)
		local able = profile.Max >= need
		gate.Line.Text = if open and profile.Max < Grip.gate(index) then "Needs " .. Util.short(Grip.gate(index)) .. " grip" elseif open then (if able then "Ready! " else "Best at ") .. Util.short(need) .. " grip" elseif lock and profile.Best >= Worlds.List[index - 1].From then "Needs Rebirth " .. lock else "Reach " .. Util.comma(world.From) .. " m"
		gate.Line.TextColor3 = if not open then Theme.Gold elseif able then Theme.Cash else Theme.Bad
		if index > 1 and not open and not gate.Shut then
			local boards = Models.clone("Shut", SCALE)
			boards.CFrame = gate.Mouth * CFrame.new(0, SCALE, -0.6) * Models.offset("Shut", SCALE)
			boards.Parent = folder
			gate.Shut = boards
		elseif open and gate.Shut then
			gate.Shut:Destroy()
			gate.Shut = nil
		end
		local offer = if offers then offers[index] else nil
		local want = if open and offer then offer.Name .. offer.Variant else ""
		if gate.Name ~= want then
			if gate.Beast then
				gate.Beast:free()
				gate.Beast = nil
			end
			gate.Name = want
			if want ~= "" and offer then
				local beast = Beast.new(offer.Name, offer.Variant, folder)
				beast:face("Sleep")
				beast.Fold = 1
				gate.Beast = beast
			end
		end
	end
	if not statue then
		local info = Animals.ByName[profile.Gold]
		local beast = Beast.new(profile.Gold, 2, folder, Fit.scale(profile.Gold, 16 * STAND, 12.5 * STAND, 11.5 * STAND))
		beast:face("Run")
		statue = beast
		if statueLine then
			statueLine.Text = info.Show .. "  5x Golden"
		end
	end
end

local asking = ""
local stood = 0
local function choose()
	if not Menu.free() or Run.State ~= "Hub" or PetRace.On then
		asking = ""
		return
	end
	if Gym.On then
		asking = "Gym"
		Menu.ask("Pull!", "Orange", "PullUp", Gym.tap)
		return
	end
	if TailTug.On and TailTug.Shown then
		asking = ""
		Menu.ask()
		return
	end
	if TailTug.On or TailTug.near() then
		asking = "Tug"
		Menu.ask(if TailTug.On then "Heave!" else "Grab the tail", "Orange", "Grip", if TailTug.On then TailTug.tap else TailTug.join)
		return
	end
	if Heist.near() then
		asking = "Heist"
		Menu.ask("Grab egg", "Yellow", "EggGolden", Heist.grab)
		return
	end
	local best, pick = GRAB, nil
	for _, gate in gates do
		if gate.Beast then
			local far = near(gate.At.Position)
			if far < best then
				best, pick = far, gate
			end
		end
	end
	local body = me.Character and me.Character.PrimaryPart
	local edge = if body then body.CFrame.Position else nil
	if edge and edge.Z < LINE + 7 and math.abs(edge.X) < 42 then
		if not pick and gates[1].Beast then
			pick = gates[1]
		end
		if edge.Z < LINE + 2.2 and os.clock() - told > 9 then
			told = os.clock()
			Toast.say("Grab a tail to hit the road")
		end
	end
	if pick then
		asking = "Gate" .. pick.World
		local index = pick.World
		stood = if Store.Profile.Runs == 0 and near(pick.At.Position) < CLOSE then stood + 0.1 else 0
		if stood > WAIT then
			stood = 0
			Run.begin(index)
			return
		end
		if Store.Profile.Max < Grip.gate(index) then
			Menu.ask("Needs " .. Util.short(Grip.gate(index)) .. " grip", "Grey", "Lock", function()
				Run.begin(index)
			end)
			return
		end
		local weak = index > 1 and Store.Profile.Max < Grip.need(Worlds.List[index].From)
		if weak and os.clock() - told > 30 then
			told = os.clock()
			Toast.say("Weak grip! It runs out fast here until you have " .. Util.short(Grip.need(Worlds.List[index].From)), true)
		end
		Menu.ask(if weak then "Hard! Grab" else "Grab!", if weak then "Orange" else "Lime", "Hand", function()
			Run.begin(index)
		end)
		return
	end
	for _, gate in gates do
		if gate.Shut and near(gate.At.Position) < SHUT then
			asking = ""
			local lock = Rifts.locked(gate.World)
			local far = Worlds.List[gate.World].From
			local ridden = Store.Profile.Best >= Worlds.List[gate.World - 1].From
			Menu.ask(if lock and ridden then "Needs Rebirth " .. lock else "Reach " .. Util.comma(far) .. " m", "Grey", "Lock", function()
				Audio.play("No")
				Toast.say(if lock and ridden then "You have " .. Store.Profile.Rebirths .. " of " .. lock .. " rebirths" else "Reach " .. Util.comma(far) .. " m in one ride", true)
			end)
			return
		end
	end
	for _, zone in zones do
		if zone.In then
			asking = zone.Name
			Menu.ask(zone.Text, zone.Paint, zone.Icon, zone.Open)
			return
		end
	end
	local here = root()
	if here and Lab.far(here.CFrame.Position) < Potions.Reach then
		asking = "Lab"
		Menu.ask(if Lab.on() then "Potions" else "Needs Rebirth " .. Potions.Births, if Lab.on() then "Purple" else "Grey", if Lab.on() then "Cauldron" else "Lock", function()
			LabPanel.open()
		end)
		return
	end
	if within("Cannon") then
		asking = "Cannon"
		local riders = Others.riders()
		local id = if #riders == 1 then riders[1].Id else nil
		local player = if id then Players:GetPlayerByUserId(id) else nil
		if player and id then
			Menu.ask("Join " .. player.DisplayName, "Orange", "Friends", function()
				Run.follow(id)
			end)
		elseif #riders > 1 then
			Menu.ask("Ride together", "Orange", "Friends", Riders.open)
		else
			Menu.ask("Nobody is riding", "Grey", "Friends", function()
				Audio.play("No")
			end)
		end
		return
	end
	asking = ""
	local mine = Pen.mine()
	local part = root()
	local slots = Store.Profile.Slots
	local price = Layout.price(slots)
	if part and Nest.far(part.CFrame.Position) < Nest.Reach and Store.Profile.Egg then
		local due = Eggs.due()
		if due then
			Menu.ask("Hatch!", "Yellow", due, Eggs.hatch)
			return
		elseif Eggs.left() then
			Menu.ask("Egg nest", "Teal", Store.Profile.Egg.Key, Eggs.open)
			return
		end
	end
	if mine and price and Input.Kind == "Pad" and near(Layout.sign(mine)) < 7 then
		Menu.ask("Upgrade pen " .. Util.short(price), if Store.coins() >= price then "Lime" else "Grey", "Up", Pets.build)
		return
	end
	if mine and near(Layout.gym(mine).Position) < Layout.Ring then
		Menu.ask("Train", "Orange", "Dumbbell", Gym.begin)
		return
	end
	if mine and part and Layout.inside(mine, slots, part.CFrame.Position) then
		Menu.ask("My pets", "Teal", "PawHeart", function()
			Pets.open()
		end)
		return
	end
	Menu.ask(nil)
end

local function scene(dt: number)
	clock += dt
	nap -= dt
	local puff = nap <= 0
	if puff then
		nap = 1.1
	end
	local snore = math.huge
	for _, gate in gates do
		local beast = gate.Beast
		if beast then
			beast:pose(gate.At, 0, 0, 0, dt)
			snore = math.min(snore, near(gate.At.Position))
			if puff and near(gate.At.Position) < 90 then
				Fx.burst("Sleep", beast.Head.Position + Vector3.new(0, 1.5, 0), 1)
			end
		end
	end
	Audio.loop("Snore", if Run.State == "Hub" then math.clamp(1.15 - snore / 34, 0, 1) else 0)
	if statue then
		statue:pose(STATUE * CFrame.Angles(0, clock * 0.6, 0), 9, 0, 0, dt)
		if puff then
			Fx.burst("Glow", STATUE.Position + Vector3.new(math.random(-3, 3), math.random(1, 6), math.random(-3, 3)), 2, "ffe27a")
		end
	end
end

local function guide(dt: number)
	if Run.State == "Hub" and Menu.free() and not PetRace.On then
		local spot, target = nil, nil
		for _, gate in gates do
			if gate.Beast and near(gate.At.Position) < 26 then
				spot, target = gate.At, gate.Beast
			end
		end
		if not target and not Gym.On and (Guide.Step == "Grab" or Guide.Step == "Ride") then
			target = gates[1].Beast
		end
		if spot then
			Marks.ring(spot * CFrame.new(0, 0.3, 0), string.sub(asking, 1, 4) == "Gate", true, dt)
		else
			Marks.ring(CFrame.new(0, -4000, 0), false, true, dt)
		end
		Marks.target(target, true, true, nil, nil, dt, spot == nil)
		if target and Guide.Step == "Grab" and Store.Profile.Runs == 0 and not Reveal.shown() then
			Spot.aim(target)
		end
	else
		Marks.hide()
	end
	local part = root()
	Guide.step(if Run.State == "Hub" and part and not TailTug.On and not PetRace.On and not Banner.Held.Heist then part.CFrame.Position else nil, dt)
end

local function nest(dt: number)
	local part = root()
	Nest.step(if part then part.CFrame.Position else nil, dt)
	Lab.step(if part then part.CFrame.Position else nil, dt)
end

local function step(dt: number)
	Guard.run("Lobby", Lobby.step, dt)
	Guard.run("Pen", Pen.step, dt)
	Gym.Hush = Guide.Step ~= ""
	Guard.run("Gym", Gym.step, dt)
	Guard.run("Tug", TailTug.step, dt)
	Guard.run("Race", PetRace.step, dt)
	Guard.run("Heist", Heist.step, dt)
	Guard.run("Party", GymParty.step)
	Guard.run("Invite", Invite.step)
	Guard.run("Nest", nest, dt)
	Guard.run("Goal", Goal.step, dt)
	Guard.run("Scene", scene, dt)
	Guard.run("Guide", guide, dt)
	Guard.run("Others", Others.step, Run.road(), -60, dt)
	Guard.run("Road", RoadView.step, 0, dt)
	if Run.State == "Result" and not Guard.run("Crate", Crate.step, dt) then
		Guard.run("Bail", Crate.bail)
	end
	Guard.run("Fx", Fx.step, dt)
	Guard.run("Flair", Flair.step, dt)
	Guard.run("Mover", Mover.flush)
	Guard.run("RoadSync", RoadView.sync, Run.road(), 0, {})
end

local function door(): CFrame
	local best = if Store.Profile then Store.Profile.Best else 0
	for index = #gates, 2, -1 do
		if best >= Worlds.List[index].From and not Rifts.locked(index) and Store.Profile.Max >= Grip.need(Worlds.List[index].From) * (if Store.Profile.Runs < 7 then 2 else 1) then
			return gates[index].Mouth * CFrame.new(0, 3.2, -24) * CFrame.Angles(0, math.pi, 0)
		end
	end
	return ROAD
end

local jumped = 0
local function jump(goal: CFrame)
	local part = root()
	if not part or os.clock() - jumped < 0.8 or Run.State ~= "Hub" or PetRace.On then
		return
	end
	jumped = os.clock()
	Gym.stop()
	TailTug.leave()
	Fx.burst("Ring", part.CFrame.Position, 12)
	Flair.wave(CFrame.new(part.CFrame.Position - Vector3.new(0, 2.7, 0)), "ffffff", 16)
	local character = me.Character :: Model
	character:PivotTo(goal)
	Audio.play("Swoosh", 1.25, 0.7)
	Audio.play("Leap", 1.2)
	Fx.burst("Ring", goal.Position, 12)
	Flair.wave(CFrame.new(goal.Position - Vector3.new(0, 2.7, 0)), "ffffff", 16)
	local look = goal.LookVector;
	(Workspace.CurrentCamera :: Camera).CFrame = CFrame.lookAt(goal.Position - look * 15 + Vector3.new(0, 7, 0), goal.Position + look * 6)
end

local function go(name: string)
	local mine = Pen.mine()
	local goal = door()
	if name == "PEN" and mine then
		goal = Layout.stand(mine)
	elseif name == "SHOP" or name == "SELL" then
		local spot = Data.Hub.spots[if name == "SHOP" then "Gloves" else "Trade"]
		goal = CFrame.new(spot.x, 0, spot.z) * FACE
		for _, zone in zones do
			zone.Seen = false
		end
	end
	jump(goal)
end

local function rest()
	local mine = Pen.mine()
	local at = if mine then Layout.at(mine) else CFrame.new(0, 0, 64)
	Camera.cut()
	Camera.step({ Eye = at * Vector3.new(4, 13, -20), Aim = at * Vector3.new(0, 2, 12), Fov = 62, Rate = 6 }, 0.016, Vector3.zero)
end

local function arrive(result: any, world: number, guest: boolean)
	if guest or not result.List or #result.List == 0 then
		rest()
		Result.show(result, world, true)
		Run.music()
		return
	end
	local fresh: { [string]: boolean } = {}
	for _, row in result.New or {} do
		fresh[row[1] .. row[2]] = true
	end
	for _, item in result.List do
		item.New = fresh[item.Pet.Name .. item.Pet.Variant] == true
	end
	local list = Crate.sift(result.List)
	if #list == 0 then
		rest()
		Haul.show(result.List, {})
		Result.show(result, world, false)
		Run.music()
		return
	end
	Crate.play(list, function()
		Result.show(result, world, false)
		Run.music()
	end, Crate.rest(result.List, list))
end

local function present(row: any)
	local pet = row and row.Pet
	if not pet then
		return
	end
	Pen.Hide[pet.Id] = true
	local on = Run.stage(function()
		Crate.play({ row }, Run.home)
	end)
	if not on then
		Pen.Hide[pet.Id] = nil
		Pen.refresh()
		Toast.say("New pet: " .. Catch.title(pet))
	end
end

local function late(list: { any })
	local rows = Crate.sift(list)
	if #rows == 0 then
		Toast.say(#list .. (if #list == 1 then " animal" else " animals") .. " came home")
		return
	end
	for _, row in list do
		Pen.Hide[row.Pet.Id] = true
	end
	local on = Run.stage(function()
		Crate.play(rows, Run.home, Crate.rest(list, rows))
	end)
	if not on then
		for _, row in list do
			Pen.Hide[row.Pet.Id] = nil
		end
	end
	Pen.refresh()
end

local function lead(kind: string)
	if Run.State ~= "Hub" or not Menu.free() then
		return
	end
	if kind == "Hatched" then
		Eggs.open()
	elseif kind == "Slots" or kind == "Fused" or kind == "Shiny" then
		Pets.open()
	elseif kind == "Gloves" then
		go("SHOP")
	elseif kind == "Bar" then
		go("PEN")
	elseif kind == "Rebirths" then
		Rebirth.open()
	else
		go("ROAD")
	end
end

local function tidy()
	if Crate.On or Stage.On then
		Guard.note("Tidy", "Crate")
		Crate.clear()
	end
	if Reveal.shown() then
		Reveal.hide()
	end
	if Result.shown() then
		Result.hide()
	end
	Modal.mend(0.1)
	Wipe.mend()
end

local ready = false
local ill, well, looked = 0, 0, 0
local function whole()
	if os.clock() - looked > 1 then
		looked = os.clock()
		Kit.check()
	end
	if Run.State ~= "Hub" or PetRace.On then
		ill, well = 0, 0
		return
	end
	local why = Menu.wrong(ready)
	if why then
		well = 0
		ill += 0.1
		if ill > 0.5 then
			ill = 0
			Guard.note("Menu", why)
			Menu.show(true)
			Menu.mend()
		end
		return
	end
	ill = 0
	well += 0.1
	if not GuiService.TouchControlsEnabled and not Modal.Current then
		GuiService.TouchControlsEnabled = true
	end
	if well > 1.5 and Store.Profile.Runs > 0 and not Hub.Fine then
		Hub.Fine = true
		Net.send("Fault", "Home fine")
	end
end

function Hub.sleepers(): number
	local count = 0
	for _, gate in gates do
		if gate.Beast and (gate.At.Position - gates[1].At.Position).Magnitude < 12 then
			count += 1
		end
	end
	return count
end

function Hub.start()
	Events.Held = function()
		local now = Run.now()
		return if now then now.Luck.Wild else Stampede.mask(Workspace:GetServerTimeNow())
	end
	Pen.Raise = Pets.build
	build()
	Lobby.start()
	Pen.start()
	Gym.start()
	TailTug.start()
	Heist.start()
	Heist.Go = jump
	GymParty.Go = jump
	PetRace.start()
	PetRace.Changed = function(on)
		if Run.State ~= "Hub" then
			return
		end
		Gym.stop()
		TailTug.leave()
		Menu.show(not on and ready)
		Goal.show(not on and ready)
		Events.show(if on then "" else "Hub")
		if on then
			Guide.hide()
			Marks.hide()
		end
	end
	Board.start()
	Menu.Go = go
	Nudge.Go = go
	Menu.Ripe = function()
		return Eggs.due() ~= nil and Intro.on(Store.Profile, "Nest")
	end
	Nest.start(folder)
	Lab.start(folder)
	LabPanel.start()
	ChampPanel.start()
	PetInfo.start()
	Eggs.start()
	Goal.start()
	Goal.Go = lead
	Eggs.Can = function()
		return Run.State == "Hub" and not Gym.On and not TailTug.On and not PetRace.On
	end
	Net.on("Hatched", present)
	Riders.Join = Run.follow
	Run.Arrive = arrive
	Run.Busy = Crate.busy
	Run.Full = Full.stop
	Run.Late = late
	Run.Tidy = tidy
	Run.Held = function()
		return Gym.On or TailTug.On or PetRace.On
	end
	Run.Leave = function()
		Result.hide()
		Crate.clear()
	end
	Run.Catch = function(ids: { number })
		for _, id in ids do
			Pen.Hide[id] = true
		end
		Pen.refresh()
	end
	Run.Sleeper = function(index: number)
		local gate = gates[index]
		local beast = gate.Beast
		gate.Beast = nil
		gate.Name = ""
		return beast
	end
	table.insert(Modal.Watch, function(open)
		if Run.State == "Hub" then
			Audio.muffle(if open then 0.35 else 0, 0.25)
		end
	end)
	table.insert(Run.Changed, function(state)
		if state == "Hub" then
			Full.home()
		end
		if state ~= "Hub" then
			Gym.stop()
			TailTug.leave()
			PetRace.leave()
			Guide.hide()
		end
		for index, gate in gates do
			gate.Board.Enabled = index > 1 and state == "Hub"
		end
		if state == "Run" then
			Menu.ridden()
		end
		Menu.show(state == "Hub" and ready)
		Invite.step()
		Goal.show(state == "Hub" and ready)
		if state == "Hub" and ready then
			Unlocks.home()
		end
		if state ~= "Hub" then
			Events.show(if state == "Run" and Intro.on(Store.Profile, "Nap") then "Ride" else "")
		end
		Lobby.sound(state == "Hub" or state == "Result")
		refresh()
	end)
	Store.watch(function(_, keys)
		if keys.Rebirths and ready and Run.State == "Hub" then
			task.delay(RISE, Unlocks.home)
			Goal.show(true)
		end
		if keys.All then
			local r = Run.road()
			RoadView.reset(r, 0)
			RoadView.sync(r, 0, {})
		end
		refresh()
	end)
	RunService.PreRender:Connect(function(dt)
		if Store.Profile and Run.Lobby() then
			step(math.min(dt, 0.1))
		end
	end)
	task.spawn(function()
		while me:GetAttribute("Loaded") ~= 1 or not Store.Profile do
			task.wait(0.1)
		end
		ready = true
		Unlocks.start()
		Menu.show(Run.State == "Hub")
		Goal.show(Run.State == "Hub")
		local away = Store.Profile.Away or 0
		if away >= 1 then
			task.delay(2.2, function()
				local weak = Grip.share(Store.Profile.Max, Store.Profile.Best) < 0.95
				Toast.say("Your pen earned " .. Util.short(math.floor(away)) .. " coins while you were away" .. (if weak then ". More grip, more coins!" else ""))
				Audio.play("Coins")
			end)
		end
		local function tick()
			Guard.run("Watch", Run.watch, 0.1)
			Guard.run("Whole", whole)
			Guard.run("Zones", watch)
			Guard.run("Choose", choose)
			Pen.next(Store.coins())
			Camera.near(Run.State == "Hub" and not (Run.Held and Run.Held()) and not Crate.busy() and not me:GetAttribute("PetThrow") and not me:GetAttribute("JarThrow") and (Workspace.CurrentCamera :: Camera).CameraType == Enum.CameraType.Custom)
			if Run.State == "Hub" and not PetRace.On then
				Run.music()
			end
			local label = Lobby.Cannon
			if label and Run.State == "Hub" then
				local count = #Others.riders()
				label.Text = if count == 0 then "Nobody is riding" elseif count == 1 then "1 rider to join" else count .. " riders to join"
			end
		end
		while true do
			task.wait(0.1)
			Guard.run("Tick", tick)
		end
	end)
end

return Hub
