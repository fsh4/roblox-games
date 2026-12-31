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
local Fx = require(script.Parent.Fx)
local Net = require(script.Parent.Net)
local RaceInput = require(script.Parent.RaceInput)
local RaceRun = require(script.Parent.RaceRun)
local RaceTrack = require(script.Parent.RaceTrack)
local Signs = require(script.Parent.Signs)
local Audio = require(script.Parent.Sound)
local Store = require(script.Parent.Store)
local Banner = require(script.Parent.UI.Banner)
local Invite = require(script.Parent.UI.Invite)
local Modal = require(script.Parent.UI.Modal)
local RaceBar = require(script.Parent.UI.RaceBar)
local RacePick = require(script.Parent.UI.RacePick)

type Show = { Id: string, Go: number, Track: RaceTrack.Track, Runners: { [number]: RaceRun.Run }, Rows: { Race.Row }, Mine: RaceRun.Run, Count: number, Over: number?, Front: number?, Code: number, Told: { [string]: boolean }, Fresh: boolean, Until: number }

local PetRace = { On = false, Changed = nil :: ((boolean) -> ())? }
local me = Players.LocalPlayer
local BACK, UP, AHEAD, EDGE = 21, 14.5, 26, 12
local SWING, INTRO = 2.5, 1.7
local ROW = { -6.5, 6.5, 0, -13, 13 }
local show: Show?
local sent = 0
local eye, aim, yaw, high, bump, wide, slide = Vector3.zero, Vector3.zero, 0, 0, 0, 0, 0

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function close()
	local old = show
	if not old then
		return
	end
	show = nil
	RaceInput.close()
	for _, runner in old.Runners do
		runner:free()
	end
	old.Track.Folder:Destroy()
	RaceBar.show(nil)
	Signs.hush(nil)
	PetRace.On = false
	Banner.hold("Race", false)
	GuiService.TouchControlsEnabled = true
	local camera, home = Workspace.CurrentCamera :: Camera, old.Mine.Home
	camera.FieldOfView = 70
	camera.CFrame = CFrame.lookAt(home.Position - home.LookVector * 15 + Vector3.new(0, 7, 0), home.Position)
	if PetRace.Changed then
		PetRace.Changed(false)
	end
end

function PetRace.mine(): RaceRun.Run?
	return if show then show.Mine else nil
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
	local runners: { [number]: RaceRun.Run }, behind = {}, 0
	for _, row in rows do
		local runner = RaceRun.new(row, course, seed, track.Folder)
		if row ~= mine then
			behind += 1
			runner.Park = Vector2.new(ROW[(behind - 1) % #ROW + 1], -26)
		end
		runners[row.Seat] = runner
	end
	local fresh = Store.Profile ~= nil and Store.Profile.Race ~= nil and (Store.Profile.Race.Runs or 0) < 3
	show = { Id = id, Go = go, Track = track, Runners = runners, Rows = rows, Mine = runners[mine.Seat], Count = 9, Over = nil, Front = nil, Code = Race.code(0, false), Told = {}, Fresh = fresh, Until = 0 }
	PetRace.On = true
	Banner.hold("Race", true)
	GuiService.TouchControlsEnabled = false
	bump, wide, yaw, high, slide = 0, 0, 0, runners[mine.Seat].Y, runners[mine.Seat].U * 0.8
	RaceInput.open()
	RaceBar.show(rows)
	Signs.hush(track.Folder)
	Audio.song("Stampede")
	if PetRace.Changed then
		PetRace.Changed(true)
	end
end

local function drive(item: Show, clock: number)
	local code = RaceInput.step()
	RaceBar.pad(RaceInput.Thumb, RaceInput.Held, RaceInput.Way)
	local mine = item.Mine
	local step = math.floor(clock / Race.Step)
	if step < 1 or item.Over or mine.Racer.Done or code == item.Code or #mine.Turns >= Race.Most - 1 or not RaceInput.pay(code // 5 ~= item.Code // 5) then
		return
	end
	local last = mine.Turns[#mine.Turns]
	local at = math.max(step + 1, mine.Racer.Step + 1, if last then last.Step + 1 else 1)
	item.Code = code
	table.insert(mine.Turns, { Step = at, Code = code })
	Net.send("RaceTurn", item.Id, code, at)
end

local HEARD: { [string]: { any } } = {
	Boost = { "Boost", 1.1, 0.6 }, Mini = { "Boost", 1.3, 0.5 }, Turbo = { "Boost", 0.95, 0.7 }, Star = { "Perfect", 1, 0.6 }, Trick = { "Swing", 1.3, 0.6 }, Hop = { "Leap", 1.4, 0.3 },
	Ramp = { "Leap", 1, 0.6 }, Jump = { "Leap", 0.9, 0.7 }, Land = { "Land", 1, 0.5 }, Block = { "Bonk", 1, 0.6 }, Slime = { "Splat", 1, 0.6 }, Wall = { "Bonk", 0.8, 0.35 },
}
local SHOUTS: { [string]: { string } } = { Turbo = { "TURBO!", "ff9a2a" }, Mini = { "Mini turbo!", "5fd0ff" }, Star = { "Nice trick!", "ffe27a" } }

local function mine(item: Show)
	local said = item.Mine.Said
	if not said then
		return
	end
	local sound = HEARD[said]
	if sound then
		Audio.play(sound[1], sound[2], sound[3])
	end
	if said == "Block" or said == "Wall" or said == "Slime" then
		bump = if said == "Wall" then 0.5 else 1
	end
	local shout = SHOUTS[said]
	if shout and not item.Mine.Racer.Done then
		RaceBar.hint(shout[1], shout[2])
		item.Until = os.clock() + 0.9
	end
end

local function teach(item: Show)
	local racer = item.Mine.Racer
	if item.Until > 0 and os.clock() > item.Until then
		item.Until = 0
		RaceBar.hint("")
	end
	if not item.Fresh or racer.Done then
		return
	end
	local touch, pad = UserInputService.TouchEnabled, UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled
	local key = if touch then "DRIFT" elseif pad then "A" else "SPACE"
	local function tell(name: string, text: string, time: number)
		if not item.Told[name] then
			item.Told[name] = true
			item.Until = os.clock() + time
			RaceBar.hint(text, "ffffff")
		end
	end
	if racer.S > 540 then
		tell("Drift", "Hold " .. key .. " in turns, let go for a turbo!", 4)
	end
	if racer.Air == 2 and not racer.Trick then
		tell("Trick", "Press " .. key .. " in the air for a trick!", 1.4)
	end
	for index = racer.Next, math.min(racer.Next + 5, #item.Track.Course.Items) do
		local thing = item.Track.Course.Items[index]
		if thing.Kind == "Block" and thing.At - racer.S < 90 and math.abs(thing.U - racer.U) < 4 then
			tell("Hop", "Tap " .. key .. " to jump over barrels!", 2)
		end
	end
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
		RaceBar.say(tostring(left), if left == 3 then "Your pet pulls, you steer!" elseif UserInputService.TouchEnabled then "Left thumb steers, right thumb drifts" else "A and D steer, hold SPACE to drift", "ffd23c")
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
	RaceTrack.warm()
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
	drive(item, clock)
	for _, runner in item.Runners do
		runner:step(clock, dt, eye)
	end
	RaceTrack.step(item.Track, math.max(0, clock / Race.Step), item.Mine.S, dt)
	mine(item)
	teach(item)
	count(item, clock)
	if not item.Over then
		for index, seat in order(item) do
			RaceBar.far(seat, (item.Runners[seat].S - Race.From) / (Race.Long - Race.From))
			if seat == item.Mine.Row.Seat then
				RaceBar.place(index)
			end
		end
		if item.Mine.Racer.Done and item.Count < 9 then
			RaceBar.say("Finish!", "Waiting for the others", "7dff5a")
			RaceBar.rest()
			if item.Mine.Parked and not item.Front then
				item.Front = os.clock()
			end
		end
	end
end

local function finish(id: string, list: { number }, paid: boolean, points: number, egg: boolean)
	local item = show
	if not item or item.Id ~= id then
		return
	end
	item.Over = os.clock()
	item.Front = item.Front or item.Over
	if Store.Profile and Store.Profile.Race then
		Store.Profile.Race.Points = points
	end
	RaceBar.finish(item.Rows, list, paid, points, egg)
	Audio.play(if list[1] == item.Mine.Row.Seat then "New" else "Rise", 1, 0.8)
	Fx.burst("Confetti", item.Mine.At.Position + Vector3.new(0, 8, 0), 40)
end

local function shot(dt: number)
	local item, camera = show, Workspace.CurrentCamera
	if not item or not camera then
		return
	end
	local runner = item.Mine
	local clock = now() - item.Go
	bump = math.max(0, bump - dt * 3)
	wide = Util.approach(wide, if runner.Racer.Fast > 0 then 1 else 0, 5, dt)
	local _, _, _, a = Race.place(runner.S + 10, 0)
	local goal = a + runner.W * 0.35
	yaw = if clock < 0 then goal else Util.approach(yaw, goal, 7, dt)
	high = Util.approach(high, runner.Y, if runner.Racer.Air == 2 then 9 else 12, dt)
	local swing = 0
	if clock < 0 then
		local k = math.clamp((clock + Race.Ready) / INTRO, 0, 1)
		swing = SWING * (1 - k * k * (3 - 2 * k))
	elseif item.Front then
		local k = math.clamp((os.clock() - item.Front) / 1.8, 0, 1)
		swing = -SWING * k * k * (3 - 2 * k)
	end
	local close = math.abs(swing) / SWING
	local spot = Vector3.new(runner.At.X, high, runner.At.Z)
	slide = Util.approach(slide, math.clamp(runner.U * 0.8, -EDGE, EDGE), 9, dt)
	local back = RaceTrack.at(runner.S - BACK, slide, 0)
	local fore = RaceTrack.at(runner.S + AHEAD, slide * 0.9, 0)
	eye = Vector3.new(back.X, high + UP, back.Z)
	aim = Vector3.new(fore.X, high * 0.5 + 0.5 * math.max(Race.height(runner.S + AHEAD), high - 14) + 1.5, fore.Z)
	if close > 0 then
		local way = Vector3.new(math.sin(yaw + swing), 0, -math.cos(yaw + swing))
		local mix = math.min(1, close * 5)
		eye = eye:Lerp(spot - way * (BACK - close * 2) + Vector3.new(0, UP - close * 6, 0), mix)
		aim = aim:Lerp(spot + way * AHEAD * (1 - close) + Vector3.new(0, 2 + close * 1.5, 0), mix)
	end
	if item.Front and not item.Over then
		aim += Vector3.new(0, 4.5 * close, 0)
	end
	if item.Over then
		aim += (eye - aim):Cross(Vector3.yAxis).Unit * -6 * close
	end
	camera.FieldOfView = 68 + wide * 5
	camera.CFrame = CFrame.lookAt(eye, aim) * CFrame.Angles(0, 0, math.sin(bump * 9) * 0.02 * bump)
	camera.Focus = CFrame.new(aim)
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
	Net.on("RaceTurn", function(id: string, seat: number, index: number, code: number, step: number)
		local runner = if show and show.Id == id then show.Runners[seat] else nil
		if runner then
			runner:turn(index, code, step)
		end
	end)
	Net.on("RaceFix", function(id: string, seat: number, turns: { Race.Turn })
		local runner = if show and show.Id == id then show.Runners[seat] else nil
		if runner and show then
			runner:fix(turns)
			show.Code = if #turns > 0 then turns[#turns].Code else Race.code(0, false)
		end
	end)
	Net.on("RaceGone", function(id: string, seat: number)
		local runner = if show and show.Id == id then show.Runners[seat] else nil
		if runner and runner.Row.Id ~= me.UserId and show then
			runner:gone(show.Track.Folder)
		end
	end)
	RunService:BindToRenderStep("PetRaceShot", Enum.RenderPriority.Camera.Value + 4, shot)
	RaceInput.Quit = PetRace.leave
	RaceInput.start()
	me.CharacterRemoving:Connect(function()
		if show then
			PetRace.leave()
		end
	end)
end

return PetRace
