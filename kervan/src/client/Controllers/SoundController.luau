-- Lobby sound: a music playlist, a wind + crowd bed, camel grunts in the world, and one-shot SFX for the UI
-- and the shop. Two SoundGroups follow the Music / Sound effects settings.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Sounds = require(Shared.Sounds)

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

-- a one-shot 2D effect
function SoundController.play(name: string, volume: number?, pitch: number?)
	local id = Sounds.SFX[name]
	if type(id) == "table" then
		id = id[math.random(1, #id)]
	end
	if not id then
		return
	end
	local s = make(id, volume or 0.6, SoundService, "KervanSfx")
	s.PlaybackSpeed = pitch or 1
	s.PlayOnRemove = false
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
	task.delay(10, function()
		if s.Parent then
			s:Destroy()
		end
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
	local s = make(id, volume or 0.7, part, "KervanSfx")
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = far or 70
	s.PlaybackSpeed = (pitch or 1) * (0.9 + math.random() * 0.2)
	s:Play()
	task.delay(8, function()
		s:Destroy()
	end)
end

-- a looped bed that can be faded (weather, ambience)
function SoundController.bed(list: { any }, grp: string?): { Sound }
	local out = {}
	for _, a in list do
		local s = make(a.id, 0, SoundService, grp or "KervanSfx", true)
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

-- hooves: every camel near you thumps the sand at a rate from its speed
local function hooves()
	local last = {}
	local acc = {}
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		local folder = Workspace:FindFirstChild("Camels")
		local me = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if not folder or not me then
			return
		end
		for _, m in folder:GetChildren() do
			local root = m:FindFirstChild("Root")
			if root and root:IsA("BasePart") then
				local p = root.Position
				local prev = last[m] or p
				last[m] = p
				local d = (p - me.Position).Magnitude
				local v = Vector3.new(p.X - prev.X, 0, p.Z - prev.Z).Magnitude / math.max(dt, 1e-3)
				if d < 70 and v > 2 and v < 60 then
					acc[m] = (acc[m] or 0) + dt
					local every = math.clamp(6.5 / v, 0.18, 0.6)
					if acc[m] >= every then
						acc[m] = 0
						local vol = math.clamp(0.25 + v / 60, 0.3, 0.75)
						SoundController.playAt(root, "hoof", vol, 60, if v > 24 then 1.1 else 0.95)
					end
				else
					acc[m] = 0
				end
			end
		end
		for m in last do
			if not m.Parent then
				last[m] = nil
				acc[m] = nil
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
			else
				me:GetAttributeChangedSignal("UsingLocal"):Wait()
			end
		end
	end)
end

local function playlist()
	local list = Sounds.MUSIC
	local i = math.random(1, #list)
	while true do
		local t = list[i]
		local s = make(t.id, t.volume, SoundService, "KervanMusic")
		s:Play()
		s.Ended:Wait()
		s:Destroy()
		task.wait(4)
		i = i % #list + 1
	end
end

function SoundController.start()
	group("KervanMusic")
	group("KervanSfx")
	local d = Config.defaultSettings()
	SoundController.setVolumes(d.VolumeMusic or 0.7, d.VolumeSounds or 1)
	useSounds()
	if Config.isJourney() then
		-- the open desert (Dead Rails style): no music, a wind bed by day, crickets and cold gusts by night, hooves
		local day, night = {}, {}
		for _, a in Sounds.JOURNEY_AMBIENCE do
			table.insert(if a.night then night else day, a)
		end
		local dayBed, nightBed = SoundController.bed(day), SoundController.bed(night)
		game:GetService("RunService").Heartbeat:Connect(function(dt)
			local n = nightness()
			local calm = 1 - (Workspace:GetAttribute("StormLevel") or 0) * 0.8
			SoundController.fade(dayBed, (1 - n * 0.7) * calm, dt)
			SoundController.fade(nightBed, n * calm, dt)
		end)
		hooves()
		return
	end
	hooves()
	for _, a in Sounds.AMBIENCE do
		make(a.id, a.volume, SoundService, "KervanSfx", true):Play()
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
