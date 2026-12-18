-- v37/v38 the Sand King's den: on some roads a giant pharaoh's head, buried to the neck in a great dune, lies far
-- out in the sand. A looters' tunnel leads through the dune to his tomb hall: torches, his coffin, chests of gold,
-- and jackals and raiders who keep it.
-- The keepers appear the first time someone comes near, scaled by the party, and fight by day too.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Journey = require(ReplicatedStorage.Shared.Journey)
local Net = require(ReplicatedStorage.Shared.Net)
local JourneyService = require(script.Parent.JourneyService)
local EnemyService = require(script.Parent.EnemyService)
local LifeService = require(script.Parent.LifeService)

local SecretService = {}

-- v38 the lights stay inside: small ranges with shadows on, so no glow leaks out through the walls and the head
SecretService.DEN = { wake = 125, jackals = { 3, 5 }, raiders = { 2, 4 }, torch = { range = 14, brightness = 1.3 } }

local S = { woke = false, made = nil :: any, tick = 0 }
SecretService.state = S

local remotes

local function light(part: BasePart, color: Color3, range: number, brightness: number)
	if part:FindFirstChildOfClass("PointLight") then
		return
	end
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = true
	l.Parent = part
end

function SecretService.dress(model: Instance)
	local D = SecretService.DEN
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			if p.Name == "Torch" then
				light(p, Color3.fromRGB(255, 150, 70), D.torch.range, D.torch.brightness)
			end
		end
	end
end

function SecretService.den(): Model?
	for _, m in JourneyService.state.sites do
		if m:GetAttribute("Kind") == Journey.SECRET.kind then
			return m :: Model
		end
	end
	return nil
end

local function party(): number
	local n = 0
	for _, p in Players:GetPlayers() do
		if not LifeService.isDead(p) then
			n += 1
		end
	end
	return math.max(n, 1)
end

-- the Guard anchors of the den, by role, in world space
function SecretService.spots(model: Instance)
	local out = { Jackal = {}, Raider = {} }
	for _, a in model:GetChildren() do
		if a:IsA("BasePart") and a.Name == "Guard" then
			local role = a:GetAttribute("Role")
			if role and out[role] then
				table.insert(out[role], a.Position)
			end
		end
	end
	return out
end

function SecretService.counts(n: number)
	local D = SecretService.DEN
	return math.min(D.jackals[1] + n - 1, D.jackals[2]), math.min(D.raiders[1] + (n - 1) // 2, D.raiders[2])
end

function SecretService.wake(model: Instance)
	if S.woke then
		return S.made
	end
	S.woke = true
	local spots = SecretService.spots(model)
	local nj, nr = SecretService.counts(party())
	local js, rs = {}, {}
	for i = 1, math.min(nj, #spots.Jackal + #spots.Raider) do
		table.insert(js, spots.Jackal[(i - 1) % #spots.Jackal + 1] + Vector3.new(0, 0, if i > #spots.Jackal then 4 else 0))
	end
	for i = 1, math.min(nr, #spots.Raider) do
		table.insert(rs, spots.Raider[i])
	end
	S.made = EnemyService.guard(js, rs)
	if remotes then
		remotes.Notify:FireAllClients("bad", "THE SAND KING'S DEN", "something stirs inside", "warn")
	end
	return S.made
end

function SecretService.step(dt: number)
	S.tick -= dt
	if S.tick > 0 or S.woke then
		return
	end
	S.tick = 0.5
	local den = SecretService.den()
	if not den then
		return
	end
	local at = den:GetPivot().Position
	local wake = SecretService.DEN.wake
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and not LifeService.isDead(p) then
			local d = root.Position - at
			if Vector3.new(d.X, 0, d.Z).Magnitude < wake then
				SecretService.wake(den)
				return
			end
		end
	end
end

function SecretService.start()
	if not Config.isJourney() then
		return
	end
	remotes = Net.server()
	local prev = JourneyService.onSiteLoaded
	JourneyService.onSiteLoaded = function(i, model, place)
		if prev then
			prev(i, model, place)
		end
		if place.kind == Journey.SECRET.kind then
			SecretService.dress(model)
		end
	end
	local den = SecretService.den()
	if den then
		SecretService.dress(den)
	end
	RunService.Heartbeat:Connect(function(dt)
		local ok, err = pcall(SecretService.step, dt)
		if not ok then
			warn("[Kervan] den: " .. tostring(err))
		end
	end)
end

return SecretService
