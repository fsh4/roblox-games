--!strict
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Assets = require(script.Parent.Assets)

local Audio = { Music = true, Effects = true }

local volume: { [string]: number } = {
	Grab = 0.5, Yank = 0.5, Leap = 0.42, Land = 0.5, Perfect = 0.4, Coin = 0.22, Honey = 0.4, Bonk = 0.5, Smash = 0.45, Tumble = 0.45, Splat = 0.5, New = 0.42, Click = 0.3, World = 0.4, Hitch = 0.4,
	Warn = 0.3, Mad = 0.35, Buy = 0.45, Gallop = 0.22, Slide = 0.14, Cannon = 0.45, Count = 0.2, Record = 0.45,
	Roar = 0.28, Trumpet = 0.28, Growl = 0.3, Neigh = 0.3, Squeak = 0.3, Screech = 0.3, Baa = 0.34, Goat = 0.34,
}
local group = Instance.new("SoundGroup")
group.Name = "Effects"
group.Volume = 1
group.Parent = SoundService
local band = Instance.new("SoundGroup")
band.Name = "Music"
band.Volume = 1
band.Parent = SoundService

local pools: { [string]: { Sound } } = {}
local loops: { [string]: Sound } = {}
local lastAt: { [string]: number } = {}

local function make(name: string): Sound?
	local id = Assets.Sounds[name]
	if not id then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.SoundGroup = group
	sound.Parent = group
	return sound
end

function Audio.play(name: string, pitch: number?, loud: number?)
	if not Audio.Effects then
		return
	end
	local now = os.clock()
	if now - (lastAt[name] or 0) < 0.035 then
		return
	end
	lastAt[name] = now
	local pool = pools[name]
	if not pool then
		pool = {}
		pools[name] = pool
	end
	local found: Sound?
	for _, sound in pool do
		if not sound.IsPlaying then
			found = sound
			break
		end
	end
	if not found then
		if #pool >= 5 then
			found = pool[1]
		else
			found = make(name)
			if found then
				table.insert(pool, found)
			end
		end
	end
	if found then
		found.Volume = (volume[name] or 0.4) * (loud or 1)
		found.PlaybackSpeed = pitch or 1
		found.TimePosition = 0
		found:Play()
	end
end

function Audio.loop(name: string, level: number, pitch: number?)
	local sound = loops[name]
	if not sound then
		if level <= 0 then
			return
		end
		local made = make(name)
		if not made then
			return
		end
		sound = made
		sound.Looped = true
		sound.Volume = 0
		loops[name] = sound
	end
	local goal = if Audio.Effects then level * (volume[name] or 0.3) else 0
	sound.Volume += (goal - sound.Volume) * 0.2
	if pitch then
		sound.PlaybackSpeed = pitch
	end
	if sound.Volume > 0.004 and not sound.IsPlaying then
		sound:Play()
	elseif sound.Volume <= 0.004 and sound.IsPlaying then
		sound:Stop()
	end
end

function Audio.place(name: string, at: Vector3, loud: number, far: number, parent: Instance): Sound?
	local sound = make(name)
	if sound then
		local spot = Instance.new("Part")
		spot.Name = "Voice"
		spot.Anchored = true
		spot.CanCollide, spot.CanTouch, spot.CanQuery, spot.CastShadow = false, false, false, false
		spot.Transparency = 1
		spot.Size = Vector3.one
		spot.CFrame = CFrame.new(at)
		spot.Parent = parent
		sound.Looped = true
		sound.Volume = loud
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = far * 0.12
		sound.RollOffMaxDistance = far
		sound.Parent = spot
	end
	return sound
end

local songs: { [string]: Sound } = {}

function Audio.song(name: string)
	for key, sound in songs do
		if key ~= name then
			TweenService:Create(sound, TweenInfo.new(1.2), { Volume = 0 }):Play()
		end
	end
	local sound = songs[name]
	if not sound then
		local id = Assets.Sounds[name]
		if not id then
			return
		end
		sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = id
		sound.Looped = true
		sound.Volume = 0
		sound.SoundGroup = band
		sound.Parent = band
		songs[name] = sound
	end
	if not sound.IsPlaying then
		sound:Play()
	end
	TweenService:Create(sound, TweenInfo.new(1.6), { Volume = 0.16 }):Play()
end

function Audio.set(music: boolean, effects: boolean)
	Audio.Music, Audio.Effects = music, effects
	band.Volume = if music then 1 else 0
	group.Volume = if effects then 1 else 0
end

return Audio
