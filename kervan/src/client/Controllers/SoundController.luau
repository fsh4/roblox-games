-- Lobby sound: a music playlist, a wind + crowd bed, camel grunts in the world, and one-shot SFX for the UI
-- and the shop. Two SoundGroups follow the Music / Sound effects settings.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Sounds = require(Shared.Sounds)
local SoundTrim = require(Shared.SoundTrim)

local SoundController = {}

local groups = {}

local function group(name)
	local g = SoundService:FindFirstChild(name)
	if not g then
		g = Instance.new("SoundGroup")
		g.Name = name
		g.Parent = SoundService
	end
	groups[name] = g
	return g
end

function SoundController.setVolumes(music: number, sfx: number)
	group("KervanMusic").Volume = music
	group("KervanSfx").Volume = sfx
end

local function make(id, volume, parent, grp, looped)
	local s = Instance.new("Sound")
	s.SoundId = Sounds.asset(id)
	s.Volume = volume
	s.Looped = looped or false
	s.SoundGroup = groups[grp]
	s.Parent = parent
	return s
end

-- a looped layer (ambience, weather, riding) with its equalizer, if it has one
local function layer(a, volume, grp)
	local s = make(a.id, volume, SoundService, grp, true)
	if a.low then
		local eq = Instance.new("EqualizerSoundEffect")
		eq.LowGain, eq.MidGain, eq.HighGain = a.low, a.mid, a.high
		eq.Parent = s
	end
	return s
end

-- a one-shot at its measured level, past the silence at the head of the recording
local function shot(id, volume, parent)
	local trim = SoundTrim[id]
	local s = make(id, volume * (if trim then trim[1] else 1), parent, "KervanSfx")
	if trim then
		s.TimePosition = trim[2]
	end
	return s
end

-- a one-shot ends by itself; a long recording fades out instead of being cut
local function retire(s, after)
	s.Ended:Once(function()
		s:Destroy()
	end)
	task.delay(after, function()
		if s.Parent then
			TweenService:Create(s, TweenInfo.new(1.2), { Volume = 0 }):Play()
			task.wait(1.3)
			s:Destroy()
		end
	end)
end

-- a one-shot 2D effect
function SoundController.play(name: string, volume: number?, pitch: number?)
	local id = Sounds.SFX[name]
	if type(id) == "table" then
		id = id[math.random(1, #id)]
	end
	if not id then
		return
	end
	local s = shot(id, volume or 0.6, SoundService)
	s.PlaybackSpeed = pitch or 1
	s:Play()
	retire(s, 9)
end

-- a gust that rises and dies away
function SoundController.swell(name: string, volume: number)
	local s = make(Sounds.SFX[name], 0, SoundService, "KervanSfx")
	s.TimePosition = math.random() * 18
	s:Play()
	TweenService:Create(s, TweenInfo.new(3, Enum.EasingStyle.Sine), { Volume = volume }):Play()
	task.delay(5 + math.random() * 3, function()
		TweenService:Create(s, TweenInfo.new(4, Enum.EasingStyle.Sine), { Volume = 0 }):Play()
		task.wait(4.1)
		s:Destroy()
	end)
end

-- a 3D effect at a part (camel grunts, hooves, birds)
function SoundController.playAt(part: BasePart, name: string, volume: number?, far: number?, pitch: number?)
	local id = Sounds.SFX[name]
	if type(id) == "table" then
		id = id[math.random(1, #id)]
	end
	if not id or not part then
		return
	end
	local s = shot(id, volume or 0.7, part)
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = far or 70
	s.PlaybackSpeed = (pitch or 1) * (0.9 + math.random() * 0.2)
	s:Play()
	retire(s, 6.5)
end

-- a looped bed that can be faded (weather, ambience)
function SoundController.bed(list: { any }, grp: string?): { Sound }
	local out = {}
	for _, a in list do
		local s = layer(a, 0, grp or "KervanSfx")
		s:SetAttribute("Full", a.volume)
		s:Play()
		table.insert(out, s)
	end
	return out
end

function SoundController.fade(bed: { Sound }, k: number, dt: number)
	for _, s in bed do
		local want = (s:GetAttribute("Full") or 0.3) * k
		s.Volume += (want - s.Volume) * math.clamp(dt * 1.5, 0, 1)
	end
end

local function nightness(): number
	local t = game:GetService("Lighting").ClockTime
	if t >= 7 and t <= 17.5 then
		return 0
	elseif t >= 19 or t <= 5.5 then
		return 1
	elseif t > 17.5 then
		return (t - 17.5) / 1.5
	end
	return (7 - t) / 1.5
end

-- hooves: every camel near you thumps the sand in a four-beat walk, a two-beat trot or a three-beat gallop. The
-- speed is smoothed (positions reach the client in steps, so a frame-by-frame delta is mostly zero)
local function hooves()
	local last, speed, acc, beat = {}, {}, {}, {}
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		local folder = Workspace:FindFirstChild("Camels")
		local me = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		local cam = Workspace.CurrentCamera
		if not folder or not (me or cam) then
			return
		end
		local ear = if cam then cam.CFrame.Position else me.Position
		for _, m in folder:GetChildren() do
			local root = m:FindFirstChild("Root")
			if root and root:IsA("BasePart") then
				local p = root.Position
				local prev = last[m] or p
				last[m] = p
				local vel = root.AssemblyLinearVelocity
				local v1 = Vector3.new(vel.X, 0, vel.Z).Magnitude
				local v2 = Vector3.new(p.X - prev.X, 0, p.Z - prev.Z).Magnitude / math.max(dt, 1e-3)
				local raw = math.max(v1, if v2 < 80 then v2 else 0)
				local sv = speed[m] or 0
				sv += (raw - sv) * math.clamp(dt * (if raw > sv then 6 else 2), 0, 1)
				speed[m] = sv
				local d = (p - ear).Magnitude
				if d < 70 and sv > 1.5 then
					acc[m] = (acc[m] or 0) + dt
					local gait = if sv > 24 then 3 elseif sv > 17 then 2 else 4
					local cycle = math.clamp(11 / sv, 0.36, 1.6)
					local every = cycle / gait
					if gait == 3 then
						every = cycle * (if (beat[m] or 0) % 3 == 2 then 0.5 else 0.25)
					end
					if acc[m] >= every then
						acc[m] = 0
						beat[m] = (beat[m] or 0) + 1
						local mine = m.Name == Players.LocalPlayer:GetAttribute("CamelName")
						local loud = math.clamp(0.16 + sv / 110, 0.18, 0.4) * (if mine then 1 else 0.55)
						if (beat[m] % gait) == 0 then
							loud *= 1.2
						end
						SoundController.playAt(root, "hoof", loud, 60, (if sv > 24 then 0.8 elseif sv > 17 then 0.74 else 0.68) + math.random() * 0.06)
					end
				else
					acc[m] = 0
				end
			end
		end
		for m in last do
			if not m.Parent then
				last[m], speed[m], acc[m], beat[m] = nil, nil, nil, nil
			end
		end
	end)
end

-- drinking and eating: gulps and chews while the local player holds USE
local function useSounds()
	local me = Players.LocalPlayer
	task.spawn(function()
		while true do
			local verb = me:GetAttribute("UsingLocal")
			if verb == "Drink" then
				SoundController.play("gulp", 0.55)
				task.wait(0.55 + math.random() * 0.2)
			elseif verb == "Eat" then
				SoundController.play("chew", 0.5, 0.95 + math.random() * 0.15)
				task.wait(0.7)
			elseif verb == "Bandage" then
				SoundController.play("rustle", 0.45)
				task.wait(0.9)
			elseif verb == "Burn" then
				SoundController.play("rustle", 0.4, 0.8)
				task.wait(0.5)
			elseif verb == "Pitch" then
				SoundController.play("cloth", 0.5)
				task.wait(0.45)
			else
				me:GetAttributeChangedSignal("UsingLocal"):Wait()
			end
		end
	end)
end

-- a music moment on the road: one track faded in, held, faded out; a new cue waits for the last one to end
local cueSound: Sound? = nil
function SoundController.cue(name: string)
	local c = Sounds.CUES[name]
	if not c or (cueSound and cueSound.Parent) or workspace:GetAttribute("Mode") ~= "Journey" then
		return
	end
	local s = make(c.id, 0, SoundService, "KervanMusic")
	cueSound = s
	s:Play()
	TweenService:Create(s, TweenInfo.new(4), { Volume = c.volume }):Play()
	task.delay(c.hold, function()
		if s.Parent then
			TweenService:Create(s, TweenInfo.new(8), { Volume = 0 }):Play()
			task.wait(8.5)
			s:Destroy()
		end
	end)
	s.Ended:Connect(function()
		s:Destroy()
	end)
end

local function playlist()
	local t = Sounds.MUSIC[1]
	local s = make(t.id, t.volume, SoundService, "KervanMusic", true)
	s:Play()
end

function SoundController.start()
	group("KervanMusic")
	group("KervanSfx")
	local d = Config.defaultSettings()
	SoundController.setVolumes(d.VolumeMusic or 0.7, d.VolumeSounds or 1)
	useSounds()
	if Config.isJourney() then
		-- the open desert (Dead Rails style): no music, a wind bed by day, crickets and cold gusts by night, hooves
		local day, dusk, night = {}, {}, {}
		for _, a in Sounds.JOURNEY_AMBIENCE do
			table.insert(if a.night then night elseif a.dusk then dusk else day, a)
		end
		local dayBed, duskBed, nightBed = SoundController.bed(day), SoundController.bed(dusk), SoundController.bed(night)
		local lastHour = game:GetService("Lighting").ClockTime
		game:GetService("RunService").Heartbeat:Connect(function(dt)
			local n = nightness()
			local t = game:GetService("Lighting").ClockTime
			if lastHour < Sounds.DUSK_HOUR and t >= Sounds.DUSK_HOUR and t - lastHour < 1 then
				SoundController.cue("dusk")
			end
			lastHour = t
			local dd = math.min(math.abs(t - 6), math.abs(t - 18.4))
			local duskK = math.clamp(1 - dd / 1.6, 0, 1)
			local calm = 1 - (Workspace:GetAttribute("StormLevel") or 0) * 0.85
			SoundController.fade(dayBed, (1 - n * 0.75) * calm, dt)
			SoundController.fade(duskBed, duskK * calm, dt)
			SoundController.fade(nightBed, n * calm, dt)
		end)
		local ride = {}
		for key, a in Sounds.RIDE do
			local snd = layer(a, 0, "KervanSfx")
			snd.TimePosition = math.random() * 5
			snd:Play()
			ride[key] = { sound = snd, volume = a.volume }
		end
		local rideSpeed = 0
		game:GetService("RunService").Heartbeat:Connect(function(dt)
			local name = Players.LocalPlayer:GetAttribute("CamelName")
			local folder = Workspace:FindFirstChild("Camels")
			local camel = folder and name and folder:FindFirstChild(name)
			local root = camel and camel:FindFirstChild("Root")
			local me = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
			local v = 0
			if root and me and (root.Position - me.Position).Magnitude < 40 then
				local vel = root.AssemblyLinearVelocity
				v = Vector3.new(vel.X, 0, vel.Z).Magnitude
			end
			rideSpeed += (v - rideSpeed) * math.clamp(dt * 3, 0, 1)
			local k = math.clamp(rideSpeed / Config.CAMEL.GALLOP, 0, 1)
			local moving = math.clamp(rideSpeed / Config.CAMEL.WALK, 0, 1)
			ride.air.sound.Volume = ride.air.volume * k * k
			ride.air.sound.PlaybackSpeed = 0.85 + 0.3 * k
			ride.bells.sound.Volume = ride.bells.volume * moving
			ride.bells.sound.PlaybackSpeed = 0.92 + 0.16 * k
			ride.ropes.sound.Volume = ride.ropes.volume * moving
		end)
		task.spawn(function()
			while true do
				task.wait(22 + math.random() * 30)
				if (Workspace:GetAttribute("StormLevel") or 0) < 0.3 then
					local list = if nightness() > 0.5 then Sounds.ACCENTS.night else Sounds.ACCENTS.day
					local a = list[math.random(1, #list)]
					if a.swell then
						SoundController.swell(a.name, a.volume)
					else
						SoundController.play(a.name, a.volume, 0.9 + math.random() * 0.2)
					end
				end
			end
		end)
		hooves()
		task.delay(6, function()
			SoundController.cue("dawn")
		end)
		return
	end
	hooves()
	for _, a in Sounds.AMBIENCE do
		layer(a, a.volume, "KervanSfx"):Play()
	end
	task.spawn(playlist)
	-- a lobby camel grunts now and then (each client picks its own moments)
	task.spawn(function()
		local folder = Workspace:WaitForChild("Camels", 60)
		while folder do
			task.wait(7 + math.random() * 9)
			local list = folder:GetChildren()
			local m = list[math.random(1, math.max(1, #list))]
			local root = m and m:FindFirstChild("Root")
			local me = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
			if root and me and (root.Position - me.Position).Magnitude < 70 then
				SoundController.playAt(root, "grunt", 0.55)
			end
		end
	end)
end

return SoundController
