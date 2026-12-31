--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Intro = require(Shared.Intro)
local Race = require(Shared.Race)
local Util = require(Shared.Util)
local Avatar = require(script.Parent.Avatar)
local Beast = require(script.Parent.Beast)
local Buddy = require(script.Parent.Buddy)
local Fit = require(script.Parent.Fit)
local Fx = require(script.Parent.Fx)
local Net = require(script.Parent.Net)
local Pose = require(script.Parent.Pose)
local RaceTrack = require(script.Parent.RaceTrack)
local Rope = require(script.Parent.Rope)
local Signs = require(script.Parent.Signs)
local Audio = require(script.Parent.Sound)
local Store = require(script.Parent.Store)
local Banner = require(script.Parent.UI.Banner)
local Invite = require(script.Parent.UI.Invite)
local Modal = require(script.Parent.UI.Modal)
local RaceBar = require(script.Parent.UI.RaceBar)
local RacePick = require(script.Parent.UI.RacePick)

type Runner = { Row: Race.Row, Racer: Race.Racer, Turns: { Race.Turn }, Beast: Beast.Beast, Rope: Rope.Rope, Buddy: Buddy.Buddy?, Character: Model?, Home: CFrame, S: number, U: number, Seen: number, Clock: number }
type Show = { Id: string, Go: number, Course: Race.Course, Track: RaceTrack.Track, Runners: { [number]: Runner }, Rows: { Race.Row }, Mine: Runner, Count: number, Over: number? }

local PetRace = { On = false, Changed = nil :: ((boolean) -> ())? }
local me = Players.LocalPlayer
local LONG, HIGH, WIDE = 10, 7, 6.4
local DRAG, HANDS = 7.5, 1.7
local MOVE = 0.13
local LEFT = { [Enum.KeyCode.A] = true, [Enum.KeyCode.Left] = true, [Enum.KeyCode.DPadLeft] = true }
local RIGHT = { [Enum.KeyCode.D] = true, [Enum.KeyCode.Right] = true, [Enum.KeyCode.DPadRight] = true }
local show: Show?
local pushed, sent, moved = 0, 0, 0
local eye, aim, bump = Vector3.zero, Vector3.zero, 0

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function put(runner: Runner)
	runner.Racer = Race.start(runner.Row.Seat, runner.Row.Trait)
end

local function close()
	local old = show
	if not old then
		return
	end
	show = nil
	for _, runner in old.Runners do
		runner.Beast:free()
		runner.Beast.Folder.Parent = nil
		if runner.Buddy then
			runner.Buddy:free()
		end
		local character = runner.Character
		if character and character.Parent then
			Avatar.rest(character, runner.Home)
			Avatar.free(character)
		end
	end
	old.Track.Folder:Destroy()
	RaceBar.show(nil)
	Signs.hush(nil)
	PetRace.On = false
	Banner.hold("Race", false)
	GuiService.TouchControlsEnabled = true;
	(Workspace.CurrentCamera :: Camera).FieldOfView = 70
	local home = old.Mine.Home;
	(Workspace.CurrentCamera :: Camera).CFrame = CFrame.lookAt(home.Position - home.LookVector * 15 + Vector3.new(0, 7, 0), home.Position)
	if PetRace.Changed then
		PetRace.Changed(false)
	end
end

function PetRace.leave()
	if show then
		Net.send("RaceOut")
		close()
	end
end

local function begin(id: string, seed: number, go: number, rows: { Race.Row })
	local mine: Race.Row?
	for _, row in rows do
		mine = if row.Id == me.UserId then row else mine
	end
	if not mine or show then
		return
	end
	RacePick.close()
	if Modal.Current then
		Modal.Current.Close()
	end
	local course = Race.course(seed)
	local track = RaceTrack.new(course)
	local runners: { [number]: Runner } = {}
	for _, row in rows do
		local beast = Beast.new(row.Name, row.Variant, track.Folder)
		beast:resize(Fit.scale(row.Name, LONG, HIGH, WIDE))
		beast:face("Run")
		local rope = Rope.new(track.Folder)
		rope:dress(row.Name, row.Variant)
		local player = if row.Id > 0 then Players:GetPlayerByUserId(row.Id) else nil
		local character = if player then player.Character else nil
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		runners[row.Seat] = {
			Row = row, Racer = Race.start(row.Seat, row.Trait), Turns = if row.Id == 0 then Race.bot(seed, row.Seat, course, row.Trait, Race.skill(seed, row.Seat)) else {}, Beast = beast, Rope = rope,
			Buddy = if character then nil else Buddy.new(row.Seat * 5 + seed % 7, track.Folder), Character = character, Home = if root then root.CFrame else CFrame.new(0, 3.2, 73), S = 0, U = row.Seat, Seen = 0, Clock = row.Seat,
		}
	end
	show = { Id = id, Go = go, Course = course, Track = track, Runners = runners, Rows = rows, Mine = runners[mine.Seat], Count = 9, Over = nil }
	PetRace.On = true
	Banner.hold("Race", true)
	GuiService.TouchControlsEnabled = false
	bump = 0
	eye, aim = RaceTrack.at(mine.Seat, -26) + Vector3.new(0, 15, 0), RaceTrack.at(mine.Seat, 20)
	RaceBar.show(rows)
	Signs.hush(track.Folder)
	Audio.song("Stampede")
	if PetRace.Changed then
		PetRace.Changed(true)
	end
end

local function steer(way: number)
	local item = show
	if not item or item.Over or os.clock() - moved < MOVE then
		return
	end
	local step = math.floor((now() - item.Go) / Race.Step)
	local mine = item.Mine
	local last = mine.Turns[#mine.Turns]
	local lane = (if last then last.Lane else (mine.Row.Seat - 1) % Race.Lanes + 1) + way
	if step < 1 or mine.Racer.Done or lane < 1 or lane > Race.Lanes then
		return
	end
	moved = os.clock()
	local turn = { Step = math.max(step + 1, if last then last.Step + 1 else 1, mine.Racer.Step + 1), Lane = lane }
	table.insert(mine.Turns, turn)
	Net.send("RaceTurn", item.Id, lane, turn.Step)
	Audio.play("Swing", 1.2, 0.5)
end

local function touched(item: Show, runner: Runner)
	local racer = runner.Racer
	if racer.LastAt <= runner.Seen or racer.Step - racer.LastAt > 6 then
		return
	end
	runner.Seen = racer.LastAt
	local at = RaceTrack.at(runner.U, runner.S) + Vector3.new(0, 1.5, 0)
	local own = runner == item.Mine
	if racer.Last == "Boost" then
		Fx.burst("Star", at, if own then 14 else 6, "9beeff")
	elseif racer.Last == "Block" then
		Fx.burst("Dust", at, if own then 12 else 5, "e9cf9a")
	else
		Fx.burst("Bubbles", at, if own then 6 else 3, "7dff5a")
	end
	if own then
		if racer.Last == "Boost" then
			Audio.play("Boost", 1.1, 0.7)
		else
			bump = 1
			Audio.play(if racer.Last == "Block" then "Bonk" else "Splat", 1, 0.7)
		end
	end
end

local function ride(item: Show, runner: Runner, clock: number, dt: number)
	local racer = runner.Racer
	local step = math.max(0, clock / Race.Step)
	Race.run(racer, item.Course, runner.Turns, math.floor(step))
	local s = racer.S + (if racer.Step > 0 and racer.Step < Race.Limit / Race.Step then racer.V * (step - math.floor(step)) * Race.Step else 0)
	if racer.Done and racer.S > Race.Long + 130 then
		s = Race.Long + 130
	end
	local before = runner.U
	runner.S = if math.abs(s - runner.S) > 30 then s else runner.S + racer.V * dt + (s - runner.S - racer.V * dt) * math.min(1, dt * 14)
	runner.U = Util.approach(runner.U, racer.U, 22, dt)
	runner.Clock += dt
	local slide = (runner.U - before) * Race.Wide / math.max(dt, 0.001)
	local at = RaceTrack.at(runner.U, runner.S)
	local way = Vector3.new(math.clamp(slide / 90, -0.5, 0.5), 0, -1)
	local parked = racer.Done ~= nil and racer.S > Race.Long + 129
	local slow = racer.Slow > 0
	local beast = runner.Beast
	beast:pose(CFrame.lookAlong(at, way), if parked or clock < 0 then 0 else racer.V * 0.7, 0, 0, dt)
	local tail = beast.Tail.Position
	local back = at + Vector3.new(-way.X * 6, 0, beast.Long / 2 + DRAG)
	local t = runner.Clock
	local character = runner.Character
	if character and character.Parent then
		if clock < 0 then
			local pose = Pose.eager(t)
			Avatar.set(character, CFrame.lookAlong(back, Vector3.new(0, 0, -1)) * CFrame.new(0, -Pose.sole(pose), 0), pose)
			runner.Rope:draw(tail, back + Vector3.new(0, 3.2, -1.5), 0.5, dt)
		elseif parked then
			local pose = Pose.cheer(t)
			Avatar.set(character, CFrame.lookAlong(back, Vector3.new(0, 0, 1)) * CFrame.new(0, -Pose.sole(pose), 0), pose)
			runner.Rope:hide()
		else
			local pose = Pose.hang(t, math.clamp(racer.V / 60, 0.2, 1))
			local hands = back + Vector3.new(0, HANDS + math.abs(math.sin(t * 10)) * 0.4, -3)
			local root = CFrame.lookAlong(hands, (tail - hands).Unit * Vector3.new(1, 0.2, 1)) * CFrame.Angles(-math.pi / 2 + 0.12, 0, 0) * CFrame.Angles(0, math.sin(t * 8) * 0.14, 0)
			Avatar.set(character, root * CFrame.new(-Pose.grip(pose)), pose, true)
			runner.Rope:draw(tail, hands, 0.5, dt)
		end
	elseif runner.Buddy then
		runner.Buddy:step(CFrame.lookAlong(back, Vector3.new(0, 0, if parked then 1 else -1)), if clock < 0 or parked then "Sit" else "Ski", dt, racer.V)
		if parked then
			runner.Rope:hide()
		else
			runner.Rope:draw(tail, back + Vector3.new(0, 1.8, -0.8), 0.5, dt)
		end
	end
	if clock > 0 and not parked and math.random() < dt * (if slow then 2.5 else 3) then
		Fx.burst(if slow then "Bubbles" else "Dust", at + Vector3.new(0, 0.6, beast.Long / 2), 1, if slow then "7dff5a" else "fff0d2")
	end
	touched(item, runner)
end

local function order(item: Show): { number }
	local rows = {}
	for seat, runner in item.Runners do
		table.insert(rows, { Seat = seat, Racer = runner.Racer })
	end
	return Race.order(rows)
end

local function count(item: Show, clock: number)
	local left = math.ceil(-clock)
	if left == item.Count then
		return
	end
	item.Count = left
	if left > 0 and left <= 3 then
		RaceBar.say(tostring(left), if left == 3 then "Dodge the slime, hit the arrows!" elseif UserInputService.TouchEnabled then "Tap left or right to change lane" else "A and D to change lane", "ffd23c")
		Audio.play("Beep", 1, 0.7)
	elseif left == 0 then
		RaceBar.say("GO!", "", "7dff5a")
		Audio.play("Beep", 1.6, 0.8)
		task.delay(0.9, function()
			if show == item and not item.Over then
				RaceBar.say("", "")
			end
		end)
	end
end

local function offer()
	local id, go = Workspace:GetAttribute("RaceId") :: any, Workspace:GetAttribute("RaceGo") :: any
	local left = if type(go) == "number" then go - Race.Ready - now() else -1
	if type(id) ~= "string" or left <= 0.4 or show or not Intro.on(Store.Profile, "Shop") then
		Invite.set("Race", nil)
		RacePick.close()
		return
	end
	local many = (Workspace:GetAttribute("RaceMany") or 0) :: any
	local joined = me:GetAttribute("RaceIn") == id
	RacePick.time(left, many)
	Invite.set("Race", {
		Key = id, Icon = "EvRace", Title = "Pet Race", Line = string.format("In %d s, %d joined", math.ceil(left), many), Color = "39c8ff", Text = if joined then "Change" else "Join", Paint = if joined then "Yellow" else "Lime",
		Press = function()
			if os.clock() - sent < 0.4 then
				return
			end
			sent = os.clock()
			local pet = if me:GetAttribute("RaceIn") == id then RacePick.chosen() else RacePick.best()
			Net.send("RaceIn", id, pet)
			RacePick.open(pet)
			Audio.play("Ask")
		end,
	})
end

function PetRace.step(dt: number)
	local item = show
	if not item then
		offer()
		return
	end
	local character = item.Mine.Character
	if Workspace:GetAttribute("RaceId") ~= item.Id or not me:GetAttribute("Racing") or not character or character ~= me.Character then
		close()
		return
	end
	local clock = now() - item.Go
	for _, runner in item.Runners do
		ride(item, runner, clock, dt)
	end
	RaceTrack.step(item.Track, math.max(0, clock / Race.Step), dt)
	count(item, clock)
	if not item.Over then
		for index, seat in order(item) do
			RaceBar.far(seat, item.Runners[seat].S / Race.Long)
			if seat == item.Mine.Row.Seat then
				RaceBar.place(index)
			end
		end
		if item.Mine.Racer.Done and item.Count < 9 then
			RaceBar.say("Finish!", "Waiting for the others", "7dff5a")
		end
	end
end

local function finish(id: string, list: { number }, paid: boolean, points: number, egg: boolean)
	local item = show
	if not item or item.Id ~= id then
		return
	end
	item.Over = os.clock()
	if Store.Profile and Store.Profile.Race then
		Store.Profile.Race.Points = points
	end
	RaceBar.finish(item.Rows, list, paid, points, egg)
	Audio.play(if list[1] == item.Mine.Row.Seat then "New" else "Rise", 1, 0.8)
	Fx.burst("Confetti", RaceTrack.at(item.Mine.U, item.Mine.S) + Vector3.new(0, 8, 0), 40)
end

local function shot(dt: number)
	local item, camera = show, Workspace.CurrentCamera
	if not item or not camera then
		return
	end
	local mine = item.Mine
	bump = math.max(0, bump - dt * 3)
	local middle = (Race.Lanes + 1) / 2
	local u = middle + (mine.U - middle) * 0.72
	local goal = RaceTrack.at(u, mine.S - 27) + Vector3.new(0, 15.5, 0)
	local look = RaceTrack.at(u, mine.S + 26) + Vector3.new(0, 1, 0)
	local k = 1 - math.exp(-9 * dt)
	eye = Vector3.new(eye.X + (goal.X - eye.X) * k, goal.Y, goal.Z)
	aim = Vector3.new(aim.X + (look.X - aim.X) * k, look.Y, look.Z)
	camera.FieldOfView = 66
	camera.CFrame = CFrame.lookAt(eye, aim) * CFrame.Angles(0, 0, math.sin(bump * 9) * 0.02 * bump)
	camera.Focus = CFrame.new(aim)
end

local function press(input: InputObject, used: boolean)
	if not show then
		return
	end
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		if not used then
			steer(if input.Position.X < (Workspace.CurrentCamera :: Camera).ViewportSize.X / 2 then -1 else 1)
		end
	elseif UserInputService:GetFocusedTextBox() then
		return
	elseif LEFT[input.KeyCode] then
		steer(-1)
	elseif RIGHT[input.KeyCode] then
		steer(1)
	elseif input.KeyCode == Enum.KeyCode.ButtonB then
		PetRace.leave()
	end
end

function PetRace.start()
	RaceBar.Leave = PetRace.leave
	RacePick.Pick = function(id)
		local race = Workspace:GetAttribute("RaceId")
		if race then
			Net.send("RaceIn", race, id)
		end
	end
	RacePick.Quit = function()
		Net.send("RaceOut")
	end
	Net.on("RaceGrid", begin)
	Net.on("RaceEnd", finish)
	Net.on("RaceTurn", function(id: string, seat: number, index: number, lane: number, step: number)
		local runner = if show and show.Id == id then show.Runners[seat] else nil
		if not runner then
			return
		end
		local old = runner.Turns[index]
		if old and old.Lane == lane and old.Step == step then
			return
		end
		runner.Turns[index] = { Lane = lane, Step = step }
		if step <= runner.Racer.Step or old then
			put(runner)
		end
	end)
	Net.on("RaceFix", function(id: string, seat: number, turns: { Race.Turn })
		local runner = if show and show.Id == id then show.Runners[seat] else nil
		if runner then
			runner.Turns = turns
			put(runner)
		end
	end)
	Net.on("RaceGone", function(id: string, seat: number)
		local runner = if show and show.Id == id then show.Runners[seat] else nil
		if runner and runner.Row.Id ~= me.UserId and show then
			local character = runner.Character
			if character and character.Parent then
				Avatar.rest(character, runner.Home)
				Avatar.free(character)
			end
			runner.Character = nil
			runner.Buddy = Buddy.new(seat * 5, show.Track.Folder)
		end
	end)
	RunService:BindToRenderStep("PetRaceShot", Enum.RenderPriority.Camera.Value + 4, shot)
	UserInputService.InputBegan:Connect(press)
	UserInputService.InputChanged:Connect(function(input)
		if show and input.KeyCode == Enum.KeyCode.Thumbstick1 then
			local way = if math.abs(input.Position.X) > 0.6 then math.sign(input.Position.X) else 0
			if way ~= pushed then
				pushed = way
				if way ~= 0 then
					steer(way)
				end
			end
		end
	end)
	me.CharacterRemoving:Connect(function()
		if show then
			PetRace.leave()
		end
	end)
end

return PetRace
