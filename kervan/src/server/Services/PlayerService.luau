-- movement, stamina and settings (D2, F1, J3): the server decides speed, the client only asks
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Needs = require(ReplicatedStorage.Shared.Needs)
local Camp = require(ReplicatedStorage.Shared.Camp)
local DataService = require(script.Parent.DataService)
local Metrics = require(script.Parent.Metrics)

local PlayerService = {}

local records = {}
local remotes

function PlayerService.newState()
	return { stamina = Config.STAMINA_MAX, max = Config.STAMINA_MAX, running = false, exhausted = false, rest = 0 }
end

-- pure step, unit tested: input = { wantRun, moving, canRun, hungry }
function PlayerService.stepStamina(st, dt, input)
	st.max = Config.STAMINA_MAX * (input.hungry and Config.HUNGER_STAMINA_FACTOR or 1) * (input.maxMul or 1)
	st.stamina = math.min(st.stamina, st.max)
	if st.exhausted then
		st.running = false
		st.rest += dt
		if st.rest >= Config.EXHAUST_REST then
			st.stamina = st.max
			st.exhausted = false
		end
	elseif input.wantRun and input.moving and input.canRun and st.stamina > 0 then
		st.running = true
		st.rest = 0
		st.stamina -= Config.STAMINA_MAX / Config.RUN_DRAIN_TIME * dt
		if st.stamina <= 0 then
			st.stamina = 0
			st.exhausted = true
			st.running = false
		end
	else
		st.running = false
		st.rest += dt
		if st.rest >= Config.REGEN_DELAY then
			st.stamina = math.min(st.max, st.stamina + st.max / Config.REGEN_TIME * dt)
		end
	end
	return st
end

-- token bucket per player per remote
local function allow(rec, name, rate)
	local now = os.clock()
	local b = rec.buckets[name]
	if not b then
		b = { tokens = rate, t = now }
		rec.buckets[name] = b
	end
	b.tokens = math.min(rate, b.tokens + (now - b.t) * rate)
	b.t = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

function PlayerService.markTeleport(player, seconds)
	local rec = records[player]
	if rec then
		rec.grace = os.clock() + (seconds or 1.5)
		rec.lastPos = nil
	end
end

function PlayerService.record(player)
	return records[player]
end

-- v22: a punch (or any effort) costs stamina; false when there is not enough
function PlayerService.spendStamina(player, amount: number): boolean
	local rec = records[player]
	local st = rec and rec.state
	if not st or st.exhausted or st.stamina < amount then
		return false
	end
	st.stamina -= amount
	st.rest = 0
	player:SetAttribute("Stamina", math.floor(st.stamina + 0.5))
	return true
end

local function setAttr(player, name, value)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

local function onCharacter(player, character)
	local rec = records[player]
	if not rec then
		return
	end
	rec.state = PlayerService.newState()
	rec.cold = 0
	player:SetAttribute("Freezing", false)
	player:SetAttribute("Sleeping", false)
	rec.lastPos = nil
	rec.grace = os.clock() + 2
	local hum = character:WaitForChild("Humanoid", 10)
	if hum then
		hum.WalkSpeed = Config.WALK_SPEED
	end
end

local function addPlayer(player)
	records[player] = { state = PlayerService.newState(), wantRun = false, buckets = {}, grace = 0, flags = 0 }
	player:SetAttribute("Stamina", Config.STAMINA_MAX)
	player:SetAttribute("StaminaMax", Config.STAMINA_MAX)
	player:SetAttribute("Thirst", 100)
	player:SetAttribute("Running", false)
	player:SetAttribute("Exhausted", false)
	player.CharacterAdded:Connect(function(c)
		onCharacter(player, c)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
	if Config.isJourney() then
		Metrics.onboard(player, "Journey")
		Metrics.road(player, 0)
	else
		Metrics.onboard(player, "Lobby")
	end
end

-- v38 the cold shows: a blue wash over the body that deepens while freezing and fades when warm (everyone sees it)
PlayerService.FROST_COLOR = Color3.fromRGB(110, 170, 255)
function PlayerService.tint(player, char, frost: number)
	local q = math.floor(frost * 20 + 0.5) / 20
	if player:GetAttribute("Frost") ~= q then
		player:SetAttribute("Frost", q)
	end
	if not char then
		return
	end
	local hl = char:FindFirstChild("FrostTint")
	if q <= 0 then
		if hl then
			hl:Destroy()
		end
		return
	end
	if not hl then
		hl = Instance.new("Highlight")
		hl.Name = "FrostTint"
		hl.FillColor = PlayerService.FROST_COLOR
		hl.OutlineTransparency = 1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = char
	end
	local want = 1 - 0.6 * q
	if math.abs(hl.FillTransparency - want) > 0.01 then
		hl.FillTransparency = want
	end
end

local checkClock = 0
local function step(dt)
	checkClock += dt
	local doCheck = checkClock >= Config.SPEED_CHECK_INTERVAL
	local elapsed = checkClock
	if doCheck then
		checkClock = 0
	end
	for player, rec in records do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then
			local st = rec.state
			PlayerService.stepStamina(st, dt, {
				wantRun = rec.wantRun,
				moving = hum.MoveDirection.Magnitude > 0.1 and not hum.Sit, -- riding a camel costs no breath
				canRun = Config.isJourney() and (player:GetAttribute("Thirst") or 100) > 0,
				maxMul = player:GetAttribute("StaminaMul") or 1,
			})
			local mul = (player:GetAttribute("SpeedMul") or 1) * (player:GetAttribute("AdminSpeed") or 1)
			local speed = (st.running and Config.RUN_SPEED or Config.WALK_SPEED) * mul
			local drag = player:GetAttribute("DragSpeed")
			if drag then
				speed = math.min(speed, drag)
			end
			if (player:GetAttribute("CaravanZone") or 0) ~= 0 then
				speed = 0
			end
			if hum.WalkSpeed ~= speed then
				hum.WalkSpeed = speed
			end
			if Config.isJourney() then
				local hour = workspace:GetAttribute("Hour") or 12
				local asleep = player:GetAttribute("Sleeping") == true
				local cover = asleep or player:GetAttribute("Sheltered") == true
				local temp = Needs.temperature(hour, workspace:GetAttribute("Weather"), workspace:GetAttribute("WeatherLevel"), cover, workspace:GetAttribute("Chill"))
				temp += workspace:GetAttribute("AdminTemp") or 0
				local heat = PlayerService.extraHeat
				if heat then
					temp += heat(player, root, hum)
				end
				setAttr(player, "Temp", math.floor(temp + 0.5))
				local cold = Needs.coldHurt(temp) * (player:GetAttribute("ChillMul") or 1)
				setAttr(player, "Freezing", cold > 0)
				rec.frost = Needs.frost(rec.frost or 0, cold > 0, dt)
				PlayerService.tint(player, char, rec.frost)
				if cold > 0 then
					rec.cold = (rec.cold or 0) + cold * dt
					if rec.cold >= 1 then
						local whole = math.floor(rec.cold)
						rec.cold -= whole
						player:SetAttribute("HurtBy", "Warmth")
						hum:TakeDamage(whole)
					end
				end
				if asleep and hum.Health < hum.MaxHealth then
					hum.Health = math.min(hum.MaxHealth, hum.Health + Camp.SLEEP_HEAL * dt)
				end
				local word, key = Needs.feel(temp)
				if rec.feel ~= key then
					local before = rec.feel
					rec.feel = key
					if before and remotes and (key == "hot" or key == "cold") then
						local text = if key == "hot"
							then string.format("%d\u{00B0}C - water drains %.1fx faster, find shade", math.floor(temp), Needs.heatFactor(temp))
							elseif cold > 0 then string.format("%d\u{00B0}C - the cold is hurting you: a fire, a roof or a tent", math.floor(temp))
							else string.format("%d\u{00B0}C - it will get colder tonight", math.floor(temp))
						remotes.Notify:FireClient(player, "warn", word, text, if key == "hot" then "warn" else "cold")
					end
				end
				local water = Needs.rates(temp, st.running, hum.Sit)
				if asleep then
					water *= Camp.SLEEP_DRAIN
				end
				if workspace:GetAttribute("Weather") == "Rain" and not cover then
					water *= 1 - (workspace:GetAttribute("WeatherLevel") or 0)
				end
				rec.thirst = (rec.thirst or 0) + dt * water
				if rec.thirst >= 1 then
					local whole = math.floor(rec.thirst)
					rec.thirst -= whole
					player:SetAttribute("Thirst", math.max(0, (player:GetAttribute("Thirst") or 100) - whole))
				end
			end
			setAttr(player, "Stamina", math.floor(st.stamina + 0.5))
			setAttr(player, "StaminaMax", st.max)
			setAttr(player, "Running", st.running)
			setAttr(player, "Exhausted", st.exhausted)
			if doCheck then
				local pos = root.Position
				if rec.lastPos and os.clock() > rec.grace and not hum.Sit then
					local d = Vector3.new(pos.X - rec.lastPos.X, 0, pos.Z - rec.lastPos.Z).Magnitude
					if d > Config.SPEED_LIMIT * mul * elapsed + Config.SPEED_SLACK then
						rec.flags += 1
						player:SetAttribute("SpeedFlags", rec.flags)
						char:PivotTo(CFrame.new(rec.lastPos) * root.CFrame.Rotation)
						pos = rec.lastPos
					end
				end
				rec.lastPos = pos
			end
		end
	end
end
PlayerService.step = step

local function sendSettings(player)
	local data = DataService.get(player)
	if data then
		remotes.Settings:FireClient(player, data.Settings)
	end
end

function PlayerService.start()
	remotes = Net.server()
	Players.PlayerAdded:Connect(addPlayer)
	for _, p in Players:GetPlayers() do
		addPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		records[p] = nil
		Metrics.forget(p)
	end)
	remotes.RunIntent.OnServerEvent:Connect(function(player, want)
		local rec = records[player]
		if not rec or type(want) ~= "boolean" or not allow(rec, "run", Config.RUN_INTENT_RATE) then
			return
		end
		rec.wantRun = want
	end)
	remotes.SetSetting.OnServerEvent:Connect(function(player, key, value)
		local rec = records[player]
		if not rec or type(key) ~= "string" or not allow(rec, "set", Config.SETTING_RATE) then
			return
		end
		if key == "__sync" then
			sendSettings(player)
			return
		end
		local clean = Config.validateSetting(key, value)
		if clean == nil then
			return
		end
		DataService.change(player, function(d)
			d.Settings[key] = clean
		end)
		sendSettings(player)
	end)
	DataService.Loaded:Connect(function(player)
		sendSettings(player)
	end)
	RunService.Heartbeat:Connect(step)
end

return PlayerService
