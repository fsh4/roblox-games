--!strict
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Assets = require(script.Parent.Assets)
local Recordings = require(script.Parent.Recordings)

local Audio = { Music = true, Effects = true }

local SONG = -27
local VOICES = 5
local volume: { [string]: number } = {
	Grab = 0.5, Yank = 0.5, Leap = 0.42, Land = 0.5, Perfect = 0.4, Coin = 0.22, Honey = 0.4, Bonk = 0.5, Smash = 0.45, Tumble = 0.45, Splat = 0.5, New = 0.42, Click = 0.3, World = 0.4, Hitch = 0.4,
	Warn = 0.3, Mad = 0.35, Buy = 0.45, Gallop = 0.22, Slide = 0.14, Cannon = 0.45, Count = 0.2, Record = 0.45,
	Open = 0.2, Close = 0.18, No = 0.24, Sell = 0.36, Lucky = 0.42, Safe = 0.42, Hello = 0.26, Swipe = 0.4, Build = 0.5, Burst = 0.36, Knock = 0.7, Jackpot = 0.32,
	Roar = 0.28, Trumpet = 0.28, Growl = 0.3, Neigh = 0.3, Squeak = 0.3, Screech = 0.3, Baa = 0.34, Goat = 0.34, Quack = 0.6, Meow = 0.3, Beep = 0.24, Howl = 0.28, Whale = 0.32,
}
local big: { [string]: number } = { Jackpot = 2.2, Record = 2, Lucky = 1.8, World = 1.5, New = 1 }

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
	local record = Recordings.Effects[name]
	local id = if record then "rbxassetid://" .. record.Id else Assets.Sounds[name]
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

local function start(sound: Sound, name: string, loud: number, pitch: number)
	local record = Recordings.Effects[name]
	sound.Volume = (volume[name] or 0.4) * loud
	sound.PlaybackSpeed = pitch
	sound.TimePosition = if record then record.From else 0
	sound:Play()
end

local dip = 0
local function duck(time: number)
	dip += 1
	local mine = dip
	TweenService:Create(band, TweenInfo.new(0.12), { Volume = if Audio.Music then 0.35 else 0 }):Play()
	task.delay(time, function()
		if dip == mine then
			TweenService:Create(band, TweenInfo.new(0.9), { Volume = if Audio.Music then 1 else 0 }):Play()
		end
	end)
end

local function soon(name: string): boolean
	local now = os.clock()
	if now - (lastAt[name] or 0) < 0.035 then
		return true
	end
	lastAt[name] = now
	return false
end

function Audio.play(name: string, pitch: number?, loud: number?)
	if not Audio.Effects or soon(name) then
		return
	end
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
		if #pool >= VOICES then
			found = pool[1]
		else
			found = make(name)
			if found then
				table.insert(pool, found)
			end
		end
	end
	if found then
		start(found, name, loud or 1, pitch or 1)
		if big[name] then
			duck(big[name])
		end
	end
end

local function spot(at: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = "Voice"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.new(at)
	part.Parent = parent
	return part
end

local function roll(sound: Sound, far: number)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = far * 0.12
	sound.RollOffMaxDistance = far
end

local mouths: { Part } = {}
local mouth = 0
function Audio.at(name: string, at: Vector3, far: number, pitch: number?, loud: number?)
	if not Audio.Effects or soon(name .. "3") then
		return
	end
	mouth = mouth % VOICES + 1
	local part = mouths[mouth]
	if not part then
		part = spot(at, Workspace)
		mouths[mouth] = part
	end
	part.CFrame = CFrame.new(at)
	local sound = part:FindFirstChild(name) :: Sound?
	if not sound then
		sound = make(name)
		if sound then
			sound.Parent = part
		end
	end
	if sound then
		roll(sound, far)
		start(sound, name, loud or 1, pitch or 1)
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

function Audio.place(name: string, at: Vector3, loud: number, far: number, parent: Instance, pitch: number?): Sound?
	local sound = make(name)
	if sound then
		sound.Looped = true
		sound.Volume = loud
		sound.PlaybackSpeed = pitch or 1
		roll(sound, far)
		sound.Parent = spot(at, parent)
	end
	return sound
end

type Track = { Sound: Sound, Volume: number, List: string, Next: number }
local decks: { [string]: { Track } } = {}
local on: { [string]: number } = {}
local playing = ""

local function spin(name: string, index: number, time: number)
	local track = decks[name][index]
	on[name] = index
	track.Sound.Playing = true
	TweenService:Create(track.Sound, TweenInfo.new(time), { Volume = track.Volume }):Play()
end

local function deck(name: string): { Track }
	local list: { Track } = {}
	for index, song in Recordings.Songs[name] do
		local sound = Instance.new("Sound")
		sound.Name = name .. index
		sound.SoundId = "rbxassetid://" .. song.Id
		sound.Looped = #Recordings.Songs[name] == 1
		sound.Volume = 0
		sound.SoundGroup = band
		sound.Parent = band
		local track: Track = { Sound = sound, Volume = 10 ^ ((SONG - song.Loud) / 20), List = name, Next = index % #Recordings.Songs[name] + 1 }
		sound.Ended:Connect(function()
			sound.TimePosition = 0
			if playing == name then
				spin(name, track.Next, 0.4)
			else
				on[name] = track.Next
			end
		end)
		table.insert(list, track)
	end
	return list
end

function Audio.song(name: string)
	if playing == name or not Recordings.Songs[name] then
		return
	end
	local old = playing
	playing = name
	if decks[old] then
		local sound = decks[old][on[old]].Sound
		TweenService:Create(sound, TweenInfo.new(1.2), { Volume = 0 }):Play()
		task.delay(1.3, function()
			if playing ~= old then
				sound.Playing = false
			end
		end)
	end
	if not decks[name] then
		decks[name] = deck(name)
	end
	spin(name, on[name] or 1, 1.6)
end

function Audio.set(music: boolean, effects: boolean)
	Audio.Music, Audio.Effects = music, effects
	dip += 1
	band.Volume = if music then 1 else 0
	group.Volume = if effects then 1 else 0
end

return Audio
