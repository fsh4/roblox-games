--!strict
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Assets = require(script.Parent.Assets)
local Mix = require(script.Parent.Mix)
local Recordings = require(script.Parent.Recordings)
local Voices = require(script.Parent.Voices)

local Audio = { Music = true, Effects = true }

local VOICES = 5
local big: { [string]: number } = { Jackpot = 2.2, Record = 2, Lucky = 1.8, World = 1.5, New = 1 }
local STEPS = { 0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24 }

local function bus(name: string, parent: Instance?): SoundGroup
	local group = Instance.new("SoundGroup")
	group.Name = name
	group.Volume = 1
	group.Parent = parent or SoundService
	return group
end
local group, band = bus("Effects"), bus("Music")
local hits, beds, throats = bus("Hits", group), bus("Beds", group), bus("Throats", group)
local veil = Instance.new("EqualizerSoundEffect")
veil.LowGain, veil.MidGain, veil.HighGain = 0, 0, 0
veil.Parent = band
local function squeeze(parent: SoundGroup, threshold: number, ratio: number, attack: number, release: number): CompressorSoundEffect
	local item = Instance.new("CompressorSoundEffect")
	item.Threshold, item.Ratio, item.Attack, item.Release, item.GainMakeup = threshold, ratio, attack, release, 0
	item.Parent = parent
	return item
end
squeeze(group, -14, 8, 0.004, 0.12)
squeeze(band, -21, 2, 0.03, 0.4).SideChain = hits
squeeze(hits, -30, 3, 0.01, 0.25).SideChain = throats
local shelf = Instance.new("Folder")
shelf.Name = "Sounds"
shelf.Parent = SoundService

local pools: { [string]: { Sound } } = {}
local loops: { [string]: Sound } = {}
local lastAt: { [string]: number } = {}
local turns: { [Sound]: number } = {}
local FADE = 0.45

local function make(name: string): Sound?
	local record = Recordings.Effects[name]
	local id = if record then "rbxassetid://" .. record.Id else Assets.Sounds[name]
	if not id then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.SoundGroup = hits
	if record then
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(record.From, record.To)
	end
	sound.Parent = shelf
	return sound
end

local function start(sound: Sound, name: string, loud: number, pitch: number)
	local record = Recordings.Effects[name]
	sound.Volume = Mix.level(name) * loud
	sound.PlaybackSpeed = pitch
	sound.TimePosition = if record then record.From else 0
	sound:Play()
	if record and record.To - record.From > 2 then
		local mine = (turns[sound] or 0) + 1
		turns[sound] = mine
		task.delay((record.To - record.From) / pitch - FADE, function()
			if turns[sound] == mine and sound.Playing then
				TweenService:Create(sound, TweenInfo.new(FADE), { Volume = 0 }):Play()
			end
		end)
	end
end

function Audio.warm(names: { string }): { Sound }
	local list = {}
	for _, name in names do
		if not pools[name] then
			local sound = make(name)
			if sound then
				pools[name] = { sound }
				table.insert(list, sound)
			end
		end
	end
	return list
end

function Audio.everything(): { Sound }
	local names = {}
	for _, list in { Assets.Sounds, Recordings.Effects :: any } do
		for name in list do
			table.insert(names, name)
		end
	end
	return Audio.warm(names)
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

local said: { [string]: number } = {}
local function line(animal: string): (string, number)
	local voice = Voices[animal]
	local last = said[animal] or 0
	local index = last % #voice.Takes + 1
	said[animal] = index
	return voice.Takes[index], voice.Pitch * (0.95 + math.random() * 0.1)
end

function Audio.voice(animal: string, loud: number?, pitch: number?)
	local name, own = line(animal)
	Audio.play(name, own * (pitch or 1), loud)
end

local cry: Sound?
local cries: { [string]: Sound } = {}

function Audio.calm(time: number?)
	local sound = cry
	cry = nil
	if sound and sound.IsPlaying then
		TweenService:Create(sound, TweenInfo.new(time or 0.12), { Volume = 0 }):Play()
	end
end

function Audio.cry(animal: string, loud: number?, pitch: number?)
	if not Audio.Effects then
		return
	end
	local name, own = line(animal)
	local sound = cries[name]
	if not sound then
		local made = make(name)
		if not made then
			return
		end
		sound = made
		sound.SoundGroup = throats
		cries[name] = sound
	end
	if cry ~= sound then
		Audio.calm(0.08)
	end
	cry = sound
	start(sound, name, loud or 1, own * (pitch or 1))
end

function Audio.chain(count: number)
	Audio.play("Chain", 2 ^ (STEPS[math.clamp(count, 1, #STEPS)] / 12))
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
	sound.RollOffMinDistance = far * 0.2
	sound.RollOffMaxDistance = far
end

local mouths: { Part } = {}
local mouth = 0
function Audio.at(name: string, at: Vector3, far: number, loud: number?, pitch: number?)
	if not Audio.Effects then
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

function Audio.call(animal: string, at: Vector3, far: number, loud: number?, pitch: number?)
	if Audio.Effects then
		local name, own = line(animal)
		Audio.at(name, at, far, loud, own * (pitch or 1))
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
		sound.LoopRegion = made.PlaybackRegion
		sound.Volume = 0
		sound.SoundGroup = beds
		loops[name] = sound
	end
	local goal = if Audio.Effects then level * Mix.level(name) else 0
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

function Audio.quiet()
	for _, sound in loops do
		sound.Volume = 0
		sound:Stop()
	end
end

function Audio.place(name: string, at: Vector3, loud: number, far: number, parent: Instance, pitch: number?): Sound?
	local sound = make(name)
	if sound then
		sound.Looped = true
		sound.Volume = loud
		sound.SoundGroup = beds
		sound.PlaybackSpeed = pitch or 1
		roll(sound, far)
		sound.Parent = spot(at, parent)
	end
	return sound
end

type Track = { Sound: Sound, Volume: number, Next: number, From: number, Fresh: boolean }
local decks: { [string]: { Track } } = {}
local on: { [string]: number } = { Fair = math.random(#Recordings.Songs.Fair) }
local playing = ""
local HEARD = 30

local function spin(name: string, index: number, time: number)
	local track = decks[name][index]
	on[name] = index
	track.Sound.PlaybackSpeed = 1
	if track.Fresh then
		track.Fresh = false
		track.Sound.TimePosition = track.From
	end
	track.Sound.Playing = true
	TweenService:Create(track.Sound, TweenInfo.new(time), { Volume = track.Volume }):Play()
end

local function lift(name: string, time: number)
	local tracks = decks[name]
	if not tracks then
		return
	end
	local index = on[name]
	local track = tracks[index]
	TweenService:Create(track.Sound, TweenInfo.new(time), { Volume = 0 }):Play()
	task.delay(time + 0.1, function()
		if playing ~= name then
			track.Sound.Playing = false
			if name ~= "Fair" or track.Sound.TimePosition - track.From > HEARD then
				track.Fresh = true
				on[name] = track.Next
			end
		end
	end)
end

local function deck(name: string): { Track }
	local list: { Track } = {}
	local songs = Recordings.Songs[name]
	for index, song in songs do
		local sound = Instance.new("Sound")
		sound.Name = name .. index
		sound.SoundId = "rbxassetid://" .. song.Id
		sound.Looped = song.Back ~= nil
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(song.From, song.Till)
		if song.Back then
			sound.LoopRegion = NumberRange.new(song.Back, song.Till)
		end
		sound.Volume = 0
		sound.SoundGroup = band
		sound.Parent = shelf
		local track: Track = { Sound = sound, Volume = Mix.song(name, song.Loud), Next = index % #songs + 1, From = song.From, Fresh = true }
		sound.Ended:Connect(function()
			track.Fresh = true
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

function Audio.songs(name: string): { Sound }
	if not decks[name] then
		decks[name] = deck(name)
	end
	local list = {}
	for _, track in decks[name] do
		table.insert(list, track.Sound)
	end
	return list
end

function Audio.first(name: string): { Sound }
	return { Audio.songs(name)[on[name] or 1] }
end

function Audio.song(name: string, time: number?)
	if playing == name or not Recordings.Songs[name] then
		return
	end
	local fade = time or 1.4
	local old = playing
	playing = name
	lift(old, fade * 0.8)
	Audio.songs(name)
	spin(name, on[name] or 1, fade)
end

function Audio.rest(time: number)
	local old = playing
	playing = ""
	lift(old, time)
end

function Audio.pace(speed: number, time: number)
	local list = decks[playing]
	if list then
		TweenService:Create(list[on[playing]].Sound, TweenInfo.new(time), { PlaybackSpeed = speed }):Play()
	end
end

function Audio.muffle(amount: number, time: number)
	TweenService:Create(veil, TweenInfo.new(time), { HighGain = -34 * amount, MidGain = -14 * amount, LowGain = 2 * amount }):Play()
end

function Audio.now(): { Sound }
	local list = {}
	for _, sound in loops do
		table.insert(list, sound)
	end
	for _, tracks in decks do
		for _, track in tracks do
			table.insert(list, track.Sound)
		end
	end
	return list
end

function Audio.set(music: boolean, effects: boolean)
	Audio.Music, Audio.Effects = music, effects
	dip += 1
	band.Volume = if music then 1 else 0
	group.Volume = if effects then 1 else 0
end

return Audio
