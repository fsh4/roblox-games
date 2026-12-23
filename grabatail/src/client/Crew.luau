--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Crew)
local Avatar = require(script.Parent.Avatar)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Lobby = require(script.Parent.Lobby)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Pose = require(script.Parent.Pose)
local Audio = require(script.Parent.Sound)

type Flight = { At: number, From: CFrame, Fired: boolean, Down: boolean }
type Thrown = { At: number, From: number, To: number, Item: string, Name: string, Part: MeshPart, Size: number, Loud: boolean }

local Crew = {}
Crew.Where = nil :: ((number) -> CFrame?)?
Crew.Give = nil :: ((string, number, number) -> ())?
Crew.Landed = nil :: ((number) -> ())?

local me = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "Crew"
folder.Parent = Workspace

local TOSS, SPEED, FALL = 0.5, 150, 60
local COLORS = { Honey = "ffc23c", Magnet = "ff8a8a", Purse = "8dff3a", Helmet = "7ad3ff" }
local MODELS = { Honey = "Honey", Magnet = "PowerMagnet", Purse = "PowerPurse", Helmet = "PowerHelmet" }
local flights: { [number]: Flight } = {}
local tosses: { [number]: number } = {}
local air: { Thrown } = {}
local wait = 0
local seat, count = 1, 0

local function character(id: number): Model?
	local player = Players:GetPlayerByUserId(id)
	return player and player.Character
end

function Crew.age(id: number): number?
	local flight = flights[id]
	return if flight then os.clock() - flight.At else nil
end

function Crew.join(id: number, place: number)
	local model = character(id)
	flights[id] = { At = os.clock(), From = if model then model:GetPivot() else Lobby.mouth(), Fired = false, Down = false }
	Audio.at("Leap", Lobby.mouth().Position, 160, 0.8, 0.9)
	if id == me.UserId then
		seat, count, wait = place, 0, Rules.Land
	end
end

function Crew.clear(id: number)
	if flights[id] then
		flights[id] = nil
		Lobby.Load = 0
	end
	tosses[id] = nil
end

local function path(age: number): (CFrame, CFrame)
	local mouth = Lobby.mouth()
	local t = age - Rules.Boom
	local at = mouth.Position + mouth.LookVector * SPEED * t - Vector3.new(0, FALL * t * t, 0)
	return CFrame.lookAlong(at, (mouth.LookVector * SPEED - Vector3.new(0, FALL * 2 * t, 0)).Unit), mouth
end

function Crew.view(id: number): (Vector3, Vector3, number)
	local age = math.min(Crew.age(id) or Rules.Drop, Rules.Drop)
	local mouth = Lobby.mouth()
	local base = mouth.Position
	if age < Rules.Boom then
		local k = age / Rules.Boom
		return base + Vector3.new(-15 + k * 2, 3 - k, 13 - k * 2), base + Vector3.new(0, -0.5, 1), 60 - k * 8
	end
	local at = path(age)
	return base + Vector3.new(-13, 2, 15), base:Lerp(at.Position, 0.8), 74
end

function Crew.seat(id: number, cf: CFrame, pose: Pose.Pose): (CFrame?, Pose.Pose)
	local flight = flights[id]
	if flight then
		local age = os.clock() - flight.At
		if age < Rules.Drop then
			return nil, pose
		elseif age < Rules.Land then
			local k = (age - Rules.Drop) / (Rules.Land - Rules.Drop)
			local high = 1 - k * k
			local at = cf.Position + Vector3.new(math.sin(id) * 9 * high, 44 * high + math.sin(k * math.pi) * 3, 34 * (1 - k))
			local look = CFrame.new(at) * cf.Rotation * CFrame.Angles((1 - k) * math.pi * 3, 0, 0)
			return look, Pose.mix(Pose.leap(math.min(k * 1.2, 1)), pose, math.clamp(k * 4 - 3, 0, 1))
		end
		if not flight.Down then
			flight.Down = true
			flights[id] = nil
			Fx.burst("Ring", cf.Position, 14)
			Fx.burst("Star", cf.Position + Vector3.new(0, 1, 0), 14)
			Fx.burst("Dust", cf.Position, 10)
			Flair.wave(CFrame.new(cf.Position - Vector3.new(0, 0.6, 0)), "ffcf4a", 26)
			Audio.at("Latch", cf.Position, 160, 1, 1)
			local done = Crew.Landed
			if done then
				done(id)
			end
		end
	end
	local toss = tosses[id]
	if toss then
		local k = (os.clock() - toss) / TOSS
		if k < 1 then
			return cf * CFrame.Angles(math.sin(k * math.pi) * 0.5, 0, 0), Pose.mix(pose, Pose.toss(k), math.min(k * 6, (1 - k) * 4, 1))
		end
		tosses[id] = nil
	end
	return cf, pose
end

function Crew.throw(from: number, to: number, item: string, size: number)
	tosses[from] = os.clock()
	if from == me.UserId then
		count += 1
	end
	local name = (MODELS :: any)[item]
	table.insert(air, { At = os.clock() + TOSS * 0.4, From = from, To = to, Item = item, Name = name, Part = Models.take(name, folder, 0.62), Size = size, Loud = from == me.UserId or to == me.UserId })
end

local function hop(id: number, flight: Flight)
	local age = os.clock() - flight.At
	local model = character(id)
	if not model or age >= Rules.Drop then
		if age > Rules.Land + 1.5 then
			flights[id] = nil
		end
		return
	end
	local mouth = Lobby.mouth()
	if age < Rules.Hop then
		local k = age / Rules.Hop
		local goal = mouth * CFrame.new(0, 0, 1.2) * CFrame.Angles(-math.pi / 2, 0, 0)
		local at = flight.From.Position:Lerp(goal.Position, k) + Vector3.new(0, math.sin(k * math.pi) * 11, 0)
		Avatar.set(model, CFrame.new(at) * flight.From.Rotation:Lerp(goal.Rotation, k) * CFrame.Angles(-k * math.pi * 2, 0, 0), Pose.leap(k))
	elseif age < Rules.Boom then
		local k = (age - Rules.Hop) / (Rules.Boom - Rules.Hop)
		local shake = math.sin(age * 90) * 0.1 * k
		Lobby.Load = k
		Avatar.set(model, mouth * CFrame.new(shake, 0, 1.6 + k * 1.4) * CFrame.Angles(-math.pi / 2, 0, 0), Pose.cheer(age * 2))
		if math.random() < 0.4 then
			Fx.burst("Spark", (mouth * CFrame.new(0, 3.4, 16)).Position, 3, "ffb03c")
		end
	else
		if not flight.Fired then
			flight.Fired = true
			Lobby.Load = 0
			Lobby.Kick = 1
			Audio.at("Cannon", mouth.Position, 420, 1, 1)
			Fx.burst("Dust", mouth.Position, 26, "ffffff")
			Fx.burst("Ring", mouth.Position, 16)
			Fx.burst("Spark", mouth.Position, 26, "ffcf4a")
			Fx.burst("Confetti", mouth.Position, 34)
			if id == me.UserId then
				Fx.shake(0.9)
			end
		end
		local cf = path(age)
		Avatar.set(model, cf * CFrame.Angles(-math.pi / 2, age * 5, 0), Pose.hang(age, 1))
		if math.random() < 0.7 then
			Fx.burst("Dust", (cf * CFrame.new(0, 0, 3)).Position, 1, "ffffff")
		end
	end
end

function Crew.next(): (string, number)
	return Rules.item(seat, count), math.clamp(wait / Rules.Wait, 0, 1)
end

function Crew.spend(): boolean
	if wait > 0 then
		return false
	end
	wait = Rules.Wait
	return true
end

function Crew.step(dt: number)
	wait = math.max(0, wait - dt)
	for id, flight in flights do
		hop(id, flight)
	end
	local where = Crew.Where
	for index = #air, 1, -1 do
		local item = air[index]
		local k = (os.clock() - item.At) / Rules.Fly
		local a, b = where and where(item.From), where and where(item.To)
		if k >= 1 or not a or not b then
			table.remove(air, index)
			Models.give(item.Name, item.Part)
			if a and b then
				Fx.burst("Star", b.Position + Vector3.new(0, 1, 0), 14, (COLORS :: any)[item.Item])
				Fx.burst("Ring", b.Position, 6)
			end
			local give = Crew.Give
			if give and item.To == me.UserId then
				give(item.Item, item.From, item.Size)
			elseif item.Loud then
				Audio.play(if item.Item == "Honey" then "Honey" else "Power", 1, 0.8)
			end
		elseif k >= 0 then
			local at = a.Position:Lerp(b.Position + Vector3.new(0, 1.2, 0), k) + Vector3.new(0, math.sin(k * math.pi) * 8, 0)
			Mover.put(item.Part, CFrame.new(at) * CFrame.Angles(k * 9, k * 5, 0) * CFrame.new(Models.Infos[item.Name].centre * 0.62))
			if math.random() < 0.5 then
				Fx.burst("Glow", at, 1, (COLORS :: any)[item.Item])
			end
		end
	end
end

function Crew.quiet()
	for _, item in air do
		Models.give(item.Name, item.Part)
	end
	table.clear(air)
end

return Crew
