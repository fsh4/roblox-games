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

-- a 3D effect at a part (camel grunts)
function SoundController.playAt(part: BasePart, name: string, volume: number?)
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
	s.RollOffMaxDistance = 70
	s.PlaybackSpeed = 0.9 + math.random() * 0.2
	s:Play()
	task.delay(math.max(s.TimeLength, 8), function()
		s:Destroy()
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
	if Config.isJourney() then
		-- the open desert: stronger wind, no town murmur, the same caravan music
		for _, a in Sounds.JOURNEY_AMBIENCE do
			make(a.id, a.volume, SoundService, "KervanSfx", true):Play()
		end
		task.spawn(playlist)
		return
	end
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
