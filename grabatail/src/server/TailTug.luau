--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Stampede = require(Shared.Stampede)
local Rules = require(Shared.Tug)
local Util = require(Shared.Util)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Tell = require(script.Parent.Tell)

type Seat = { Index: number, Root: BasePart, Last: number, Pulls: number, At: number }
type Event = { Id: string, Serial: number, Round: number, Fill: number, Start: number, Open: boolean, Pulled: number, Seats: { [Player]: Seat } }

local TailTug = {}
local FIRST, READY, REST = 8, 1.5, 2.6
local KEYS = { "TugId", "TugRound", "TugFill", "TugStart", "TugWin" }
local active: Event?
local done: { [string]: boolean } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function live(event: Event): Stampede.Live?
	local found = Stampede.find(now(), Stampede.Tug)
	return if found and found.Id == event.Serial then found else nil
end

local function leave(player: Player)
	local event = active
	local seat = if event then event.Seats[player] else nil
	if not event or not seat then
		return
	end
	event.Seats[player] = nil
	player:SetAttribute("Tugging", nil)
	player:SetAttribute("TugPull", nil)
	if seat.Root.Parent and not player:GetAttribute("Running") then
		seat.Root.Anchored = false
	end
end

local function free(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or humanoid.Sit or root.Anchored then
		return nil
	end
	for _, key in { "PetThrow", "JarThrow", "Running", "Training", "Tugging", "Racing" } do
		if player:GetAttribute(key) then
			return nil
		end
	end
	local gap = root.CFrame.Position - Rules.Site
	return if (gap * Vector3.new(1, 0, 1)).Magnitude <= Rules.Reach + 1 and math.abs(gap.Y - 3) <= 4 then root else nil
end

local function join(player: Player, id: any)
	local event = active
	if not event or id ~= event.Id or event.Seats[player] or not Data.live(player) then
		return
	end
	local root = free(player)
	if not root then
		return
	end
	local taken = {}
	for _, seat in event.Seats do
		taken[seat.Index] = true
	end
	for index = 1, Rules.Seats do
		if not taken[index] then
			event.Seats[player] = { Index = index, Root = root, Last = -1, Pulls = 0, At = os.clock() }
			root.Anchored = true
			root.CFrame = Rules.seat(index)
			player:SetAttribute("Tugging", index)
			return
		end
	end
	Tell.to(player, "Toast", "No room on this tail, wait a moment!", true)
end

local function pull(player: Player, id: any)
	local event = active
	local seat = if event then event.Seats[player] else nil
	if not event or not seat or id ~= event.Id or not event.Open then
		return
	end
	local beat, gap = Rules.beat(now(), event.Start)
	if beat < 0 or beat <= seat.Last then
		return
	end
	seat.Last, seat.At = beat, os.clock()
	seat.Pulls += 1
	event.Pulled = os.clock()
	local crew = 0
	for _, other in event.Seats do
		crew += if other.Last >= beat - 2 then 1 else 0
	end
	event.Fill = math.min(1, event.Fill + (if Rules.good(gap) then 1 else Rules.Weak) / (Rules.Rounds[event.Round].Beats * math.max(crew, 1)))
	player:SetAttribute("TugPull", beat)
	workspace:SetAttribute("TugFill", event.Fill)
end

local function tidy(event: Event)
	for player, seat in event.Seats do
		if player.Parent ~= Players or not seat.Root.Parent or seat.Root.Parent ~= player.Character or (event.Open and os.clock() - seat.At > Rules.Idle) then
			leave(player)
		end
	end
end

local function pay(event: Event)
	local name = Rules.animal(event.Serial, event.Round)
	for player, seat in event.Seats do
		if seat.Pulls >= Rules.Least and Data.live(player) then
			local amount = Rules.pay(Money.rate(player), event.Round)
			Money.add(player, amount, "TailTug")
			Money.tell(player)
			Tell.to(player, "Toast", "It was " .. Util.article(Animals.ByName[name].Show) .. "! +" .. Util.short(amount) .. " coins")
		end
	end
end

local function clear()
	local event = active
	if event then
		for player in event.Seats do
			leave(player)
		end
	end
	active = nil
	for _, key in KEYS do
		workspace:SetAttribute(key, nil)
	end
end

local function round(event: Event, index: number): boolean
	event.Round, event.Fill, event.Start, event.Pulled, event.Open = index, 0, now() + READY, os.clock() + READY, true
	for _, seat in event.Seats do
		seat.Last, seat.Pulls, seat.At = -1, 0, os.clock()
	end
	workspace:SetAttribute("TugWin", nil)
	workspace:SetAttribute("TugFill", 0)
	workspace:SetAttribute("TugStart", event.Start)
	workspace:SetAttribute("TugRound", index)
	while event.Fill < 1 do
		if not live(event) then
			return false
		end
		task.wait(0.1)
		tidy(event)
		if event.Fill > 0 and event.Fill < 1 and os.clock() - event.Pulled > REST then
			event.Fill = math.max(0, event.Fill - Rules.Slip * 0.1)
			workspace:SetAttribute("TugFill", event.Fill)
		end
	end
	event.Open = false
	workspace:SetAttribute("TugWin", now())
	task.wait(Rules.Reveal)
	pay(event)
	task.wait(Rules.Show - Rules.Reveal)
	for _, seat in event.Seats do
		seat.At = os.clock()
	end
	return true
end

local function open(found: Stampede.Live)
	local event: Event = { Id = tostring(found.Id), Serial = found.Id, Round = 0, Fill = 0, Start = 0, Open = false, Pulled = 0, Seats = {} }
	active = event
	done[event.Id] = true
	workspace:SetAttribute("TugId", event.Id)
	for index = 1, #Rules.Rounds do
		local still = live(event)
		if not still or still.Left < FIRST or not round(event, index) then
			break
		end
	end
	clear()
end

function TailTug.start()
	Tell.on("TugIn", join)
	Tell.on("TugPull", pull)
	Tell.on("TugOut", leave)
	Players.PlayerRemoving:Connect(leave)
	task.spawn(function()
		while true do
			task.wait(1)
			local found = Stampede.find(now(), Stampede.Tug)
			if found and not active and not done[tostring(found.Id)] and found.Left > 20 then
				local ok, problem = pcall(open, found)
				if not ok then
					warn(problem)
					clear()
				end
			end
		end
	end)
end

return TailTug
