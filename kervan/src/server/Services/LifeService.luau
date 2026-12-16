-- Death on the road (step 8d, Dead Rails rule): a traveller who dies stays dead. The body lies where it fell and
-- the player watches the others. A friend can bring them back by holding Revive at the body with a bandage
-- (a Healer needs none: it costs 40% of the Healer's own health). The revived get up where they fell, weak.
-- If nobody is left standing the caravan is lost. In the Han nothing of this applies.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)

local LifeService = {}

LifeService.REVIVE_HOLD = 3
LifeService.REVIVE_RANGE = 9
LifeService.REVIVE_HEALTH = 0.4 -- share of max health you get up with
LifeService.HEALER_COST = 0.4 -- share of the Healer's current health a bandage-free revive takes
LifeService.HEALER_MIN = 30 -- a Healer weaker than this cannot pay it

local dead = {} -- player -> { cause, cf, t }
local S = { ended = false }
LifeService.dead = dead
LifeService.state = S

local remotes, CargoService, JourneyService, PlayerService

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

local CAUSE = {
	Thirst = "Died of thirst",
	Hunger = "Starved",
	Warmth = "Froze in the night",
}
function LifeService.causeText(cause: string?): string
	return cause and CAUSE[cause] or "Fell on the Sand Road"
end

-- the body: lie it flat on the ground, anchored, with a Revive prompt for the others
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
	local hit = Workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -40, 0), params)
	local y = if hit then hit.Position.Y else pos.Y - 2.5
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 0.1 then
		look = Vector3.zAxis
	end
	local flatCF = CFrame.lookAt(Vector3.new(pos.X, y + 0.55, pos.Z), Vector3.new(pos.X, y + 0.55, pos.Z) + look.Unit)
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == root
			d.CanCollide = false
		end
	end
	root.Anchored = true
	character:PivotTo(flatCF * CFrame.Angles(math.rad(-90), 0, 0))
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

-- a player died: they stay down until someone revives them
function LifeService.down(player, cause: string?)
	if dead[player] or S.ended then
		return false
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	dead[player] = { cause = cause, t = os.clock(), cf = root and root.CFrame or nil }
	player:SetAttribute("Dead", true)
	player:SetAttribute("DeathCause", LifeService.causeText(cause))
	player:SetAttribute("Sleeping", false)
	if LifeService.onDeath then
		task.spawn(LifeService.onDeath, player, cause)
	end
	notify(nil, "bad", player.DisplayName .. " has fallen", "hold Revive at the body with a bandage", "warn")
	if typeof(player) == "Instance" and player.Character then
		local ch = player.Character
		task.delay(1.2, function()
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
	target:SetAttribute("Dead", false)
	target:SetAttribute("DeathCause", nil)
	target:SetAttribute("Thirst", math.max(target:GetAttribute("Thirst") or 0, 40))
	target:SetAttribute("Hunger", math.max(target:GetAttribute("Hunger") or 0, 40))
	target:SetAttribute("Warmth", math.max(target:GetAttribute("Warmth") or 0, 60))
	if LifeService.onRevive then
		task.spawn(LifeService.onRevive, by, target)
	end
	notify(nil, "good", target.DisplayName .. " is back on their feet", "revived by " .. by.DisplayName, "check")
	if typeof(target) == "Instance" then
		LifeService.respawn(target, rec and rec.cf)
	end
	return true, nil
end

-- a new body where the old one lay
function LifeService.respawn(player, cf)
	if JourneyService and cf then
		JourneyService.spawnAt = JourneyService.spawnAt or {}
		JourneyService.spawnAt[player] = cf + Vector3.new(0, 3, 0)
	end
	local old = player.Character
	if old then
		old:Destroy()
	end
	local ok, err = pcall(player.LoadCharacter, player)
	if not ok then
		warn("[Kervan] revive spawn failed: " .. tostring(err))
		return
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Health = hum.MaxHealth * LifeService.REVIVE_HEALTH
	end
	if PlayerService and PlayerService.markTeleport then
		PlayerService.markTeleport(player, 2)
	end
end

-- nobody standing: the caravan is lost
function LifeService.checkWipe()
	if S.ended then
		return false
	end
	local roster = LifeService.roster()
	if #roster == 0 or #LifeService.alive() > 0 then
		return false
	end
	S.ended = true
	Workspace:SetAttribute("CaravanLost", true)
	notify(nil, "bad", "The caravan is lost", "nobody is left standing on the Sand Road", "warn")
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
		dead[p] = nil
		task.defer(LifeService.checkWipe)
	end)
	remotes.Life.OnServerEvent:Connect(function(player, action)
		if action == "leave" and (dead[player] or S.ended) then
			if LifeService.onLeave then
				LifeService.onLeave(player)
			end
		end
	end)
end

return LifeService
