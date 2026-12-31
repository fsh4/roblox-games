--!strict
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Jar)
local Stampede = require(Shared.Stampede)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Perks = require(script.Parent.Perks)
local Tell = require(script.Parent.Tell)

type Event = { Id: string, Goal: number, Total: number, Ends: number, Closed: boolean, Last: number, Given: { [number]: number }, Next: { [Player]: number }, Stand: Part }

local PawJar = {}
local THROW, PAUSE, SHOW, GRACE = 2.2, 2.6, 16.5, 180
local KEYS = { "JarId", "JarTotal", "JarGoal", "JarEnds", "JarLaunch" }
local active: Event?
local done: { [string]: boolean } = {}
local locks: { [Player]: BasePart } = {}
local old = DataStoreService:GetDataStore("PawJarDecisions_v1")

local function now(): number
	return workspace:GetServerTimeNow()
end

local function pending(profile: any): { [string]: any }
	profile.JarPending = profile.JarPending or {}
	return profile.JarPending
end

local function give(player: Player, id: string, amount: number, line: string)
	local profile = Data.get(player) :: any
	pending(profile)[id] = nil
	if amount > 0 then
		Money.add(player, amount, "PawJar")
		Money.tell(player)
		Tell.to(player, "Toast", line .. amount .. " coins")
	end
end

local function verdict(player: Player, id: string, entry: any)
	local ok, result = pcall(function()
		return old:UpdateAsync(id, function(before)
			return before or { Refund = true }
		end)
	end)
	local profile = Data.get(player) :: any
	if ok and result and profile and Data.live(player) and pending(profile)[id] == entry then
		give(player, id, if result.Refund then entry.Debit else (result.Shares and result.Shares[tostring(player.UserId)]) or 0, "Coin Jar: +")
	end
end

local function recover(player: Player)
	local profile = Data.get(player) :: any
	if not profile or not Data.live(player) then
		return
	end
	local playing = active
	for id, entry in table.clone(profile.JarPending or {}) do
		if type(entry) ~= "table" or type(entry.Debit) ~= "number" then
			pending(profile)[id] = nil
		elseif (playing ~= nil and playing.Id == id) or os.time() <= (entry.Deadline or 0) then
			continue
		elseif entry.Own then
			give(player, id, entry.Debit, "Coin Jar refund: +")
		else
			verdict(player, id, entry)
		end
	end
end

local function unlock(player: Player, root: BasePart)
	if locks[player] ~= root then
		return
	end
	locks[player] = nil
	player:SetAttribute("JarThrow", nil)
	if root.Parent and not player:GetAttribute("Running") and not player:GetAttribute("PetThrow") then
		root.Anchored = false
	end
end

local function stander(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or humanoid.Sit or root.Anchored or locks[player] then
		return nil
	end
	for _, key in { "PetThrow", "Running", "Training", "Tugging", "Racing" } do
		if player:GetAttribute(key) then
			return nil
		end
	end
	local gap = root.CFrame.Position - Rules.Site
	return if (gap * Vector3.new(1, 0, 1)).Magnitude <= Rules.Reach + 0.5 and math.abs(gap.Y - 3) <= 4 then root else nil
end

local function toss(player: Player, root: BasePart, event: Event, minutes: number)
	locks[player] = root
	root.Anchored = true
	local target = Vector3.new(Rules.Site.X, root.CFrame.Position.Y, Rules.Site.Z)
	local gap = root.CFrame.Position - target
	local out = if gap.Magnitude < 0.1 then Vector3.zAxis else gap.Unit
	root.CFrame = CFrame.lookAt(if gap.Magnitude < 5.8 then target + out * 6 else root.CFrame.Position, target)
	player:SetAttribute("JarThrow", true)
	task.delay(THROW, unlock, player, root)
	Tell.all("JarToss", event.Id, player.UserId, root.CFrame, event.Last, event.Total, minutes)
end

local function request(player: Player, id: any, step: any)
	local event = active
	if not event or event.Closed or id ~= event.Id or now() >= event.Ends or type(step) ~= "number" then
		return
	end
	local minutes = Rules.Steps[step]
	if not minutes or now() < (event.Next[player] or 0) or not Data.live(player) then
		return
	end
	local root = stander(player)
	if not root then
		return
	end
	local given = event.Given[player.UserId] or 0
	if given + minutes > Rules.Each then
		Tell.to(player, "Toast", if given >= Rules.Each then "You gave the most you can. Thank you!" else "That is more than you can give now.", true)
		return
	end
	local cost = Rules.cost(Money.rate(player), minutes)
	if not Money.take(player, cost, "PawJar") then
		Tell.to(player, "Toast", "Not enough coins.", true)
		return
	end
	local book = pending(Data.get(player))
	local entry = book[event.Id] or { Debit = 0, Deadline = os.time() + math.ceil(event.Ends - now()) + GRACE, Own = true }
	entry.Debit += cost
	book[event.Id] = entry
	event.Given[player.UserId] = given + minutes
	event.Next[player] = now() + PAUSE
	event.Total = math.min(event.Goal, event.Total + minutes)
	event.Last = now()
	event.Closed = event.Total >= event.Goal
	workspace:SetAttribute("JarTotal", event.Total)
	player:SetAttribute("JarGiven", event.Given[player.UserId])
	Money.tell(player)
	toss(player, root, event, minutes)
end

local function clear()
	for _, key in KEYS do
		workspace:SetAttribute(key, nil)
	end
	for _, player in Players:GetPlayers() do
		player:SetAttribute("JarGiven", nil)
	end
	active = nil
end

local function finish(event: Event)
	event.Closed = true
	done[event.Id] = true
	event.Stand:Destroy()
	local fill = event.Total / event.Goal
	local launch = math.max(now() + 0.15, event.Last + THROW)
	workspace:SetAttribute("JarLaunch", launch)
	task.wait(launch - now())
	if fill > 0 then
		for _, player in Players:GetPlayers() do
			if Data.live(player) then
				local profile = Data.get(player) :: any
				local entry = pending(profile)[event.Id]
				local debit = if entry then entry.Debit else 0
				local again = profile.JarPaid == event.Id
				profile.JarPaid = event.Id
				give(player, event.Id, if again then debit else Rules.pay(Money.rate(player), fill, debit), "Coin Jar: +")
			end
		end
		if fill >= 1 and ((workspace:GetAttribute("LuckTill") :: any) or 0) < os.time() then
			Perks.lift(nil, Rules.Luck, Rules.LuckMinutes * 60)
			Tell.all("Toast", "Jar full! " .. Rules.Luck .. "x luck for " .. Rules.LuckMinutes .. " min")
		end
	end
	task.wait(SHOW)
	clear()
end

local function stand(): Part
	local part = Instance.new("Part")
	part.Name = "JarStand"
	part.Size = Vector3.one
	part.CFrame = CFrame.new(Rules.Site + Vector3.yAxis * 4)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "JarDonate"
	prompt.ActionText = "Donate"
	prompt.ObjectText = "Coin Jar"
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = Rules.Reach
	prompt.Parent = part
	part.Parent = workspace
	return part
end

local function open(live: Stampede.Live)
	local event: Event = {
		Id = tostring(live.Id), Goal = Rules.goal(#Players:GetPlayers()), Total = 0, Ends = live.Till, Closed = false, Last = 0,
		Given = {}, Next = {}, Stand = stand(),
	}
	active = event
	workspace:SetAttribute("JarTotal", 0)
	workspace:SetAttribute("JarGoal", event.Goal)
	workspace:SetAttribute("JarEnds", event.Ends)
	workspace:SetAttribute("JarId", event.Id)
	while not event.Closed do
		local still = Stampede.find(now(), Stampede.Jar)
		if not still or still.Id ~= live.Id then
			break
		end
		task.wait(0.25)
	end
	finish(event)
end

function PawJar.start()
	Tell.on("JarGive", request)
	Players.PlayerRemoving:Connect(function(player)
		local root = locks[player]
		if root then
			unlock(player, root)
		end
		if active then
			active.Next[player] = nil
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local live = Stampede.find(now(), Stampede.Jar)
			if live and not active and not done[tostring(live.Id)] and live.Left > 5 then
				local ok, problem = pcall(open, live)
				if not ok then
					warn(problem)
					clear()
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(15)
			for _, player in Players:GetPlayers() do
				local profile = Data.get(player) :: any
				if profile and profile.JarPending and next(profile.JarPending) then
					task.spawn(recover, player)
				end
			end
		end
	end)
end

return PawJar
