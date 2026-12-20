-- Death on the road (step 8d, Dead Rails rule): a traveller who dies stays dead. The body lies where it fell and
-- the player watches the others. A friend can bring them back by holding Revive at the body with a bandage
-- (a Healer needs none: it costs 40% of the Healer's own health). The revived get up where they fell, weak.
-- If nobody is left standing the caravan is lost. In the Han nothing of this applies.
-- 8d2: once a caravan a fallen player may get up on their own (Self Revive, 19 Robux, or a revive they saved).
-- When everyone is down the caravan waits GRACE seconds for that before it is lost.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Metrics = require(script.Parent.Metrics)

local LifeService = {}

LifeService.REVIVE_HOLD = 3
LifeService.REVIVE_RANGE = 9
LifeService.REVIVE_HEALTH = 0.4 -- share of max health you get up with
LifeService.HEALER_COST = 0.4 -- share of the Healer's current health a bandage-free revive takes
LifeService.HEALER_MIN = 30 -- a Healer weaker than this cannot pay it
LifeService.GRACE = 20 -- everyone is down: seconds left to get up on your own
LifeService.GRACE_SHOP = 45 -- the purchase window is open: this long
LifeService.RAGDOLL_TIME = 1.4

local dead = {} -- player -> { cause, cf, t }
local S = { ended = false, grace = 0, graceUntil = nil :: number?, asked = {} :: { [any]: number } }
LifeService.dead = dead
LifeService.state = S

local remotes, CargoService, JourneyService, PlayerService, DataService

-- the people on this road (tests put fake players in here)
function LifeService.roster()
	return Players:GetPlayers()
end

function LifeService.isDead(player): boolean
	return dead[player] ~= nil
end

function LifeService.alive()
	local out = {}
	for _, p in LifeService.roster() do
		if not dead[p] then
			table.insert(out, p)
		end
	end
	return out
end

local function notify(player, kind, title, text, icon)
	if not remotes then
		return
	end
	if player == nil then
		remotes.Notify:FireAllClients(kind, title, text, icon)
	elseif typeof(player) == "Instance" and player.Parent then
		remotes.Notify:FireClient(player, kind, title, text, icon)
	end
end

local function endGrace()
	S.grace += 1
	S.graceUntil = nil
	Workspace:SetAttribute("WipeAt", nil)
end

local CAUSE = {
	Thirst = "Died of thirst",
	Warmth = "Froze in the night",
	Raider = "Cut down by raiders",
	Jackal = "Torn apart by jackals",
	Scorpion = "Stung by a scorpion",
	Lightning = "Struck by lightning",
}
function LifeService.causeText(cause: string?): string
	return cause and CAUSE[cause] or "Fell on the Sand Road"
end

-- the body goes limp: every limb joint swaps its Motor6D for a ball socket with limits, so it folds where it falls
function LifeService.ragdoll(character)
	for _, m in character:GetDescendants() do
		if m:IsA("Motor6D") and m.Name ~= "Root" and m.Part0 and m.Part1 then
			local a0 = Instance.new("Attachment")
			a0.Name = "Rag0"
			a0.CFrame = m.C0
			a0.Parent = m.Part0
			local a1 = Instance.new("Attachment")
			a1.Name = "Rag1"
			a1.CFrame = m.C1
			a1.Parent = m.Part1
			local b = Instance.new("BallSocketConstraint")
			b.Name = "Rag"
			b.Attachment0, b.Attachment1 = a0, a1
			b.LimitsEnabled = true
			b.TwistLimitsEnabled = true
			b.UpperAngle = if m.Name == "Neck" or m.Name == "Waist" then 30 else 70
			b.TwistLowerAngle, b.TwistUpperAngle = -40, 40
			b.Parent = m.Part1
			m.Enabled = false
		end
	end
	-- the server owns the falling body (a device that lags or has gone can let it sink through the floor), and every
	-- visible limb collides so it lands on the stud ground like a rag doll (Dead Rails)
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Name == "HumanoidRootPart" then
				d.CanCollide = false
			else
				d.CanCollide = d.Transparency < 1 and d.Parent == character
			end
			d.Massless = false
		end
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and not root.Anchored then
		pcall(root.SetNetworkOwner, root, nil)
	end
	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = true
		hum:ChangeState(Enum.HumanoidStateType.Physics)
	end
	return true
end

-- the body: lie it flat on the ground, anchored, with a Revive prompt for the others. A ragdolled body stays as it
-- fell (anchored where it lies); one that was not is laid flat
local function layBody(player, character)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local pos = root.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { character }
	for _, name in { "Camels", "Loose", "Camp" } do
		local f = Workspace:FindFirstChild(name)
		if f then
			table.insert(ignore, f)
		end
	end
	params.FilterDescendantsInstances = ignore
	-- look from well above: a body that slipped under the floor is lifted back onto it, never left below the map
	local hit = Workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -40, 0), params)
	local above = Workspace:Raycast(pos + Vector3.new(0, 30, 0), Vector3.new(0, -60, 0), params)
	if above and (not hit or above.Position.Y > pos.Y - 0.5) then
		hit = above
	end
	local y = if hit then hit.Position.Y else math.max(pos.Y - 2.5, 0)
	if pos.Y < y - 0.2 then
		character:PivotTo(character:GetPivot() + Vector3.new(0, y + 1 - pos.Y, 0))
		pos = root.Position
	end
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 0.1 then
		look = Vector3.zAxis
	end
	local flatCF = CFrame.lookAt(Vector3.new(pos.X, y + 0.55, pos.Z), Vector3.new(pos.X, y + 0.55, pos.Z) + look.Unit)
	local limp = character:FindFirstChild("Rag", true) ~= nil and hit ~= nil and math.abs(pos.Y - y) < 4
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = limp or d == root
			d.CanCollide = false
		end
	end
	root.Anchored = true
	if not limp then
		character:PivotTo(flatCF * CFrame.Angles(math.rad(-90), 0, 0))
	end
	local rec = dead[player]
	if rec then
		rec.cf = flatCF
	end
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "Revive"
	pr.ActionText = "Revive"
	pr.ObjectText = player.DisplayName
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr.GamepadKeyCode = Enum.KeyCode.ButtonX
	pr.HoldDuration = LifeService.REVIVE_HOLD
	pr.MaxActivationDistance = LifeService.REVIVE_RANGE
	pr.RequiresLineOfSight = false
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr:SetAttribute("Short", "Revive")
	pr:SetAttribute("NotFor", player.UserId)
	pr.Parent = root
	pr.Triggered:Connect(function(by)
		local ok, why = LifeService.revive(by, player)
		if not ok and why then
			notify(by, "warn", "Cannot revive", why, "warn")
		end
	end)
end

-- a rider who dies falls off: the seat's weld would carry the body away on the camel (and anchoring the body
-- later would freeze the camel with it)
function LifeService.unseat(character)
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if seat then
		for _, w in seat:GetChildren() do
			if w:IsA("Weld") and w.Name == "SeatWeld" then
				w:Destroy()
			end
		end
		hum.Sit = false
	end
end

-- a dead traveller who leaves the server: their body stays on the road for the others (Dead Rails), a copy
-- anchored where it lay, without the Revive prompt
function LifeService.keepBody(character)
	if not character or not character.Parent then
		return nil
	end
	character.Archivable = true
	local ok, copy = pcall(character.Clone, character)
	if not ok or not copy then
		return nil
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		elseif d:IsA("ProximityPrompt") or d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	local hum = copy:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local folder = Workspace:FindFirstChild("Bodies")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Bodies"
		folder.Parent = Workspace
	end
	copy.Name = "Body"
	copy.Parent = folder
	return copy
end

-- a player died: they stay down until someone revives them
function LifeService.down(player, cause: string?)
	if dead[player] or S.ended then
		return false
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	dead[player] = { cause = cause, t = os.clock(), cf = root and root.CFrame or nil }
	S.asked[player] = nil
	player:SetAttribute("Dead", true)
	player:SetAttribute("DeathCause", LifeService.causeText(cause))
	player:SetAttribute("Sleeping", false)
	if LifeService.onDeath then
		task.spawn(LifeService.onDeath, player, cause)
	end
	Metrics.death(player, cause, workspace:GetAttribute("JourneyKm"))
	notify(nil, "bad", player.DisplayName .. " has fallen", "revive them with a bandage", "warn")
	if typeof(player) == "Instance" and player.Character then
		local ch = player.Character
		LifeService.unseat(ch)
		pcall(LifeService.ragdoll, ch)
		task.delay(LifeService.RAGDOLL_TIME, function()
			if dead[player] and ch.Parent then
				layBody(player, ch)
			end
		end)
	end
	LifeService.checkWipe()
	return true
end

-- a bandage out of the reviver's bag or arms; returns ok
local function useBandage(player)
	return CargoService ~= nil and CargoService.takeItem ~= nil and CargoService.takeItem(player, "Bandage")
end

local function bodyPos(target)
	local rec = dead[target]
	if rec and rec.cf then
		return rec.cf.Position
	end
	local root = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end

-- returns ok, reason (shown to the reviver)
function LifeService.revive(by, target)
	if S.ended then
		return false, "The caravan has ended"
	end
	if not dead[target] then
		return false, nil
	end
	if dead[by] or by == target then
		return false, nil
	end
	local ch = by.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		return false, nil
	end
	local at = bodyPos(target)
	if at and (Vector3.new(at.X, 0, at.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude > LifeService.REVIVE_RANGE + 3 then
		return false, "Get closer to the body"
	end
	local healer = by:GetAttribute("FreeRevive") == true
	if healer and hum.Health >= LifeService.HEALER_MIN then
		hum.Health -= hum.Health * LifeService.HEALER_COST
	elseif not useBandage(by) then
		return false, if healer then "Too weak to heal - use a bandage" else "You need a bandage"
	end
	local rec = dead[target]
	dead[target] = nil
	endGrace()
	target:SetAttribute("Dead", false)
	target:SetAttribute("DeathCause", nil)
	target:SetAttribute("Thirst", math.max(target:GetAttribute("Thirst") or 0, 40))
	if LifeService.onRevive then
		task.spawn(LifeService.onRevive, by, target)
	end
	notify(nil, "good", target.DisplayName .. " is back up", "revived by " .. by.DisplayName, "check")
	if typeof(target) == "Instance" then
		LifeService.respawn(target, rec and rec.cf)
	end
	return true, nil
end

-- can this fallen player still get up on their own this caravan?
function LifeService.canSelf(player): boolean
	local real = typeof(player) == "Instance" or (type(player) == "table" and player.Store == true)
	return not S.ended and dead[player] ~= nil and real and player:GetAttribute("SelfRevived") ~= true
end

-- get up alone (a bought or saved revive): full health, where you fell. Returns ok
function LifeService.selfRevive(player): boolean
	if not LifeService.canSelf(player) then
		return false
	end
	local rec = dead[player]
	dead[player] = nil
	endGrace()
	player:SetAttribute("SelfRevived", true)
	player:SetAttribute("Dead", false)
	player:SetAttribute("DeathCause", nil)
	player:SetAttribute("Thirst", math.max(player:GetAttribute("Thirst") or 0, 60))
	notify(nil, "good", player.DisplayName .. " got back up", nil, "check")
	if typeof(player) == "Instance" then
		LifeService.respawn(player, rec and rec.cf, true)
	end
	return true
end

-- the Get Up button: use a saved revive, or open the purchase (the shop sets LifeService.prompt)
-- one purchase window per fall: a dead player cannot keep the wipe waiting by asking again and again
function LifeService.requestSelf(player)
	if not LifeService.canSelf(player) then
		return false
	end
	local now = os.clock()
	if S.asked[player] and now - S.asked[player] < 2 then
		return false
	end
	if DataService and (player:GetAttribute("ReviveCredits") or 0) > 0 then
		local used = false
		DataService.change(player, function(d)
			if d.ReviveCredits > 0 then
				d.ReviveCredits -= 1
				used = true
			end
		end)
		if used then
			return LifeService.selfRevive(player)
		end
	end
	if LifeService.prompt then
		local first = S.asked[player] == nil
		S.asked[player] = now
		if first then
			LifeService.hold(LifeService.GRACE_SHOP)
		end
		LifeService.prompt(player)
		return true
	end
	return false
end

-- keep a waiting wipe open at least this long from now
function LifeService.hold(seconds: number)
	if not S.graceUntil then
		return
	end
	local untilT = os.clock() + seconds
	S.grace += 1
	local token = S.grace
	S.graceUntil = untilT
	Workspace:SetAttribute("WipeAt", Workspace:GetServerTimeNow() + seconds)
	task.delay(seconds, function()
		if S.grace == token then
			S.graceUntil = nil
			LifeService.checkWipe(true)
		end
	end)
end

-- the ground under a spot (house floor, oasis bank, the sand); the open plane if nothing is under it
function LifeService.groundAt(pos: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	params.FilterDescendantsInstances = skip
	params.RespectCanCollide = true
	params.IgnoreWater = false
	local hit = Workspace:Raycast(pos + Vector3.new(0, 8, 0), Vector3.new(0, -80, 0), params)
	if hit and hit.Normal.Y > 0.6 then
		return hit.Position
	end
	return Vector3.new(pos.X, 0, pos.Z)
end

-- an upright spot on the ground where the body lay, facing the way it faced
function LifeService.standAt(cf: CFrame): CFrame
	local g = LifeService.groundAt(cf.Position)
	local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	if look.Magnitude < 0.1 then
		look = Vector3.new(cf.UpVector.X, 0, cf.UpVector.Z)
	end
	if look.Magnitude < 0.1 then
		look = Vector3.new(0, 0, -1)
	end
	return CFrame.lookAt(g, g + look.Unit)
end

-- a new body where the old one lay. The road's spawn point moves under the body for this one spawn, so the
-- character is made there on the server and on the player's device alike (a move after the spawn can lose to
-- the device's own physics and drop the player at the far start of the road, where the floor is not loaded)
function LifeService.respawn(player, cf, full: boolean?)
	local spawn = Workspace:FindFirstChild("JourneySpawn") :: SpawnLocation?
	local home = spawn and spawn.CFrame
	if cf then
		local stand = LifeService.standAt(cf)
		if spawn then
			spawn.CFrame = stand + Vector3.new(0, 0.2, 0)
		end
		if JourneyService then
			JourneyService.spawnAt = JourneyService.spawnAt or {}
			JourneyService.spawnAt[player] = stand + Vector3.new(0, 3.2, 0)
		end
	end
	if PlayerService and PlayerService.markTeleport then
		PlayerService.markTeleport(player, 3)
	end
	local old = player.Character
	if old then
		old:Destroy()
	end
	local ok, err = pcall(player.LoadCharacter, player)
	if spawn and home then
		spawn.CFrame = home
	end
	if not ok then
		warn("[Kervan] revive spawn failed: " .. tostring(err))
		return
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Health = hum.MaxHealth * (if full then 1 else LifeService.REVIVE_HEALTH)
	end
	if PlayerService and PlayerService.markTeleport then
		PlayerService.markTeleport(player, 2)
	end
end

-- nobody standing: the caravan is lost (after a grace while someone can still get up on their own)
function LifeService.checkWipe(force: boolean?)
	if S.ended then
		return false
	end
	local roster = LifeService.roster()
	if #roster == 0 or #LifeService.alive() > 0 then
		endGrace()
		return false
	end
	if not force then
		if S.graceUntil then
			return false
		end
		for _, p in roster do
			if LifeService.canSelf(p) then
				S.graceUntil = os.clock()
				LifeService.hold(LifeService.GRACE)
				notify(nil, "bad", "Everyone is down", nil, "warn")
				return false
			end
		end
	end
	endGrace()
	S.ended = true
	Workspace:SetAttribute("CaravanLost", true)
	notify(nil, "bad", "The caravan is lost", nil, "warn")
	if LifeService.onWipe then
		task.spawn(LifeService.onWipe)
	end
	return true
end

-- the road ended another way (the city): nobody can die or be revived any more
function LifeService.close()
	S.ended = true
end

local function onCharacter(player, character)
	local hum = character:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	hum.BreakJointsOnDeath = false
	local max = player:GetAttribute("MaxHealth")
	if type(max) == "number" and max > 0 then
		hum.MaxHealth = max
		if not dead[player] then
			hum.Health = max
		end
	end
	hum.Died:Connect(function()
		if player.Character == character then
			LifeService.down(player, player:GetAttribute("HurtBy"))
		end
	end)
end

function LifeService.start()
	if not Config.isJourney() then
		return
	end
	remotes = Net.server()
	CargoService = require(script.Parent.CargoService)
	JourneyService = require(script.Parent.JourneyService)
	PlayerService = require(script.Parent.PlayerService)
	DataService = require(script.Parent.DataService)
	Players.CharacterAutoLoads = false
	local function added(player)
		player.CharacterAdded:Connect(function(c)
			onCharacter(player, c)
		end)
		if player.Character then
			task.spawn(onCharacter, player, player.Character)
		else
			task.spawn(function()
				local ok, err = pcall(player.LoadCharacter, player)
				if not ok then
					warn("[Kervan] spawn failed: " .. tostring(err))
				end
			end)
		end
	end
	Players.PlayerAdded:Connect(added)
	for _, p in Players:GetPlayers() do
		added(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		if dead[p] and not S.ended then
			pcall(LifeService.keepBody, p.Character)
		end
		dead[p] = nil
		S.asked[p] = nil
		task.defer(LifeService.checkWipe)
	end)
	remotes.Life.OnServerEvent:Connect(function(player, action)
		if action == "leave" and (dead[player] or S.ended) then
			if LifeService.onLeave then
				LifeService.onLeave(player)
			end
		elseif action == "selfrevive" then
			LifeService.requestSelf(player)
		end
	end)
end

return LifeService
