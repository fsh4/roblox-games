--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Stampede = require(Shared.Stampede)
local Util = require(Shared.Util)
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Tell = require(script.Parent.Tell)

type Hold = { Pet: any, At: number, Root: BasePart, Ended: number?, Done: boolean? }
type Pet = { Part: Part, Prompt: ProximityPrompt, Holds: number, User: Player?, Root: BasePart?, At: number, Paid: boolean, Spot: Vector3, Way: Vector3, Turn: number, Bounce: number? }

local Escape = {}
local HOLD, RANGE, COUNT = 1.2, 9, 12
local AGAIN, STEP = 9, 0.1
local HIT, FREE, BACK = 94 / 30, 5.5, 5.6
local WALK, FLEE, SCARED = 4.5, 9.9, 19.8
local LEAST, SECONDS = 40, 15
local HIGH = Vector3.yAxis * 1.25
local rng = Random.new()
local map = RaycastParams.new()
local pets: { Pet } = {}
local holds: { [Player]: Hold } = {}
local busy: { [Player]: Pet } = {}
local rest: { [Player]: number } = {}
local tries: { [Player]: number } = {}
local folder: Folder?

local function on(): boolean
	return Stampede.find(workspace:GetServerTimeNow(), Stampede.Escape) ~= nil
end

local function clear(a: Vector3, b: Vector3): boolean
	return (a - b).Magnitude < 0.05 or not workspace:Raycast(a, b - a, map)
end

local function safe(at: Vector3): boolean
	if math.abs(at.X) > 98 or at.Z < 49 or at.Z > 181 or (at - Vector3.new(-38, 0, 70)).Magnitude < 10 then
		return false
	end
	for _, side in { Vector3.xAxis, Vector3.zAxis, -Vector3.xAxis, -Vector3.zAxis } do
		if not clear(at + HIGH, at + HIGH + side * 2) then
			return false
		end
	end
	return true
end

local function standing(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 or humanoid.Sit or root.Anchored then
		return nil
	end
	for _, key in { "JarThrow", "Running", "Training", "Tugging", "Racing" } do
		if player:GetAttribute(key) then
			return nil
		end
	end
	return root
end

local function valid(player: Player, pet: Pet): boolean
	local root = standing(player)
	if not root or busy[player] or pet.User or not on() or not pet.Part.Parent or not pet.Prompt.Enabled or (rest[player] or 0) > os.clock() then
		return false
	end
	return (root.CFrame.Position - pet.Part.CFrame.Position).Magnitude <= RANGE + 0.6 and clear(root.CFrame.Position, pet.Part.CFrame.Position) and Data.live(player)
end

local function drop(player: Player)
	local hold = holds[player]
	if hold then
		hold.Pet.Holds -= 1
		holds[player] = nil
	end
end

local function release(pet: Pet)
	local player = pet.User
	if player and busy[player] == pet then
		busy[player] = nil
		player:SetAttribute("PetThrow", nil)
		if pet.Root and pet.Root.Parent and not player:GetAttribute("Running") then
			pet.Root.Anchored = false
		end
	end
end

local function forget(pet: Pet)
	for player, hold in holds do
		if hold.Pet == pet then
			drop(player)
		end
	end
end

local function reset(pet: Pet)
	forget(pet)
	release(pet)
	pet.User = nil
	local spot = Vector3.new(0, 0, 83)
	for _ = 1, 35 do
		local at = Vector3.new(rng:NextNumber(-87, 87), 0, rng:NextNumber(54, 172))
		if safe(at) then
			spot = at
			break
		end
	end
	pet.Spot, pet.Way, pet.Turn = spot, Vector3.xAxis, 0
	pet.Part.CFrame = CFrame.lookAlong(spot + HIGH, pet.Way)
	pet.Part:SetAttribute("Generation", ((pet.Part:GetAttribute("Generation") :: any) or -1) + 1)
	pet.Part:SetAttribute("Start", nil)
	pet.Part:SetAttribute("Thrower", nil)
	pet.Prompt.Enabled = true
end

local function commit(player: Player, hold: Hold)
	if holds[player] ~= hold then
		return
	end
	local pet: Pet = hold.Pet
	if not valid(player, pet) or standing(player) ~= hold.Root or os.clock() - hold.At < HOLD then
		drop(player)
		return
	end
	forget(pet)
	local root = hold.Root
	pet.User, pet.Root, pet.Paid = player, root, false
	pet.At = workspace:GetServerTimeNow()
	pet.Prompt.Enabled = false
	busy[player] = pet
	rest[player] = os.clock() + AGAIN
	root.Anchored = true
	root.CFrame = CFrame.lookAt(root.CFrame.Position, Vector3.new(0, root.CFrame.Position.Y, 7))
	player:SetAttribute("PetThrow", true)
	pet.Part:SetAttribute("Origin", root.CFrame)
	pet.Part:SetAttribute("Thrower", player.UserId)
	pet.Part:SetAttribute("Start", pet.At)
end

local function make(index: number)
	local part = Instance.new("Part")
	part.Name = "EscapePet" .. index
	part.Size = Vector3.one
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PetEscapeThrow"
	prompt.ActionText = "Throw"
	prompt.ObjectText = "Escaped Pet"
	prompt.HoldDuration = HOLD
	prompt.MaxActivationDistance = RANGE
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Parent = part
	local pet: Pet = { Part = part, Prompt = prompt, Holds = 0, At = 0, Paid = false, Spot = Vector3.zero, Way = Vector3.xAxis, Turn = 0 }
	reset(pet)
	prompt.PromptButtonHoldBegan:Connect(function(player)
		local now = os.clock()
		if now < (tries[player] or 0) then
			return
		end
		tries[player] = now + 0.16
		if valid(player, pet) then
			drop(player)
			holds[player] = { Pet = pet, At = now, Root = standing(player) :: BasePart }
			pet.Holds += 1
		end
	end)
	prompt.PromptButtonHoldEnded:Connect(function(player)
		local hold = holds[player]
		if hold and hold.Pet == pet and not hold.Done then
			if os.clock() - hold.At < HOLD - STEP * 1.5 then
				drop(player)
			else
				hold.Ended = os.clock()
			end
		end
	end)
	prompt.Triggered:Connect(function(player)
		local hold = holds[player]
		if not hold or hold.Pet ~= pet or hold.Done then
			return
		end
		local left = HOLD - (os.clock() - hold.At)
		if left > 0.15 or not valid(player, pet) then
			drop(player)
			return
		end
		hold.Done = true
		task.delay(math.max(0, left), commit, player, hold)
	end)
	part.Parent = folder
	table.insert(pets, pet)
end

local function pay(player: Player)
	if Data.live(player) then
		local amount = math.max(LEAST, math.floor(Money.rate(player) * SECONDS))
		Money.add(player, amount, "PetEscape")
		Money.tell(player)
		Tell.to(player, "Toast", "Nice throw! +" .. Util.short(amount) .. " coins")
	end
end

local function flying(pet: Pet, player: Player)
	local age = workspace:GetServerTimeNow() - pet.At
	local root = pet.Root
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not pet.Paid and (not root or not root.Parent or root.Parent ~= character or not root.Anchored or player:GetAttribute("Running") or not humanoid or humanoid.Health <= 0) then
		reset(pet)
		return
	end
	if age >= HIT and not pet.Paid then
		pet.Paid = true
		pay(player)
	end
	if age >= FREE then
		release(pet)
	end
	if age >= BACK then
		reset(pet)
	end
end

local function wander(pet: Pet, dt: number)
	if pet.Holds > 0 then
		return
	end
	local closest, away = SCARED, nil :: Vector3?
	for _, player in Players:GetPlayers() do
		local root = standing(player)
		if root then
			local gap = (pet.Spot - root.CFrame.Position) * Vector3.new(1, 0, 1)
			if gap.Magnitude < closest and gap.Magnitude > 0.01 then
				closest, away = gap.Magnitude, gap.Unit
			end
		end
	end
	pet.Turn -= dt
	if pet.Turn <= 0 then
		local angle = rng:NextNumber(0, 2 * math.pi)
		pet.Way = Vector3.new(math.sin(angle), 0, math.cos(angle))
		pet.Turn = rng:NextNumber(1.3, 3.8)
	end
	if away and not pet.Bounce then
		pet.Way = away
	end
	local to = pet.Spot + pet.Way * dt * (if away then FLEE else WALK)
	if safe(to) and clear(pet.Part.CFrame.Position, to + HIGH) then
		pet.Spot = to
		pet.Part.CFrame = CFrame.lookAlong(to + HIGH, pet.Way)
		if pet.Bounce and os.clock() > pet.Bounce then
			pet.Bounce = nil
		end
	else
		pet.Way = (Vector3.new(rng:NextNumber(-24, 24), 0, 109) - pet.Spot).Unit
		pet.Bounce = os.clock() + 0.7
		pet.Turn = 1
	end
end

local function close()
	for player in holds do
		drop(player)
	end
	for _, pet in pets do
		release(pet)
	end
	table.clear(pets);
	(folder :: Folder):Destroy()
	folder = nil
end

local function step(dt: number)
	local live = on()
	if not live then
		if folder then
			close()
		end
		return
	end
	if not folder then
		local made = Instance.new("Folder")
		made.Name = "PetEscape"
		made.Parent = workspace
		folder = made
		for index = 1, COUNT do
			make(index)
		end
	end
	for player, hold in holds do
		if os.clock() - hold.At > HOLD + 1 or (hold.Ended and not hold.Done and os.clock() - hold.Ended > 0.14) or standing(player) ~= hold.Root or not valid(player, hold.Pet) then
			drop(player)
		end
	end
	for _, pet in pets do
		if pet.User then
			flying(pet, pet.User)
		else
			wander(pet, dt)
		end
	end
end

function Escape.start()
	map.FilterType = Enum.RaycastFilterType.Include
	map.FilterDescendantsInstances = { workspace:WaitForChild("Walk") }
	map.RespectCanCollide = true
	Players.PlayerRemoving:Connect(function(player)
		drop(player)
		if busy[player] then
			reset(busy[player])
		end
		tries[player], rest[player] = nil, nil
	end)
	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since >= STEP then
			local time = math.min(since, 0.2)
			since = 0
			step(time)
		end
	end)
end

return Escape
