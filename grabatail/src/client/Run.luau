--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Cart = require(Shared.Cart)
local Intro = require(Shared.Intro)
local Catch = require(Shared.Catch)
local Config = require(Shared.Config)
local Rules = require(Shared.Crew)
local Gloves = require(Shared.Gloves)
local Grip = require(Shared.Grip)
local Products = require(Shared.Products)
local Rarity = require(Shared.Rarity)
local Road = require(Shared.Road)
local Sim = require(Shared.Sim)
local Stampede = require(Shared.Stampede)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Avatar = require(script.Parent.Avatar)
local Beast = require(script.Parent.Beast)
local Camera = require(script.Parent.Camera)
local Coach = require(script.Parent.Coach)
local Ease = require(Shared.Ease)
local Crew = require(script.Parent.Crew)
local Cutscene = require(script.Parent.Cutscene)
local Films = require(script.Parent.Scenes.Films)
local Dial = require(script.Parent.Dial)
local Dive = require(script.Parent.Dive)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Guard = require(script.Parent.Guard)
local Hide = require(script.Parent.Hide)
local Input = require(script.Parent.Input)
local Lobby = require(script.Parent.Lobby)
local Marks = require(script.Parent.Marks)
local Mover = require(script.Parent.Mover)
local Net = require(script.Parent.Net)
local Others = require(script.Parent.Others)
local Rider = require(script.Parent.Rider)
local RoadView = require(script.Parent.RoadView)
local Sky = require(script.Parent.Sky)
local Aura = require(script.Parent.Aura)
local Audio = require(script.Parent.Sound)
local Spray = require(script.Parent.Spray)
local Wilds = require(script.Parent.Wilds)
local Bandit = require(script.Parent.Bandit)
local Conga = require(script.Parent.Conga)
local Bottles = require(script.Parent.Bottles)
local Curios = require(script.Parent.Curios)
local Rebirth = require(Shared.Rebirth)
local Pages = require(script.Parent.Pages)
local Rifts = require(script.Parent.Rifts)
local Spare = require(script.Parent.Spare)
local Store = require(script.Parent.Store)
local Unlocks = require(script.Parent.Unlocks)
local Toast = require(script.Parent.UI.Toast)
local Hud = require(script.Parent.UI.Hud)
local Keep = require(script.Parent.UI.Keep)
local Kit = require(script.Parent.UI.Kit)
local Modal = require(script.Parent.UI.Modal)
local Powers = require(script.Parent.UI.Powers)
local Result = require(script.Parent.UI.Result)
local Wipe = require(script.Parent.UI.Wipe)

local Run = {}
local me = Players.LocalPlayer

local folder = Instance.new("Folder")
folder.Name = "Herd"
folder.Parent = Workspace

local road: Road.Road?
local sim: Sim.Sim?
local rider: Rider.Rider?
local herd: { [Sim.Mount]: Beast.Beast } = {}
local rate, want = 1, 1
local slow, falls = false, 0
local ease = Ease.new()
local dived = false
local FALLS, NEW, LOW = 4, 6, 0.4
local warned = 0
local full: Sim.Sim? = nil
local stop = 0
local sent = 0
local clock = 0
local lesson, read = 0, 0
local WAIT = 7
local paused, rested = 0, 0
local ended = false
local turn, seed = 0, 0
local asked = false
local paid = 0
local PAID = 20
local world = 1
local follow: number?
local joined = 0
local aloft = false
local dust = 0
local hoof = 0
local call = 0
local moan = 0
local best = 0
local taught = false
local broke = false
local rung: { [Sim.Mount]: boolean } = {}
local HEAT = { "a6f24a", "ffd23c", "ff5fa2" }

Run.State = "Hub"
Run.Changed = {} :: { (string) -> () }
Run.Sleeper = nil :: ((number) -> Beast.Beast?)?
Run.Arrive = nil :: ((any, number, boolean) -> ())?
Run.Leave = nil :: (() -> ())?
Run.Catch = nil :: (({ number }) -> ())?
Run.Busy = nil :: (() -> boolean)?
Run.Held = nil :: (() -> boolean)?
Run.Tidy = nil :: (() -> ())?
Run.Late = nil :: (({ any }) -> ())?
Run.Full = nil :: ((boolean) -> boolean)?

local function state(name: string)
	Run.State = name
	Fx.Road = name == "Run" or name == "Follow"
	Store.Running = name ~= "Hub"
	for _, fn in Run.Changed do
		task.spawn(fn, name)
	end
end

local function getRoad(): Road.Road
	if not road then
		road = Road.new(Store.Profile.Road)
	end
	return road :: Road.Road
end
Run.road = getRoad

local function tune(index: number, start: boolean?): string
	return if start then "Chase" else Worlds.List[index].Name
end

local function leave()
	if Run.Leave then
		Guard.run("Leave", Run.Leave)
	end
end

local grace = 0
local packet: { number } = {}
local GRACE = 0.9

local function splash(mount: Sim.Mount)
	local beast = herd[mount]
	if not beast then
		return
	end
	local at = beast.Core.Position
	local low = Vector3.new(at.X, 0.4, at.Z)
	local tone = if mount.Variant > 1 then Animals.Variants[mount.Variant].Color else "9ff2ff"
	local film = Films.of(mount.Name)
	Audio.play(if film then "Shine" else "Breach", 1.08, 0.9)
	Fx.shake(0.6)
	Fx.burst("Swirl", low, 3, if film and mount.Variant == 1 then film.Tone else tone)
	Fx.burst(if film then "Dust" else "Foam", low, 10)
	Fx.burst("Sky", at, 22)
	Spray.burst({ At = low, Count = 34, Size = 1.5, Up = 40, Out = 20, Wide = 6, Push = Vector3.new(0, 0, -30), Colors = if film then film.Colors else { "4a36d6", "7d6bff", "a9dcff", "ffffff", "ffe27a" }, Floor = 0, Life = 1.4 })
	Hud.word(Animals.title(mount.Name, mount.Variant) .. "!", tone, 2, 1)
end

local function release()
	grace = 0
	Spray.clear()
	for mount, beast in herd do
		beast:free()
		herd[mount] = nil
	end
	if rider then
		rider:free(true)
		rider = nil
	end
	table.clear(rung)
	Wilds.clear()
	Curios.clear()
	Bottles.clear()
	Rifts.clear()
	Pages.clear()
	Bandit.clear()
	Hide.clear()
	Others.Mine = nil
	Marks.hide()
	Dial.hide()
end

local function aboard(self: Sim.Sim, k: number): boolean
	for _, cargo in self.Cart do
		if cargo.K == k then
			return true
		end
	end
	return false
end

local function take(mount: Sim.Mount, given: Beast.Beast?): Beast.Beast
	local beast = given or herd[mount]
	if not beast then
		beast = Beast.new(mount.Name, mount.Variant, folder, mount.Scale)
	end
	herd[mount] = beast :: Beast.Beast
	return beast :: Beast.Beast
end

local function walk(on: boolean)
	local character = me.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = if on then Config.Walk else 0
		humanoid.JumpHeight = if on then 8 else 0
	end
end

local GRIP = "<p>Grip</p> = your <g>stamina</g>"
local WORDS: { [string]: { Touch: string, Pad: string, Keys: string, Time: number } } = {
	Aim = { Touch = "<y>Tap</y> when the glove is on <g>green</g>!", Pad = "Press <y>A</y> when the glove is on <g>green</g>!", Keys = "<y>Click</y> when the glove is on <g>green</g>!", Time = 9 },
	Steer = { Touch = "<y>Slide your thumb</y> to steer", Pad = "Steer with the <y>left stick</y>", Keys = "Steer with <y>A</y> and <y>D</y>", Time = 3.5 },
	Leap = { Touch = "<y>Tap</y> to leap to the next <g>tail</g>!", Pad = "Press <y>A</y> to leap to the next <g>tail</g>!", Keys = "Press <y>Space</y> to leap to the next <g>tail</g>!", Time = 9 },
	Grip = { Touch = GRIP, Pad = GRIP, Keys = GRIP, Time = 2.8 },
	Fall = { Touch = "<y>Tap</y> to grab a <g>tail</g>!", Pad = "Press <y>A</y> to grab a <g>tail</g>!", Keys = "Press <y>Space</y> to grab a <g>tail</g>!", Time = 6 },
	Low = { Touch = "Grip is low! <y>Tap</y> to swap <g>tails</g>", Pad = "Grip is low! Press <y>A</y> to swap <g>tails</g>", Keys = "Grip is low! Press <y>Space</y> to swap <g>tails</g>", Time = 2.4 },
	Back = { Touch = "You're back! Hold on to the <g>tail</g>", Pad = "You're back! Hold on to the <g>tail</g>", Keys = "You're back! Hold on to the <g>tail</g>", Time = 2 },
	Home = { Touch = "Tap <y>Home</y> to bring them to your <g>pen</g>!", Pad = "Press <y>Y</y> to bring them to your <g>pen</g>!", Keys = "Press <y>H</y> to bring them to your <g>pen</g>!", Time = 6 },
}

local QUIET = 2
local READ, SLOW = 2.6, 0.35
local covered = false

local function hint(kind: string)
	if Keep.On then
		return
	end
	local row = WORDS[kind]
	Hud.hint(if Input.Kind == "Touch" then row.Touch elseif Input.Kind == "Pad" then row.Pad else row.Keys, row.Time, kind == "Aim")
	Hud.named(kind)
end

local function cry(name: string, loud: number, pitch: number?)
	Audio.cry(name, loud, pitch)
	moan = 2 + math.random() * 0.8
	call = math.max(call, 1.6)
end

local GOOD, CREAM = Util.hex("c8ff7a"), Util.hex("ffffff")
local function handle(self: Sim.Sim, event: { any })
	local kind, a, b, c = event[1], event[2], event[3], event[4]
	local r = rider :: Rider.Rider
	local here = getRoad():point(self.S, self.U, self.Y + 1)
	local floor = getRoad():frame(self.S, self.U, 0.3)
	if kind == "Swing" then
		Audio.play("Swing", 0.8 + a * 0.16)
	elseif kind == "Level" then
		Audio.chain(a * 3)
		Dial.pulse()
		Fx.burst("Spark", r.Catch, 8, HEAT[a])
	elseif kind == "Clutch" then
		Input.Eager = false
		Hud.hint("", 0)
		Dial.verdict(a)
		Audio.play("Latch")
		Audio.cry(self.Last.Name, 1.05, 1.16)
		Fx.shake(0.3)
		if a == "Perfect" then
			Audio.play("Perfect", 0.94 + b * 0.08)
			Fx.burst("Star", r.Catch, 14 + b * 4, HEAT[b])
			Fx.burst("Spark", r.Catch, 18, HEAT[b])
			Hud.word("Perfect x" .. b .. "!", HEAT[b], 3)
		elseif a == "Good" then
			Fx.burst("Ring", r.Catch, 10)
			Hud.word("Good x" .. b .. "!", HEAT[b], 3)
		else
			Hud.word(if a == "Late" then "It woke up!" else "Slipped!", "fff4dc", 3)
		end
	elseif kind == "Bolt" then
		local fast = self.Power
		local back = getRoad():point(a.S - a.Rear, a.U, 0.6)
		Audio.play("Yank")
		cry(a.Name, 1.3)
		Audio.song(tune(self.World, true), 0.05)
		Fx.burst("Dust", back, 16 + math.floor(fast * 16), Worlds.List[self.World].Dust)
		Flair.wave(getRoad():frame(a.S - a.Rear, a.U, 0.3), "ffffff", 18 + fast * 10)
		if fast > 0 then
			Audio.play("Boost", 1.12 - fast * 0.18, 0.75 + fast * 0.3)
			Fx.burst("Spark", back + Vector3.new(0, 1, 0), 22, HEAT[self.Level])
			Flair.wave(getRoad():frame(a.S - a.Rear, a.U, 0.35), HEAT[self.Level], 22 + fast * 17, 0.6)
		end
	elseif kind == "Yank" then
		Fx.shake(0.55 + self.Power * 0.3)
		Hud.run(true)
		if self.Combo > 0 then
			Hud.combo(self:multiplier(), self.Combo)
		end
		if self.Luck.First then
			lesson = 1
		end
	elseif kind == "Leap" then
		if self.Lock and Dive.start(self, self.Lock) then
			want = Dive.Rate
		end
		Audio.play("Swoosh", 0.94 + math.random() * 0.12)
		Audio.play("Leap", 0.95 + math.random() * 0.12)
		Audio.calm()
		Audio.voice(a.Name, 0.35, 1.08)
		Fx.burst("Ring", here, 7)
		r:mount(nil)
		if lesson == 2 then
			lesson = 3
			want = 1
			rate = 1
			Audio.muffle(0, 0.2)
			Hud.hint("", 0)
			Net.send("Step", "Leaped")
		end
	elseif kind == "Grab" then
		Rifts.real(herd, a, take)
		local info = c
		local beast = herd[a]
		if Hud.hinting("Fall") then
			Hud.hint("", 0)
		end
		if Dive.land(self, a, here, floor) then
			want = 1
		end
		if not beast then
			beast = take(a)
		end
		r:mount(beast)
		Net.send("Grab", a.K, self.S, b, a.World, info.Perfect)
		Hud.held(a)
		Fx.burst("Ring", here, 10)
		if info.Perfect then
			Flair.wave(floor, "a6f24a", 26)
		end
		Audio.play("Latch", 0.96 + math.random() * 0.08)
		Audio.chain(self.Combo)
		if info.Perfect then
			Audio.play("Perfect", 1 + math.min(self.Combo, 12) * 0.05)
			Audio.play("Land")
			Fx.burst("Star", here, 16)
			Fx.burst("Spark", here, 14, "d8ff9a")
			Fx.shake(0.26)
			stop = 0.07
			Hud.word("Perfect!", "8ee53f", 1)
		else
			Audio.play("Land", 0.95 + math.random() * 0.1)
			Fx.shake(0.18)
			stop = 0.04
		end
		cry(a.Name, 1.3)
		if Store.Profile.Runs >= QUIET then
			Wilds.learn(self, a)
		end
		if self.Phase ~= "Over" and Cutscene.has(a.Name) then
			splash(a)
		end
		Audio.muffle(0, 0.25)
		Audio.pace(1 + math.min(self.Combo, 12) * 0.006, 0.4)
		Hud.combo(self:multiplier(), self.Combo)
		if info.Weak and b == "Land" then
			Hud.word("Too strong! Need " .. Util.short(self:need(a)), "ff6b5e", 2, 1.2)
		end
		if info.Lucky then
			Audio.play("Lucky", 1.1, 0.8)
			Fx.burst("Glow", here, 12, "8dff3a")
			Hud.word("Full grip!", "8dff3a", 4, 1.1)
		end
		if a.Variant > 1 then
			Aura.burst(a.Variant, here + Vector3.new(0, 3, 0), 0)
		end
		if info.New then
			Audio.play("New")
			if Store.Profile.Runs >= QUIET then
				Hud.tail(a.Name, a.Variant)
			end
			if a.Variant == 1 then
				Fx.burst("Star", here + Vector3.new(0, 3, 0), 24, Animals.Variants[a.Variant].Color)
			end
			Fx.burst("Confetti", here + Vector3.new(0, 5, 0), 14)
		elseif a.Variant > 1 then
			Hud.word(Animals.Variants[a.Variant].Name .. "!", Animals.Variants[a.Variant].Color, 2)
		end
		if lesson == 3 then
			lesson = 4
			hint("Grip")
		end
	elseif kind == "Startle" then
		local beast = herd[a]
		if beast then
			local at = beast.Core.Position
			beast:face("Wake")
			Hide.burst(a)
			Marks.shout(beast)
			Audio.at("Pop", at, 220, 1, 0.8)
			Audio.call(a.Name, at, 260, 1)
			Fx.burst("Dust", at - Vector3.new(0, beast.Tall * 0.4, 0), 12, Worlds.List[self.World].Dust)
		end
	elseif kind == "Chase" then
		Audio.voice(a.Name, 0.5, 1.05)
		Unlocks.meet("Chase")
	elseif kind == "Line" then
		Conga.line(self, a, b)
	elseif kind == "Warn" then
		Audio.play("Warn")
	elseif kind == "Mad" then
		Audio.play("Mad")
		cry(a.Name, 1.35, 1.12)
		Fx.shake(0.45)
		Hud.word(a.Info.Show .. " is mad!", "ff6b5e", 2)
	elseif kind == "Tumble" then
		Audio.play("Tumble")
		Audio.calm()
		Audio.muffle(0.45, 0.12)
		r:mount(nil)
		Hud.combo(1, 0)
		Fx.burst("Dust", here, 14, Worlds.List[self.World].Dust)
		Hud.hurt()
		hint("Fall")
	elseif kind == "Reach" then
		Hud.hint("", 0)
		Audio.play("Swoosh", 1.15, 0.7)
	elseif kind == "Take" then
		local at = RoadView.take(a.Key)
		if a.Kind == "Coin" then
			Audio.play("Coin", 1 + (self.Count % 8) * 0.045)
			if at then
				Fx.burst("Coin", at.Position, 5)
			end
		elseif a.Kind == "Hitch" then
			Audio.play("Hitch")
			Audio.play("Hello", 1.2 + math.random() * 0.25, 0.7)
			Fx.burst("Heart", here + Vector3.new(0, 2, 0), 6)
		end
	elseif kind == "Ramp" then
		Audio.play("Swoosh", 0.78)
	elseif kind == "Thump" then
		Audio.play("Land", 0.7)
		Fx.shake(0.4)
		Flair.wave(floor, "ffffff", 18)
		Fx.burst("Dust", here, 12, Worlds.List[self.World].Dust)
	elseif kind == "Smash" or kind == "Bonk" then
		local at = RoadView.take(a.Key)
		local spot = getRoad():point(a.S, a.U, 2)
		Fx.debris(spot, { Worlds.List[self.World].Color, "c9b48f", "8a6a4c" }, 6, Vector3.new(0, 4, -self.VS))
		Fx.burst("Dust", spot, 12, Worlds.List[self.World].Dust)
		if kind == "Smash" then
			local mad = Curios.smash(self)
			Audio.play("Smash", 1, if mad then 0.7 else 1)
			Fx.shake(if mad then 0.22 else 0.35)
		else
			Audio.play("Bonk")
			Fx.shake(0.75)
			stop = 0.05
			Hud.word("Bonk!", "ff6b5e", 2)
			Hud.hurt()
		end
		if at == nil then
			return
		end
	elseif kind == "World" then
		Sky.set(a, 2.2)
		Audio.song(tune(a), 0.9)
		Audio.play("World")
		Hud.world(a, Grip.ready(a), self.Max)
	elseif kind == "Swipe" then
		Audio.play("Swipe", 0.95 + math.random() * 0.1)
		Hud.hurt()
	elseif kind == "Home" then
		Audio.play("Safe")
		Audio.rest(1.4)
		cry(a.Name, 1.2)
		Hud.run(false)
		Hud.hint("", 0)
		Hud.word("Home safe!", "8dff3a", 5, 1.5)
		Fx.burst("Star", here + Vector3.new(0, 3, 0), 26, "8dff3a")
		Fx.burst("Heart", here + Vector3.new(0, 4, 0), 8)
		Fx.burst("Confetti", here + Vector3.new(0, 7, 0), 24)
		Flair.wave(floor, "8dff3a", 44, 0.7)
		Input.enable(false)
	elseif kind == "Over" then
		Audio.play("Splat")
		Audio.calm()
		Audio.pace(0.5, 0.8)
		Audio.muffle(1, 0.6)
		Audio.rest(1)
		Fx.shake(0.6)
		r:mount(nil)
		Hud.run(false)
		Net.send("Over")
		Input.enable(false)
	elseif kind == "Revive" then
		Audio.muffle(0, 0.2)
		Audio.song(tune(self.World), 0.2)
		Hud.run(true)
		Input.enable(true)
		hint("Back")
	elseif kind == "Tame" then
		local beast = herd[a]
		local at = if beast then beast.Core.Position + Vector3.new(0, beast.Tall * 0.5 + 1, 0) else here
		if not c or c.K ~= b.K then
			Audio.play("Tame", 1 + #self.Cart * 0.08)
			Fx.burst("Heart", at, 6)
			Fx.burst("Glow", at, 8, "8dff3a")
			Keep.won(self)
		end
		if c and full ~= self and Store.Profile.Runs < NEW then
			full = self
			Hud.hint("Full! Your <y>" .. self.Room .. " best</y> animals come <g>home</g>", 2.6)
		end
	elseif kind == "Rush" then
		local color = if a.Variant > 1 then Animals.Variants[a.Variant].Color else Rarity.List[a.Info.Rarity].Top
		Audio.play("Rush")
		Audio.pace(1.07, 0.3)
		stop, rate = 0.1, 0.25
		Fx.shake(0.4)
		Flair.wave(floor, color, 64, 0.8)
		Fx.burst("Spark", here, 30, color)
		Fx.burst("Confetti", here + Vector3.new(0, 4, 0), 16)
		Hud.word(if a.Variant > 1 then Animals.Variants[a.Variant].Name .. " rush!" else "Wild rush!", color, 4, 1.2)
	elseif kind == "Calm" then
		Audio.pace(1 + math.min(self.Combo, 12) * 0.006, 0.6)
	elseif kind == "Near" then
		Audio.play("Near", 0.94 + math.random() * 0.14)
		Fx.burst("Spark", here + Vector3.new(b * 2.4, 0, 0), 6, "ffffff")
	elseif kind == "Gate" then
		Audio.play("Gate")
		Hud.gate()
	elseif kind == "Power" then
		local word = Powers.Words[a]
		Audio.play("Power")
		Fx.burst("Star", here + Vector3.new(0, 1, 0), 14, word.Color)
		Flair.wave(floor, word.Color, 26)
	elseif kind == "Cube" then
		Curios.take(self, a, b, getRoad())
	elseif kind == "Chest" then
		RoadView.take(a.Key)
		local spot = getRoad():point(a.S, a.U, 3)
		Audio.play("Chest")
		Fx.debris(spot, { "2fbf3a", "ffc928", "fff0a0" }, 6, Vector3.new(0, 6, -self.VS))
		Fx.burst("Star", spot, 22, "ffd84a")
		Fx.burst("Confetti", spot + Vector3.new(0, 3, 0), 12)
		Fx.shake(0.3)
		if b == "Coins" then
			Audio.play("Coins")
			Hud.word("Coin chest!", "ffcf2e", 2)
		elseif b == "Grip" then
			Hud.word("Full grip!", "8dff3a", 2)
		end
	elseif kind == "Helmet" then
		RoadView.take(a.Key)
		local spot = getRoad():point(a.S, a.U, 2)
		Audio.play("Bonk", 1.25, 0.8)
		Fx.debris(spot, { Worlds.List[self.World].Color, "3fc4ff", "1b6fe0" }, 6, Vector3.new(0, 4, -self.VS))
		Fx.shake(0.5)
		Hud.word("Helmet saved you!", "7ad3ff", 3)
	elseif kind == "Gone" then
		local beast = herd[a]
		if beast then
			herd[a] = nil
			beast:free()
		end
	elseif kind == "Shut" then
		Rifts.event(self, kind, a, b, here, herd, take, folder)
		cry(a.Name, 1.2)
		Input.enable(false)
	elseif not Pages.event(self, kind, a, b, here) and not Rifts.event(self, kind, a, b, here, herd, take, folder) and not Bandit.event(self, kind, a, b, getRoad()) then
		Wilds.event(self, kind, a, b, here)
		if kind == "Buck" then
			Unlocks.meet("Buck")
		end
	end
end

local FLAT = Vector3.new(1, 0, 1)
local size, lift = 5, 0
local RISE = 24
local function reach(tall: number): number
	return math.min(62 + tall * 4, 82 + math.max(tall - 18, 0) * 2)
end
local function lead(dt: number): (Vector3, Vector3, number)
	local self = sim :: Sim.Sim
	local r = getRoad()
	local mount = self.Mount
	size = Util.approach(size, if mount then mount.Tall else 5, 3.2, dt)
	local tall = size
	local big = math.clamp(tall - 5, 0, 22)
	local ahead = if mount then mount.S else self.S + 14
	local u = if mount then self.U * 0.45 + mount.U * 0.4 else self.U * 0.85
	local gap = ahead - self.S
	local giant = if mount then math.max(tall * (1 - 1 / mount.Scale), math.min(tall - 10, 16) * 0.75) else 0
	local high = 11.2 + tall * 0.5 + gap * 0.08 + giant * 0.8
	local eye = r:point(self.S - 18.4 - big * 0.42 - gap * 0.2 - giant * 0.5, u * 0.86, high + self.Y * 0.45)
	local aim = r:point(ahead + 7.5 + big * 0.2 + giant * 0.6, u * 0.74, 0.7 + tall * 0.24 + self.Y * 0.4)
	local need = 0
	if mount then
		local head = r:point(ahead + math.max(mount.Front, 0), u, tall + 1)
		local seen = r:point(ahead + reach(tall), u, 0)
		local back = (head - eye) * FLAT
		need = head.Y + (head.Y - seen.Y) * back.Magnitude / math.max(((seen - head) * FLAT).Magnitude, 1) - eye.Y
	end
	lift = Util.approach(lift, math.clamp(need, 0, RISE), 2.2, dt)
	eye += Vector3.new(0, lift, 0)
	local fov = 65 + math.clamp(self.VS / 100, 0, 1) * 6 + (if Dive.On then -13 elseif self.Phase == "Leap" then 6 elseif self.Boost > 0 then 5 + self.Power * 9 else 0)
	return eye, Dive.look(aim, herd), fov
end

local function parked(mount: Sim.Mount, t: number): (Vector3, Vector3)
	local r = getRoad()
	local self = sim :: Sim.Sim
	local beast = herd[mount]
	local tall = math.max(if beast then beast.High else mount.Tall, 5)
	local front, back = mount.S + mount.Front, self.S - 2
	local long = front - back
	local screen = (Workspace.CurrentCamera :: Camera).ViewportSize
	local wide = math.clamp(screen.X / math.max(screen.Y, 1), 0.6, 2.4)
	local half = math.tan(math.rad(29))
	local far = math.max(tall * 0.72 / half, long * 0.4 / (half * wide)) + long * 0.32 + 5
	local hand = if mount.U > 4 then -1 else 1
	local angle = 0.62 + math.min(t, 1.4) * 0.16
	local centre = (front + back) / 2 + long * 0.08
	local eye = r:point(centre + math.cos(angle) * far, math.clamp(mount.U + math.sin(angle) * far * hand, -44, 44), tall * 0.62 + far * 0.2)
	return eye, r:point(centre, mount.U, tall * 0.46)
end

local function covers(near: Beast.Beast, goal: Beast.Beast, eye: Vector3): boolean
	local path = goal.Core.Position - eye
	local far = math.max(path.Magnitude, 1)
	local offset = near.Core.Position - eye
	local along = offset:Dot(path) / far
	return along > 0 and along < far and (offset - path / far * along).Magnitude < near.Tall * 0.5 + goal.Tall * 0.2
end

local function camera(dt: number, travel: Vector3)
	local self = sim :: Sim.Sim
	local r = getRoad()
	if self.Phase == "Aim" then
		Camera.step({ Eye = r:point(self.S - 9.6, self.U, 14.6), Aim = r:point(self.S + 3.4, self.U, 2.4), Fov = 62 - self.Level * 4, Rate = 6.5 }, dt, Vector3.zero)
	elseif self.Phase == "Wake" then
		local m = self.Mount :: Sim.Mount
		Camera.step({ Eye = r:point(self.S - 12, self.U + 3.5, 5.2), Aim = r:point(m.S + 2, m.U, 3.6), Fov = 60 + self.Power * 12, Rate = 7 }, dt, Vector3.zero)
	elseif self.Safe and self.Mount then
		local m = self.Mount :: Sim.Mount
		local eye, aim = parked(m, self.T)
		Camera.step({ Eye = eye, Aim = aim, Fov = 58, Rate = if self.T < 0.12 then 5 else 3.6 }, dt, travel * 0.9)
	elseif self.Phase == "Over" then
		local at = (rider :: Rider.Rider).Root.Position
		Camera.step({ Eye = at + Vector3.new(6, 7, -13), Aim = at + Vector3.new(0, 1.5, 0), Fov = 60, Rate = 2.6 }, dt, travel * 0.6)
	elseif self.Phase == "Tumble" then
		Camera.step({ Eye = r:point(self.S - 19, self.U * 0.7, 23), Aim = r:point(self.S + 5, self.U * 0.85, 0), Fov = 74, Rate = 5 }, dt, travel)
	else
		local eye, aim, fov = lead(dt)
		Camera.step({ Eye = eye, Aim = aim, Fov = fov, Rate = 7, Roll = -self.VU * 0.0008 }, dt, travel)
	end
end

local function finish()
	if ended then
		return
	end
	ended = true
	Curios.clear()
	Bottles.clear()
	local self = sim :: Sim.Sim
	local keys = {}
	for _, cargo in self.Cart do
		table.insert(keys, cargo.K)
	end
	Net.send("End", self.Top, self.Coins, if self.Safe then "Home" else "Fall", keys)
end

local function second(): boolean
	local self = sim :: Sim.Sim
	local item = Products.Items[1]
	return item.Id > 0 and not self.Safe and self.Chances == 0 and self.Top - self.Start > (if Spare.count() > 0 then Config.Spare.From else 900) and not self.Luck.First
end

local function tags(self: Sim.Sim)
	local list, top = {}, 0
	if not self:still() and self.Phase ~= "Over" then
		for _, mount in self.Herd do
			local beast = herd[mount]
			if beast and not mount.Free and (mount.Info.Rarity >= 3 or mount.Variant > 1) and mount.S > self.S + 6 then
				local worth = Cart.worth(mount.Name, mount.Variant, mount.Size)
				if mount ~= self.Lock and worth > top then
					top = worth
					list = { { Beast = beast, Name = mount.Name, Variant = mount.Variant } }
				end
			end
		end
	end
	Marks.Quiet = Kit.Phone and (Hud.saying() or Keep.On)
	Marks.tag(list)
end

local function bell(self: Sim.Sim)
	if self:still() or self.Phase == "Over" then
		return
	end
	for _, mount in self.Herd do
		local beast = herd[mount]
		if beast and not rung[mount] and not mount.Free and mount.S > self.S + 20 and mount.S < self.S + 190 then
			rung[mount] = true
			local rush = Animals.rush(mount.Variant) > 0
			if rush or mount.Info.Rarity >= 5 then
				Audio.at("Bell", beast.Core.Position, 320, if rush then 1 else 0.7, if rush then 1.12 else 1)
				if rush then
					Hud.word(Animals.title(mount.Name, mount.Variant) .. "!", if mount.Variant > 1 then Animals.Variants[mount.Variant].Color else Rarity.List[mount.Info.Rarity].Top, 2, 1.1)
				end
			end
		end
	end
end

local function record(self: Sim.Sim)
	if not broke and best >= Config.Gate and self.S > best then
		broke = true
		local r = getRoad()
		Audio.play("New")
		Fx.burst("Confetti", r:point(self.S + 14, -24, 9), 30)
		Fx.burst("Confetti", r:point(self.S + 14, 24, 9), 30)
		Hud.word("New record!", "ffcf2e", 4, 1.4)
	end
end

local function chatter(self: Sim.Sim, dt: number)
	call -= dt
	if call > 0 or self:still() or self.Phase == "Over" then
		return
	end
	call = 2.6 + math.random() * 2
	local list = {}
	for _, mount in self.Herd do
		if herd[mount] and mount ~= self.Mount and mount.S > self.S - 12 and mount.S < self.S + 125 then
			table.insert(list, mount)
		end
	end
	if #list > 0 then
		local mount = list[math.random(#list)]
		Audio.call(mount.Name, herd[mount].Core.Position, 200, 0.75)
	end
end

local function complain(self: Sim.Sim, dt: number)
	local mount = self.Mount
	if self.Phase ~= "Drag" or not mount then
		return
	end
	moan -= dt
	if moan <= 0 then
		local heat = math.clamp(mount.Age / mount.Info.Patience, 0, 1)
		cry(mount.Name, 0.62 + heat * 0.4, 0.98 + heat * 0.12)
		moan = (if mount.Mad then 1.1 else 3 - heat * 1.5) + math.random() * 0.7
	end
end

local function step(dt: number)
	local self = sim :: Sim.Sim
	local r = getRoad()
	clock += dt
	if stop > 0 then
		stop -= dt
	end
	rate += (want - rate) * math.min(1, dt * 14)
	local pace = if stop > 0 then 0.12 else rate
	if grace > 0 then
		grace = math.max(0, grace - dt)
		pace = math.min(pace, 0.25 + 0.75 * (1 - grace / GRACE))
	end
	local before = r:point(self.S, self.U)
	local left = math.min(dt, 0.1) * pace
	local steer = Input.read()
	while left > 1e-5 do
		local h = math.min(left, 1 / 40)
		self:step(h, steer)
		if me:GetAttribute("Steady") then
			self.Grip = self.Max
		end
		left -= h
		local events = table.clone(self.Events)
		table.clear(self.Events)
		for _, event in events do
			Guard.run("Event", handle, self, event)
		end
	end
	if lesson == 4 and read < READ then
		local still = self.Phase == "Drag"
		read += if still then dt else 0
		want = if still and read < READ then SLOW else 1
	end
	Keep.step(self, Store.Profile.Runs, dt, Hud.under(), self.Luck.First == true and lesson > 0 and (lesson < 4 or read < READ))
	if Keep.On and not covered then
		Hud.hint("", 0)
	end
	covered = Keep.On
	if lesson == 1 and Keep.On then
		taught = false
	elseif lesson == 1 and not taught and self.Phase == "Drag" then
		taught = true
		hint("Steer")
	end
	if lesson == 1 and self.Phase == "Drag" and self.T < 20 then
		self.Grip = math.max(self.Grip, self.Max * 0.45)
	end
	if lesson == 1 and os.clock() > rested and not Keep.On and self.Phase == "Drag" and self.T > 1.4 and self.Lock and math.abs(self.Lock.U - self.U) < (if self.T > 6 then 10 else 6) then
		lesson, paused = 2, os.clock()
		want = 0.08
		Audio.muffle(0.6, 0.25)
		hint("Leap")
	elseif lesson == 2 and self.Phase ~= "Drag" then
		want = 1
	elseif lesson == 2 and self.Lock and os.clock() - paused > WAIT and want < 0.7 then
		want = 0.7
		Audio.muffle(0, 0.4)
	elseif lesson == 2 and not self.Lock then
		lesson, rested = 1, os.clock() + 3
		want = 1
		Audio.muffle(0, 0.4)
		Hud.hint("", 0)
	end
	local profile = Store.Profile
	if profile and profile.Runs < NEW and not self.Luck.First and self.Phase == "Drag" and self.Lock and self.Cool == 0 and self.Grip < self.Max * LOW and os.clock() > warned then
		warned = os.clock() + 6
		hint("Low")
	end
	if Dive.On and Dive.step(self, herd, dt) then
		want = 1
	end
	dived = Dive.On or (dived and self.Phase == "Leap")
	if not dived and lesson ~= 1 and not (lesson == 2 and self.Phase == "Drag") then
		want = ease:step({ Phase = self.Phase, Cool = self.Cool, T = self.T, Side = if self.Lock then math.abs(self.Lock.U - self.U) else nil }, dt) or want
	end
	if self.Phase == "Tumble" then
		slow = falls < FALLS and self.Lock ~= nil and not self.Due
		want = if slow then 0.3 else 1
	elseif slow then
		slow = false
		falls += 1
		want = 1
	end
	if lesson == 4 and read >= READ and not Keep.On and self.Phase == "Drag" and self.Top - self.Start > Config.Home.Metres + 5 then
		lesson = 5
		hint("Home")
	end
	Guard.run("Coach", Coach.step, self, lesson, Store.Profile.Runs, dt)
	local moving = dt * pace
	local shown = if self.Safe and self.Phase == "Over" then "Drag" else self.Phase
	local after = r:point(self.S, self.U)
	local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
	local sight = after + Vector3.new(0, 2, 0) - eye
	local far = math.max(sight.Magnitude, 1)
	local made = 0
	Guard.run("Curios", Curios.step, self, r, herd, dt)
	Guard.run("Bottles", Bottles.step, self, r, dt)
	Guard.run("Conga", Conga.step, self, herd, dt)
	Guard.run("Unlocks", Unlocks.step, self, r)
	for _, mount in self.Herd do
		local beast = herd[mount]
		local gone = mount.Tame and mount.Free and aboard(self, mount.K)
		if gone and beast then
			herd[mount] = nil
			beast:free()
			beast = nil :: any
		end
		if not beast and not gone and made < 1 and mount.S < self.S + 215 then
			beast = take(mount)
			made += 1
		end
		if beast and mount ~= self.Mount then
			local wait = mount.Wait
			local spot = r:frame(mount.S, mount.U, mount.Y)
			if wait then
				local out = math.sign(mount.Lane)
				if wait == 0 and not mount.Doze then
					Hide.put(mount, spot)
				end
				local turned = 1 - math.clamp((wait - 0.12) / 0.4, 0, 1)
				spot *= CFrame.Angles(0, out * 2.35 * turned * turned * (3 - 2 * turned), 0)
				beast.Jump = if wait > 0 and wait < 0.42 then math.sin(wait / 0.42 * math.pi) * (2 + beast.Tall * 0.25) else 0
				beast:face(if wait == 0 then (if mount.Doze or mount.Nap then "Sleep" else "Idle") elseif wait < 0.42 then "Wake" else "Run")
			else
				beast.Jump = 0
				beast:face(if self:still() then "Idle" elseif mount.Mad then "Mad" else "Run")
			end
			beast:pose(spot, mount.V, mount.VU, mount.Y, moving)
			local offset = beast.Core.Position - eye
			local along = offset:Dot(sight) / far
			local beside = (offset - sight / far * along).Magnitude
			local wide = beast.Tall * 0.55 + 3
			local between = along > -beast.Long * 0.6 and along < far - 3 and beside < wide
			beast:fade(if beast:gap(eye) < (if mount.S < self.S - 3 then 16 else 7) then 1 elseif between then 0.8 else 0, dt)
		end
	end
	local m = self.Mount
	local loads = {}
	for _, cargo in self.Cart do
		if not m or cargo.K ~= m.K then
			table.insert(loads, cargo)
		end
	end
	local view: Rider.View = {
		Cart = loads,
		S = self.S, U = self.U, Y = self.Y, VS = self.VS, VU = self.VU, Phase = shown, T = self.T, LeapT = self.LeapT, Hitch = self.Hitch, Swing = self.Swing, Level = self.Level,
		Mount = if m then { S = m.S, U = m.U, Y = m.Y, V = m.V, VU = m.VU, Mad = m.Mad, Name = m.Name, Variant = m.Variant, Hot = m.Age / m.Info.Patience } else nil,
	}
	local ride = rider :: Rider.Rider
	local hidden = false
	local mine, goal = ride.Beast, if self.Phase == "Drag" and self.Lock then herd[self.Lock] else nil
	if mine then
		hidden = goal ~= nil and mine.Tall > 9 and covers(mine, goal, eye)
		mine:fade(if hidden then 0.5 else 0, dt)
	end
	ride:crew(self.Hitch, true)
	ride:step(r, view, moving)
	if me.Character then
		Avatar.set(me.Character, ride.Root, ride.Pose, ride.Hold)
	end
	RoadView.sync(r, self.S, self.Taken)
	RoadView.step(self.S, moving, r, self.Clock)
	Guard.run("tags", tags, self)
	Guard.run("bell", bell, self)
	Guard.run("record", record, self)
	if self.Phase == "Drag" or self.Phase == "Leap" or (self.Phase == "Tumble" and self.Lock) then
		local ok = self.Lock ~= nil and (self.Phase ~= "Leap" or math.abs(self.Lock.U - self.U) < Config.Leap.SideReach + self.Glove.Reach)
		if self.Phase == "Tumble" then
			Marks.target(herd[self.Lock :: Sim.Mount], true, true, nil, nil, dt)
		else
			local lock = self.Lock
			local ready = ok and (self.Phase == "Leap" or self.Cool == 0)
			Marks.ring(r:frame(self.Ring, self.U, 0.25), ready, self.Sweet, dt)
			Marks.target(if lock then herd[lock] else nil, ready, self.Sweet, if lock then self:need(lock) else nil, self.Max, dt, nil, hidden)
		end
	else
		Marks.hide()
	end
	if self.Phase == "Aim" and m then
		Dial.show(ride.Catch, self.Swing, self.Level, dt)
	else
		Dial.hide(dt)
	end
	dust -= moving
	if dust <= 0 and (self.Phase == "Drag" or self.Phase == "Tumble") and self.Y < 1.5 then
		dust = 0.05
		local info = Worlds.List[self.World]
		if self.Boost > 0 then
			Fx.burst("Spark", ride.Root.Position, 4, HEAT[self.Level])
			Fx.burst("Dust", r:point(self.S - 2, self.U, 0.8), 3, info.Dust)
		end
		Fx.burst("Dust", r:point(self.S - 3, self.U, 0.5), 2, info.Dust)
		if m and m.Y < 1 then
			Fx.burst("Dust", r:point(m.S + 1, m.U, 0.5), 1, info.Dust)
		end
		if m and m.Mad then
			local beast = herd[m]
			if beast then
				Fx.burst("Steam", beast.Head.Position + Vector3.new(0, 1.5, 0), 2)
			end
		end
	end
	local riding = self.Phase == "Drag" and m ~= nil
	hoof = if riding then math.clamp((m :: Sim.Mount).V / 80, 0.3, 1) else 0
	Audio.loop("Snore", if self.Phase == "Aim" then 1 else 0)
	Audio.loop("Wind", if self.Phase == "Over" then 0 else math.clamp((self.VS - 34) / 60, 0, 1.2), 0.85 + math.clamp(self.VS / 110, 0, 1) * 0.4)
	Guard.run("chatter", chatter, self, dt)
	Guard.run("complain", complain, self, dt)
	Audio.loop("Gallop", if riding and (m :: Sim.Mount).Y < 2 then hoof else 0, 0.85 + hoof * 0.35)
	Audio.loop("Slide", if (riding or self.Phase == "Tumble") and self.Y < 1 then 0.9 else 0, 0.9 + hoof * 0.2)
	Guard.run("Others.step", Others.step, r, self.S, dt)
	Hide.step(self.S, moving)
	Guard.run("Wilds", Wilds.step, self, r, moving)
	Guard.run("Rifts", Rifts.step, self, dt)
	Guard.run("Pages", Pages.step, self, r, dt)
	Guard.run("Bandit", Bandit.step, self, r, moving)
	Marks.step(moving)
	Fx.step(moving)
	Spray.step(moving)
	Flair.step(moving)
	if self.Phase == "Drag" and self.Boost > 0 then
		Flair.trail(ride.Root, Dial.Heat[self.Level])
	else
		Flair.trail(if self.Phase == "Leap" then ride.Root else nil, if self.Lock then GOOD else CREAM)
	end
	Mover.flush()
	camera(dt, after - before)
	Guard.run("Hud.live", Hud.live, self, dt)
	sent += dt
	if sent >= 1 / Config.StateRate and not ended then
		sent = 0
		local last = self.Last
		local codes = { 0, 0, 0, 0 }
		for index, cargo in loads do
			codes[index] = Animals.Index[cargo.Name] * Config.Cart.Code + cargo.Variant
		end
		packet = {
			math.round(self.S * 100) / 100, math.round(self.U * 100) / 100, math.round(self.Y * 100) / 100, table.find(Others.Phases, shown) or 2, Animals.Index[last.Name], last.Variant,
			math.round(last.S * 100) / 100, math.round(last.U * 100) / 100, math.round(last.Y * 100) / 100, if m and m.Mad then 1 else 0, math.round(self.LeapT * 100) / 100, #self.Hitch, codes[1], codes[2], codes[3], math.round(math.clamp(self.Grip / self.Max, 0, 1) * 100), codes[4], last.Size,
		}
		Net.state(packet)
	end
	if self.Phase == "Over" and not asked and self.T > (if self.Shoved then 2.1 elseif self.Safe then 1.3 else 1.15) then
		asked = true
		if second() then
			Hud.second(self.Last.Name, self.Last.Variant, function(yes)
				if yes then
					paid = os.clock() + PAID
				else
					finish()
				end
			end)
		else
			finish()
		end
	end
end

local function guestStep(dt: number)
	local id = follow :: number
	local r = getRoad()
	local view = Others.Views[id]
	if not aloft then
		Lobby.step(dt)
		Others.step(r, -60, dt)
		RoadView.step(0, dt)
		Fx.step(dt)
		Flair.step(dt)
		Mover.flush()
		local eye, aim, fov = Crew.view(me.UserId)
		Camera.step({ Eye = eye, Aim = aim, Fov = fov, Rate = 9 }, dt, Vector3.zero)
		return
	end
	Others.step(r, if view then view.S else joined, dt)
	view = Others.Views[id]
	if not view then
		return
	end
	RoadView.sync(r, view.S, {})
	RoadView.step(view.S, dt, r)
	local w = Worlds.at(math.max(view.S, 0))
	Sky.set(w, 2)
	Audio.song(Worlds.List[w].Name, 0.8)
	local ahead = if view.Mount then view.Mount.S else view.S + 14
	Fx.step(dt)
	Flair.step(dt)
	Mover.flush()
	local travel = r:point(view.S, view.U) - r:point(joined, view.U)
	joined = view.S
	Camera.step({ Eye = r:point(view.S - 24, view.U * 0.7, 16), Aim = r:point(ahead + 8, view.U * 0.5, 3), Fov = 76, Rate = 6 }, dt, if travel.Magnitude < 40 then travel else Vector3.zero)
	Hud.guest(view.S, view.Share or 1, Crew.next())
end

local function count(profile: any, offer: any): Catch.Count
	local friends = 0
	for _, other in Players:GetPlayers() do
		if other ~= me and me:GetAttribute("Friend" .. other.UserId) then
			friends += 1
		end
	end
	return { Metres = 0, Perfects = 0, Glove = Gloves.ByName[profile.Glove].Luck, Friends = friends, Pass = me:GetAttribute("Luck") == true, Stampede = offer.Luck.Stampede == true, Fell = false, Times = (me:GetAttribute("LuckX") :: any) or 1 }
end

local function fresh(): () -> boolean
	turn += 1
	local mine = turn
	return function()
		return turn == mine
	end
end

function Run.stage(show: () -> ()): boolean
	if Run.State ~= "Hub" or Modal.Current ~= nil then
		return false
	end
	state("Result")
	walk(false)
	local live = fresh()
	Wipe.close(function()
		if live() then
			show()
		end
	end)
	return true
end

function Run.begin(index: number, quick: boolean?): boolean
	if me:GetAttribute("PetThrow") or me:GetAttribute("JarThrow") or me:GetAttribute("Tugging") or me:GetAttribute("Racing") then
		return false
	end
	local offers = Store.Offers
	if (Run.State ~= "Hub" and Run.State ~= "Result") or not offers or not offers[index] then
		return false
	end
	if Run.Full and Run.Full(Run.State == "Hub") then
		return false
	end
	if Store.Profile.Max < Grip.gate(index) then
		Audio.play("No")
		Toast.say("Train first! " .. Worlds.List[index].Show .. " needs " .. Util.short(Grip.gate(index)) .. " grip", true)
		return false
	end
	local offer = offers[index]
	Store.Offers = nil
	Modal.shut()
	local wiped = quick or index > 1
	state("Run")
	world, seed = index, offer.Seed
	ended, asked = true, true
	local live = fresh()
	local r = getRoad()
	local profile = Store.Profile
	local function go()
		leave()
		release()
		ended, asked, paid = false, false, 0
		rate, want, stop, lesson, read, slow = 1, 1, 0, 0, 0, false
		falls = if profile.Runs > 12 then FALLS else 0
		ease:start(profile.Runs)
		Dive.stop()
		Coach.reset()
		best, taught, broke = profile.Best, false, false
		Keep.reset()
		Conga.reset()
		local s = Sim.new({ Road = r, Seed = offer.Seed, Start = offer.Start, Name = offer.Name, Variant = offer.Variant, Max = profile.Max, Glove = profile.Glove, Luck = offer.Luck, Tails = profile.Tails, Big = me:GetAttribute("Trailer") == true, Count = count(profile, offer), Gate = Rebirth.gate(offer.Start, profile.Rebirths or 0, profile.Best) } :: any)
		sim = s
		Rifts.reset(r, s.Gate)
		Pages.clear()
		local ride = Rider.new(folder)
		rider = ride
		Others.Mine = ride
		Others.crowd(me.UserId)
		local first = s.Mount :: Sim.Mount
		local sleeper = if Run.Sleeper then Run.Sleeper(index) else nil
		if sleeper and sleeper.Name ~= first.Name then
			sleeper:free()
			sleeper = nil
		end
		ride:mount(take(first, sleeper))
		if wiped then
			RoadView.reset(r, offer.Start)
			Camera.cut()
		else
			local camera = Workspace.CurrentCamera :: Camera
			Camera.start(camera.CFrame)
		end
		RoadView.ready(r, offer.Start)
		Sky.set(Worlds.at(math.max(offer.Start, 0)), if wiped then 0 else 1)
		Camera.hold()
		Input.enable(true)
		Hud.start(s, profile)
		Audio.play("Grab")
		Audio.muffle(0, 0.4)
		Audio.rest(0.6)
		Input.Eager = true
		if profile.Runs < 3 then
			hint("Aim")
		else
			Unlocks.ride()
		end
		Net.send("Start", index, seed)
		if Wilds.Nap then
			s:nap(Wilds.Nap)
		end
	end
	if wiped then
		Wipe.close(function()
			if live() then
				go()
			end
		end)
	else
		Guard.run("Begin", go)
	end
	return true
end

function Run.follow(id: number)
	if Run.State ~= "Hub" then
		return
	end
	Net.send("Follow", id)
end

function Run.music()
	Audio.song(if Intro.on(Store.Profile, "Storm") and Stampede.mask(Workspace:GetServerTimeNow()) > 0 then "Stampede" else "Fair")
end

local function arrive()
	Flair.hide()
	release()
	sim = nil
	if me.Character then
		Avatar.clear(me.Character)
	end
	walk(false)
	Net.send("Home")
	Sky.set(1, 0)
	RoadView.reset(getRoad(), 0)
	Audio.quiet()
	Audio.calm()
	Audio.muffle(0, 0.6)
	Audio.rest(0.8)
end

function Run.home()
	if Run.State ~= "Result" then
		return
	end
	leave()
	Guard.run("Modal", Modal.shut)
	walk(true)
	local character = me.Character
	Guard.run("Camera", Camera.release, if character then character:FindFirstChildOfClass("Humanoid") else nil)
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local at, look = root.CFrame.Position, root.CFrame.LookVector;
		(Workspace.CurrentCamera :: Camera).CFrame = CFrame.lookAt(at - look * 10.5 + Vector3.new(0, 6, 0), at + look * 6 + Vector3.new(0, 1.6, 0))
	end
	state("Hub")
end

local function rescue()
	Guard.note("Rescue", Run.State .. " " .. (if sim then sim.Phase else "none"))
	if sim and not ended then
		Guard.run("End", finish)
	else
		Net.send("End", 0, 0, "Fall")
	end
	fresh()
	ended, asked, follow = true, true, nil
	Guard.run("Modal", Modal.shut)
	Guard.run("Input", Input.enable, false)
	Guard.run("Follow", Hud.follow, false)
	Guard.run("Hud", Hud.stop)
	Guard.run("Arrive", arrive)
	sim = nil
	Run.State = "Result"
	Run.home()
end

local waited, broken, last = 0, 0, ""
local PATIENCE = { Run = 5, Result = 1.6, Follow = 4 }
local function stuck(): boolean
	local now = Run.State
	if now == "Run" then
		return ended or sim == nil or rider == nil or (sim.Phase == "Over" and asked and Modal.Current == nil and os.clock() > paid)
	elseif now == "Result" then
		return not Result.shown() and not (Run.Busy and Run.Busy())
	elseif now == "Follow" then
		return follow == nil or Others.Views[follow] == nil
	end
	return false
end

local function settle()
	local character = me.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if not humanoid or (Run.Held and Run.Held()) or me:GetAttribute("PetThrow") or me:GetAttribute("JarThrow") or me:GetAttribute("Tugging") or me:GetAttribute("Racing") then
		return
	end
	if humanoid.WalkSpeed < Config.Walk and not me:GetAttribute("Sneak") then
		walk(true)
	end
	local root = (character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and root.Anchored then
		Avatar.free(character :: Model)
	end
	local camera = Workspace.CurrentCamera :: Camera
	if camera.CameraType == Enum.CameraType.Scriptable or camera.CameraSubject == nil or not camera.CameraSubject:IsDescendantOf(Workspace) then
		Camera.release(humanoid)
	end
end

function Run.watch(dt: number)
	if broken > 1.5 then
		broken, waited = 0, 0
		rescue()
		return
	end
	broken = math.max(0, broken - dt * 0.2)
	if last ~= Run.State then
		last, waited = Run.State, 0
	end
	local before = waited
	waited = if stuck() then waited + dt else 0
	if Run.State == "Run" and before < 1.2 and waited >= 1.2 then
		Hud.hint("Bringing you home", 4)
		if sim and rider and sim.Phase == "Over" then
			ended = false
			Guard.run("End", finish)
		end
	end
	if waited > ((PATIENCE :: any)[Run.State] or 3) then
		waited = 0
		rescue()
	elseif Run.State == "Hub" then
		settle()
		if Run.Tidy then
			Run.Tidy()
		end
	end
end

function Run.Lobby(): boolean
	return Run.State == "Hub" or (Run.State == "Result" and sim == nil)
end

function Run.back()
	local self = sim
	if self and Run.State == "Run" and self:home() then
		Hud.hint("", 0)
	end
end

function Run.reset()
	if Run.State == "Run" then
		if sim and not ended then
			finish()
		end
	elseif Run.State == "Follow" then
		Run.back()
	elseif Run.State == "Hub" then
		Net.send("Reset")
	end
end

function Run.now(): Sim.Sim?
	return sim
end

function Run.tap()
	if Run.State == "Follow" then
		if aloft and Crew.spend() then
			Net.send("Throw")
			Audio.play("Swoosh", 1.2, 0.7)
			Hud.pull()
		end
	elseif sim and Run.State == "Run" then
		if lesson == 1 then
			if sim.Phase == "Drag" and sim.T < 4 then
				return
			end
			lesson = 2
		end
		sim:tap()
	end
end

function Run.start()
	Input.Tap = Run.tap
	Input.Home = Run.back
	Hud.Home = Run.back
	Net.on("Spawn", function(k, name, variant)
		local self = sim
		if self and Run.State == "Run" and not self.Safe and self.Phase ~= "Over" and Animals.ByName[name] then
			local at = self.S + 150
			local side = if self.U > 0 then -9 else 9
			local mount = Sim.mount(k, name, variant, at, side, Worlds.at(at))
			mount.Close = Config.Herd.Slow
			mount.V = if self:still() then 0 else self.Flow - mount.Close
			table.insert(self.Herd, mount)
			Audio.play("Bell")
			Hud.word(Animals.title(name, variant) .. "!", Animals.Variants[variant].Color, 2, 1.2)
		end
	end)
	Net.on("Conga", function(k, size, variant)
		if sim and Run.State == "Run" and sim.Conga then
			Conga.prize(sim, k, size, variant, getRoad():point(sim.S, sim.U, sim.Y))
		end
	end)
	Net.on("Call", function(k, name, variant)
		if sim and Run.State == "Run" and Animals.ByName[name] then
			sim.Lit = 0
			sim:call(k, name, variant)
		end
	end)
	Wilds.Go = function(place)
		if Run.State == "Hub" and Store.Offers and Store.Offers[place] and Store.Profile.Best >= Worlds.List[place].From and not Rifts.locked(place) then
			Run.begin(place, true)
		elseif Run.State == "Hub" then
			Audio.play("No")
			local lock = Rifts.locked(place)
			Hud.hint(if lock then "<y>" .. Worlds.List[place].Show .. "</y> needs <g>Rebirth " .. lock .. "</g>" else "Ride to <y>" .. Worlds.List[place].Show .. "</y> to open it", 3)
		end
	end
	Wilds.Left = function()
		local self, nap = sim, Wilds.Nap
		return if self and nap and Run.State == "Run" and nap.S > self.S and nap.S - self.S < 3500 then nap.S - self.S else nil
	end
	Wilds.Placed = function(nap)
		if sim and Run.State == "Run" and not ended then
			sim:nap(nap)
		end
	end
	Wilds.Gone = function(id)
		if sim and Run.State == "Run" then
			sim:wake(id)
		end
	end
	Wilds.start()
	RoadView.Rise = function(at)
		Audio.at("Shard", at, 320, 0.7, 0.92 + math.random() * 0.2)
		Fx.burst("Dust", at, 8, "8ff7e8")
	end
	RoadView.Thud = function(at)
		Audio.at("Stomp", at, 260, 0.6, 1.25)
		Fx.burst("Dust", at, 14, "ffe0c0")
		Fx.shake(0.18)
	end
	Net.on("NoSpare", function()
		if sim and sim.Phase == "Over" and not ended then
			finish()
		end
	end)
	Curios.Swap = function(mount, made)
		local old = herd[mount]
		take(mount, made)
		if rider and rider.Beast == old then
			rider:mount(made)
		end
		if old then
			old:free()
		end
	end
	Bottles.start()
	Curios.start(function()
		return if Run.State == "Run" and not ended then sim else nil, getRoad(), herd
	end)
	Net.on("Revive", function()
		if sim and sim.Phase == "Over" and not ended then
			asked, paid = false, 0
			sim:revive()
		end
	end)
	Crew.Give = function(item, from, size)
		if sim and Run.State == "Run" and sim.Phase ~= "Over" then
			local player = Players:GetPlayerByUserId(from)
			if item == "Honey" then
				sim:heal(Rules.snack(size))
				Audio.play("Honey")
			else
				sim:power(item)
			end
			Hud.helped(if player then player.DisplayName else "Your crew", item)
		end
	end
	Crew.Landed = function(id)
		if id == me.UserId then
			Fx.shake(0.5)
			Hud.follow(true)
		elseif sim and Run.State == "Run" then
			local player = Players:GetPlayerByUserId(id)
			Hud.word((if player then player.DisplayName else "A friend") .. " joined! +" .. math.floor(Rules.Bonus * 100 + 0.5) .. "% coins", "7fd6ff", 3, 1.6)
		end
	end
	Net.on("Join", function(id, leadId, _place, at)
		if id == me.UserId then
			Modal.shut()
			follow = leadId
			joined = at
			aloft = false
			walk(false)
			state("Follow")
			Camera.start((Workspace.CurrentCamera :: Camera).CFrame)
			Camera.hold()
			local live = fresh()
			task.delay(Rules.Gone, function()
				if not live() then
					return
				end
				Wipe.close(function()
					if not live() then
						return
					end
					local view = Others.Views[leadId]
					joined = if view then view.S else at
					RoadView.reset(getRoad(), joined)
					Camera.cut()
					Camera.hold()
					Input.enable(true)
					aloft = true
				end)
			end)
		end
	end)
	Net.on("Result", function(result)
		local guest = Run.State == "Follow"
		if Run.State == "Hub" or (result.Seed and result.Seed ~= seed and not ended) then
			Store.patch(result.Profile)
			if Run.State == "Hub" and result.List and Run.Late then
				Run.Late(result.List)
			end
			return
		end
		if guest then
			follow = nil
			Hud.follow(false)
		end
		Input.enable(false)
		Hud.stop()
		if result.List and Run.Catch then
			local ids = {}
			for _, row in result.List do
				table.insert(ids, row.Pet.Id)
			end
			Run.Catch(ids)
		end
		state("Result")
		Store.patch(result.Profile)
		local live = fresh()
		Wipe.close(function()
			if not live() then
				return
			end
			arrive()
			if Run.Arrive then
				Run.Arrive(result, world, guest)
			end
		end)
	end)
	RunService.PreRender:Connect(function(dt)
		if (Run.State == "Run" or Run.State == "Result") and sim and rider then
			if not Guard.run("Ride", step, dt) then
				broken += dt
			end
		elseif Run.State == "Follow" and follow then
			if not Guard.run("Follow", guestStep, dt) then
				broken += dt
			end
		end
	end)
end

return Run
