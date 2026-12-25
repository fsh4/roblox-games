--!strict
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Config = require(Shared.Config)
local Grip = require(Shared.Grip)
local Layout = require(Shared.Pens)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Avatar = require(script.Parent.Avatar)
local Beast = require(script.Parent.Beast)
local Camera = require(script.Parent.Camera)
local Fit = require(script.Parent.Fit)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Input = require(script.Parent.Input)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Pen = require(script.Parent.Pen)
local Pose = require(script.Parent.Pose)
local Kinds = require(script.Parent.CrateKinds)
local Script = require(script.Parent.CrateScript)
local Aura = require(script.Parent.Aura)
local Audio = require(script.Parent.Sound)
local Cutscene = require(script.Parent.Cutscene)
local StarCrate = require(script.Parent.Scenes.StarCrate)
local Stage = require(script.Parent.Stage)
local Store = require(script.Parent.Store)
local Cards = require(script.Parent.UI.Cards)
local Reveal = require(script.Parent.UI.Reveal)
local SideCrates = require(script.Parent.SideCrates)

local Crate = { On = false, Beat = 0 }
local me = Players.LocalPlayer
local away = CFrame.new(0, -4000, 0)
local WHITE = Color3.new(1, 1, 1)
local FACE = 0.7
local INSIDE, UPRIGHT, CHEER = 14.5, 3, 2.2
local HIGH, LONG, WIDE = 17, 25, 22
local REST, OVER = 2.5, 14
local SIDES = { Vector3.new(15, 0, 8), Vector3.new(-15, 0, 9), Vector3.new(3, 0, 16) }
local ROOKIE = 15
local BEHIND, SPECIAL = 2, 100000
local LEAD = 4
local TOUCH: { [string]: { Burst: string, Count: number, Sound: string, Tone: string } } = {
	GoldenPoodle = { Burst = "Coin", Count = 30, Sound = "Coins", Tone = "ffd45a" },
}
local NIGHT, DEEP = Util.hex("1d1857"), Util.hex("0d0a2c")

type Row = { Pet: Catch.Pet, Look: Kinds.Kind, How: string, Sold: number, Gold: boolean, Tier: number, Full: boolean, Hype: boolean, Star: boolean, Beats: { Script.Beat } }
type Box = { Kind: string, Look: Kinds.Kind, Body: MeshPart, Lid: MeshPart, Side: Vector3, Late: number, Landed: boolean }
type Extra = { Beast: Beast.Beast, Side: Vector3, From: Vector3, T: number }
type Show = {
	Rows: { Row }, Sides: { SideCrates.Row }, Index: number, T: number, Beat: number, Clock: number, Limit: number, Boxes: { Box }, Extras: { Extra }, Beast: Beast.Beast?, Size: number, Dark: boolean,
	Shake: number, ShakeT: number, Open: number, Fly: CFrame, FlyV: Vector3, Pop: number, Shown: number, Told: boolean, Finished: boolean, Starred: boolean, Done: () -> (), Side: number, Orbit: number, Color: Color3, Tapped: number, Wide: (number) -> number,
}
local show: Show?
local line: Highlight?

local function outline(beast: Beast.Beast?, color: Color3?)
	local item = line
	if not item then
		local made = Instance.new("Highlight")
		made.FillColor = Color3.new(0, 0, 0)
		made.FillTransparency = 0
		made.OutlineTransparency = 0
		made.DepthMode = Enum.HighlightDepthMode.Occluded
		made.Enabled = false
		made.Parent = Stage.Folder
		line, item = made, made
	end
	local light = item :: Highlight
	light.Adornee = if beast then beast.Folder else nil
	light.Enabled = beast ~= nil
	if color then
		light.OutlineColor = color
	end
end

local function scale(pet: Catch.Pet, size: number): number
	return math.min(Fit.scale(pet.Name, 8.2, 7.4, 7) * Catch.Sizes[size].Scale, Fit.scale(pet.Name, LONG, HIGH, WIDE))
end

local function swap(pet: Catch.Pet, size: number, dark: boolean)
	local s = show :: Show
	if s.Beast and s.Size == size and s.Dark == dark then
		return
	end
	if s.Beast then
		s.Beast:free()
	end
	local beast = Beast.new(pet.Name, pet.Variant, Stage.Folder, scale(pet, size))
	beast:face("Run")
	beast:dark(dark)
	s.Beast, s.Size, s.Dark, s.Pop = beast, size, dark, 0
	outline(if dark then beast else nil, s.Color)
end

local function middle(): Vector3
	local s = show :: Show
	return (Stage.At * CFrame.new(0, if s.Beast then s.Beast.High * 0.5 else 3.6, 0)).Position
end

local function paint(color: Color3, strong: number)
	local s = show :: Show
	s.Color = color
	Stage.light(color, 62 + strong * 9, math.max(0, 0.4 - strong * 0.08))
	if line then
		line.OutlineColor = color:Lerp(WHITE, 0.35)
	end
end

local function lid(box: Box, at: CFrame, angle: number)
	Mover.put(box.Body, at * Models.offset(box.Kind, 1))
	Mover.put(box.Lid, at * Models.hinge(box.Kind .. "_Lid", 1, angle))
end

local function drop(row: number)
	local s = show :: Show
	local box = s.Boxes[row]
	if box then
		Models.give(box.Kind, box.Body)
		Models.give(box.Kind .. "_Lid", box.Lid)
		s.Boxes[row] = nil
	end
end

local function rarity(row: Row): Color3
	local rank = Animals.ByName[row.Pet.Name].Rarity
	return Util.hex(if row.Pet.Variant > 1 then Animals.Variants[row.Pet.Variant].Color elseif rank == 1 then "62aeff" else Cards.rank(row.Pet.Name).Low)
end

local acts: { [string]: (Row, any, boolean) -> () } = {}

function acts.Leap(row: Row, _: any, quiet: boolean)
	if quiet then
		return
	end
	Reveal.hush(true)
	outline(nil)
	Stage.tone(DEEP, 8)
	StarCrate.leap(row.Pet.Name, row.Pet.Variant)
end

function acts.Land(row: Row, _: any, quiet: boolean)
	if quiet then
		return
	end
	local at = Stage.At.Position
	local look = row.Look
	Audio.play("Land", 0.8, 1.1)
	Audio.play(look.Knock, look.Pitch * 0.8, 0.8)
	Fx.shake(0.4)
	Fx.burst("Dust", at + Vector3.new(0, 0.8, 0), 18, "ffffff")
	Fx.burst(look.Burst, at + Vector3.new(0, 1.5, 0), 8, look.Tone)
	Flair.wave(Stage.At * CFrame.new(0, 0.4, 0), "ffffff", 24)
end

function acts.Shake(row: Row, step: number, quiet: boolean)
	local s = show :: Show
	s.Shake, s.ShakeT = step, 0
	local colour = Util.hex(Script.Lights[math.min(step, #Script.Lights)])
	paint(colour, step)
	Stage.dusk(math.max(0.1, 0.34 - step * 0.06))
	if row.Tier >= 3 then
		Stage.tone(NIGHT, 5)
	end
	if quiet then
		return
	end
	if row.Star then
		StarCrate.leak(step)
	end
	local look = row.Look
	Audio.play(look.Knock, look.Pitch * (0.86 + step * 0.12))
	Fx.burst(look.Burst, Stage.At.Position + Vector3.new(0, 7, 0), 3 + step * 2, look.Tone)
	if row.Tier >= 3 then
		Audio.play("Heart", 0.94 + step * 0.05)
	end
	Fx.shake(0.1 + step * 0.05)
	Fx.burst("Glow", Stage.At.Position + Vector3.new(0, 6.6, 0), 4 + step * 3, colour:ToHex())
	Flair.wave(Stage.At * CFrame.new(0, 0.4, 0), colour:ToHex(), 18 + step * 4)
end

function acts.Open(row: Row, value: number, quiet: boolean)
	local s = show :: Show
	local at = Stage.At
	local box = s.Boxes[s.Index]
	local look = row.Look
	s.Open = 0
	if box then
		s.Fly = at * Models.offset(box.Kind .. "_Lid", 1)
		s.FlyV = look.Lid
	end
	Fx.debris(at.Position + Vector3.new(0, 3, 0), look.Bits, look.Count, Vector3.new(0, look.Up, 0))
	Fx.burst("Dust", at.Position + Vector3.new(0, 1, 0), 12, look.Tone)
	Fx.burst(look.Burst, at.Position + Vector3.new(0, 4, 0), 26, look.Tone)
	Fx.burst("Flare", at.Position + Vector3.new(0, 4, 0), 1, look.Tone)
	Fx.shake(0.45)
	Audio.play("Burst")
	if look.Crack ~= "Burst" then
		Audio.play(look.Crack, 1, 0.8)
	end
	Reveal.wait(nil)
	if quiet then
		return
	end
	paint(Util.hex(Cards.rank(row.Pet.Name).Low), 1)
	swap(row.Pet, 1, true)
	Stage.tone(if row.Tier >= 5 then DEEP elseif row.Tier >= 2 then NIGHT else Util.hex("2f49b8"), 7)
	Reveal.count(1, value, if row.Tier > 1 then 0.32 else 0.2)
	Reveal.tag(Cards.rank(row.Pet.Name).Name, Util.hex(Cards.rank(row.Pet.Name).Top))
end

function acts.Skin(row: Row, value: number, _: boolean)
	local skin = Animals.Variants[row.Pet.Variant]
	local color = Util.hex(skin.Color)
	paint(color, 3)
	Reveal.count(nil, value, 0.3)
	Reveal.tag(skin.Name .. " x" .. math.floor(1 / skin.Odds + 0.5), color)
	Audio.play("Step", 1)
	Fx.shake(0.28)
	local s = show :: Show
	s.Pop = 0
	Aura.burst(row.Pet.Variant, middle(), Stage.At.Position.Y, 1)
	Flair.wave(Stage.At * CFrame.new(0, 0.4, 0), skin.Color, 40, 0.6)
end

function acts.Grow(row: Row, value: { number }, _: boolean)
	local size = value[1]
	local kind = Catch.Sizes[size]
	local color = Util.hex(kind.Color)
	paint(color, 1 + size)
	swap(row.Pet, size, true)
	Reveal.count(nil, value[2], 0.3)
	Reveal.tag(string.upper(kind.Name), color)
	Audio.play("Step", 1 + size * 0.09)
	Fx.shake(0.2 + size * 0.09)
	Fx.burst("Ring", Stage.At.Position + Vector3.new(0, 1, 0), 10 + size * 2, kind.Color)
	Flair.wave(Stage.At * CFrame.new(0, 0.4, 0), kind.Color, 30 + size * 10, 0.6)
end

function acts.Show(row: Row, _: any, quiet: boolean)
	local s = show :: Show
	local color = rarity(row)
	local pet = row.Pet
	drop(s.Index)
	if row.Star then
		StarCrate.land()
		Reveal.hush(false)
	end
	s.Open, s.Orbit = 9, 0
	swap(pet, pet.Size, false)
	paint(color, 2 + row.Tier)
	Stage.tone(if pet.Variant > 1 then NIGHT:Lerp(color, 0.12) else color:Lerp(Color3.new(0, 0, 0), if row.Tier >= 4 then 0.5 else 0.3), 9)
	Stage.dusk(0.42)
	Stage.Spin = 1 + row.Tier * 0.35
	Reveal.show(pet, row.How, row.Sold)
	local total = (Store.Profile and Store.Profile.Crates or #s.Rows) - #s.Rows + s.Index
	local touch = TOUCH[pet.Name]
	if touch then
		Fx.burst(touch.Burst, middle() + Vector3.new(0, 4, 0), touch.Count, touch.Tone)
		Fx.burst("Confetti", middle() + Vector3.new(0, 7, 0), touch.Count)
		Audio.play(touch.Sound, 1.1, 0.7)
	end
	Reveal.nails((total - 1) % Config.Cart.Tenth + 1)
	Reveal.wait(nil)
	Audio.muffle(0, 0.3)
	local at = middle()
	Audio.play(if row.Tier >= 4 then "Jackpot" elseif row.Tier >= 2 then "Lucky" else "New", if row.Tier < 2 then 1.08 else 1)
	Fx.burst("Star", at, 14 + row.Tier * 9, color:ToHex())
	Flair.wave(Stage.At * CFrame.new(0, 0.4, 0), color:ToHex(), 34 + row.Tier * 8, 0.6)
	Fx.shake(0.25 + row.Tier * 0.09)
	if row.Tier >= 2 then
		Reveal.flash(0.25 + row.Tier * 0.08)
		Fx.burst("Confetti", at + Vector3.new(0, 6, 0), 18 + row.Tier * 12)
	end
	local cheer = if row.Tier >= 3 then Script.Words[row.Tier] elseif row.Hype then Script.Cheers[(s.Index + pet.Id) % #Script.Cheers + 1] else nil
	if cheer then
		task.delay(FACE + 0.2, function()
			if show == s and s.Beast and s.Rows[s.Index] == row then
				Reveal.praise(cheer, color)
			end
		end)
	end
	if row.Tier < 3 and row.Hype then
		Reveal.flash(0.3)
		Fx.burst("Confetti", at + Vector3.new(0, 6, 0), 34)
		Fx.burst("Ring", at, 12, color:ToHex())
		task.delay(0.22, function()
			if show == s then
				Flair.wave(Stage.At * CFrame.new(0, 0.4, 0), "ffffff", 58, 0.7)
				Fx.burst("Star", at, 22, "ffe14d")
			end
		end)
	end
	if not quiet or row.Tier >= 2 then
		task.delay(0.14, function()
			Audio.voice(pet.Name, 1.1)
		end)
	end
end

local function prompt(): string
	return if Input.Kind == "Touch" then "Tap to skip" elseif Input.Kind == "Pad" then "Press A to skip" else "Press SPACE to skip"
end

local function begin(index: number)
	local s = show :: Show
	local row = s.Rows[index]
	s.Index, s.T, s.Beat, s.Shake, s.ShakeT, s.Open, s.Told, s.Orbit = index, 0, 1, 0, 9, -1, false, 0
	outline(nil)
	Reveal.crate(index, #s.Rows, row.Gold)
	if row.Full then
		Stage.tone(if row.Gold then Util.hex("d98a12") else Util.hex("3f7bff"), 5, index == 1)
		Stage.light(Util.hex(row.Look.Light), 66, 0.35)
		Stage.dusk(0.34)
		Stage.Spin = 1
		Reveal.wait(prompt())
		if row.Tier >= 3 then
			Audio.muffle(0.75, 0.6)
		end
	end
end

local function finish()
	local s = show :: Show
	if not s.Finished then
		s.Finished = true
		Crate.On = false
		ContextActionService:UnbindAction("CrateSkip")
		Reveal.done()
		s.Done()
	end
end

local function follow()
	local s = show :: Show
	if s.Index >= #s.Rows then
		finish()
		return
	end
	local beast = s.Beast
	if beast then
		local row = s.Rows[s.Index]
		local small = Fit.scale(row.Pet.Name, 9, 8, 7.5)
		local kept = Beast.new(row.Pet.Name, row.Pet.Variant, Stage.Folder, math.min(small, scale(row.Pet, row.Pet.Size)))
		kept:face("Idle")
		kept.Stroll = true
		table.insert(s.Extras, { Beast = kept, Side = SIDES[(#s.Extras) % #SIDES + 1], From = Stage.At.Position, T = 0 })
		beast:free()
		s.Beast = nil
		Audio.play("Leap", 1.1, 0.8)
	end
	Reveal.clear()
	begin(s.Index + 1)
end

local function run(quiet: boolean)
	local s = show :: Show
	local row = s.Rows[s.Index]
	local beat = row.Beats[s.Beat]
	s.Beat += 1
	if beat.Kind == "Next" then
		follow()
	else
		acts[beat.Kind](row, beat.Value, quiet)
	end
end

local function skip()
	local s = show
	if not s or s.Finished or s.Clock - s.Tapped < 0.18 then
		return
	end
	s.Tapped = s.Clock
	local row = s.Rows[s.Index]
	local opened, shown = false, false
	for index = 1, s.Beat - 1 do
		opened = opened or row.Beats[index].Kind == "Open"
		shown = shown or row.Beats[index].Kind == "Show"
	end
	local goal = if shown then "Next" elseif opened then "Show" else "Open"
	while s.Beat <= #row.Beats do
		local beat = row.Beats[s.Beat]
		if beat.Kind == goal then
			s.T = beat.At
			return
		end
		if beat.Kind == "Land" then
			(s.Boxes[s.Index] :: Box).Landed = true
		end
		s.Beat += 1
	end
end

local function zone(): number
	local profile = Store.Profile
	return Grip.zone((profile and profile.Max) or 0)
end

local function behind(pet: Catch.Pet): boolean
	local home = Worlds.Index[Animals.ByName[pet.Name].World]
	return home ~= nil and zone() - home >= BEHIND and pet.Size <= 2 and pet.Odds < SPECIAL and (pet.Variant == 1 or Animals.Variants[pet.Variant].Odds >= 0.01)
end

local function rookie(): boolean
	local profile = Store.Profile
	return profile ~= nil and (profile.Crates or 0) <= ROOKIE
end

function Crate.sift(list: { any }): { any }
	local profile = Store.Profile
	if rookie() or ((profile and profile.Set and profile.Set.Show) or 1) ~= 1 then
		return list
	end
	local kept = {}
	for _, item in list do
		if not behind(item.Pet) then
			table.insert(kept, item)
		end
	end
	return kept
end

function Crate.rest(list: { any }, kept: { any }): { any }
	local out = {}
	for _, item in list do
		if not table.find(kept, item) then
			table.insert(out, item)
		end
	end
	return out
end

local function wanted(pet: Catch.Pet, new: boolean): boolean
	local profile = Store.Profile
	local show = (profile and profile.Set and profile.Set.Show) or 1
	if show == 1 and rookie() then
		return true
	end
	if show == 1 and profile and not new and pet.Variant == 1 and pet.Size <= 2 then
		return Catch.income(pet) * 40 >= (profile.Income or 0)
	end
	return pet.Odds >= Script.Gate[show]
end

local function lead(item: any, last: boolean): boolean
	local pet: Catch.Pet = item.Pet
	return last or item.Pack ~= nil or Script.tier(pet.Odds) >= LEAD or (item.New == true and Cutscene.has(pet.Name))
end

function Crate.play(all: { any }, done: () -> (), others: { any }?)
	local rows: { Row }, boxes: { Box } = {}, {}
	local list: { any }, sides: { SideCrates.Row } = {}, {}
	for index, item in all do
		if lead(item, index == #all) then
			table.insert(list, item)
		else
			table.insert(sides, { Pet = item.Pet, Look = Kinds.of(item.Pet.Name, item.Count ~= nil and item.Count.Tenth == true, nil), Sold = item.Sold })
		end
	end
	for _, item in others or {} do
		table.insert(sides, 1, { Pet = item.Pet, Look = Kinds.of(item.Pet.Name, item.Count ~= nil and item.Count.Tenth == true, nil), Sold = item.Sold })
	end
	local quick = not (list[1].Pack ~= nil or wanted(list[1].Pet, list[1].New == true))
	local pause = SideCrates.wait(#sides, quick)
	local limit, hype = OVER, zone() == 1
	local starred = false
	for index, item in list do
		local pet: Catch.Pet = item.Pet
		local full = item.Pack ~= nil or wanted(pet, item.New == true)
		local gold = item.Count ~= nil and item.Count.Tenth == true
		local tier = Script.tier(pet.Odds)
		local star = full and not starred and Cutscene.has(pet.Name)
		if star then
			starred = true
			local long = Cutscene.fresh(pet.Name, pet.Variant, item.New == true)
			StarCrate.ready(pet.Name, pet.Variant, long)
			if long then
				Cutscene.note(pet.Name)
			end
		end
		rows[index] = { Pet = pet, Look = Kinds.of(pet.Name, gold, item.Pack), How = item.How, Sold = item.Sold, Gold = gold, Tier = tier, Full = full, Hype = hype and full, Star = star, Beats = Script.make(pet, tier, full, index == 1, index == #list, hype, if star then StarCrate.Time else nil, if index == 1 then pause else nil) }
		limit += rows[index].Beats[#rows[index].Beats].At
	end
	show = {
		Rows = rows, Sides = sides, Index = 1, T = 0, Beat = 1, Clock = 0, Limit = limit, Boxes = boxes, Extras = {}, Size = 0, Dark = false, Shake = 0, ShakeT = 9, Open = -1, Fly = away, FlyV = Vector3.zero,
		Starred = starred, Pop = 9, Shown = 0, Told = false, Finished = false, Done = done, Side = 8.2, Orbit = 0, Color = WHITE, Tapped = 0, Wide = function(z: number): number
			return (14 + z) * 0.85
		end,
	}
	Stage.show()
	SideCrates.load(sides, quick)
	local late = 0
	for index, row in rows do
		if row.Full then
			local look = row.Look
			local kind = look.Body
			boxes[index] = { Kind = kind, Look = look, Body = Models.take(kind, Stage.Folder), Lid = Models.take(kind .. "_Lid", Stage.Folder), Side = SIDES[(index - 2) % #SIDES + 1], Late = late, Landed = false }
			late += 0.14
		end
	end
	Fx.Floor = Stage.At.Position.Y
	Crate.On, Crate.Beat = true, os.clock()
	Pen.Quiet = true
	Camera.cut()
	Camera.hold()
	Reveal.Skip = skip
	Reveal.open()
	begin(1)
	ContextActionService:BindActionAtPriority("CrateSkip", function(_, state)
		local down = state == Enum.UserInputState.Begin
		if StarCrate.on() then
			StarCrate.press(down)
		elseif down then
			skip()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.ButtonA, Enum.KeyCode.E)
end

local function shot(dt: number)
	local s = show :: Show
	local row = s.Rows[s.Index]
	local view = (Workspace.CurrentCamera :: Camera).ViewportSize
	local short = view.Y < 560
	local function spread(near: number, fov: number)
		local slope = math.tan(math.rad(fov) / 2) * view.X / math.max(view.Y, 1)
		s.Wide = function(z: number): number
			return (near + z) * slope
		end
	end
	local beast = s.Beast
	local swing = math.sin(s.Clock * 0.5) * 0.1 + s.Orbit
	if beast then
		local high, long = beast.High, beast.Long
		local room = if s.Finished then 1.9 else 1.72
		local far = math.clamp(math.max(high * room, long * 1.6) + 1.5, 11, 46) * (if short then 1.04 else 1)
		local near = math.min(far, math.clamp(far * 0.72, INSIDE, 26))
		local punch = if s.Pop < 0.35 then (1 - s.Pop / 0.35) * 5 else 0
		local fov = math.min(math.deg(math.atan(math.tan(math.rad(28)) * far / near)) * 2, 84) - punch
		local base = Stage.At * CFrame.Angles(0, swing, 0)
		local eye, aim = base * Vector3.new(near * 0.15, high * 0.42 + near * 0.2, -near), Stage.At * Vector3.new(0, high * (if not s.Finished then 0.66 elseif short then 0.44 else 0.52), 0)
		spread(near, fov + punch)
		if not s.Dark and s.Pop < FACE and row.Full then
			local head = Vector3.new(0, beast.Head.Position.Y - Stage.At.Position.Y + high * 0.1, 0)
			local gap = math.max(high * 1.05, 8)
			Camera.step({ Eye = base * (head + Vector3.new(gap * 0.12, gap * 0.1, -gap - long * 0.3)), Aim = Stage.At * (head + Vector3.new(0, high * 0.12, 0)), Fov = 52 - s.Pop * 6, Rate = 16 }, dt, Vector3.zero)
			return
		end
		Camera.step({ Eye = eye, Aim = aim, Fov = fov, Rate = if s.Finished then 3 elseif s.Dark then 7 else 5 }, dt, Vector3.zero)
		return
	end
	local k = math.clamp(s.T / math.max(Script.opened(row.Beats), 0.5), 0, 1)
	local base = Stage.At * CFrame.Angles(0, swing, 0)
	spread(20 - k * 5.5, 62 - k * 11)
	Camera.step({ Eye = base * Vector3.new(3.4 * (1 - k), 9.6 - k * 2.4, -20 + k * 5.5), Aim = Stage.At * Vector3.new(0, 3.6, 0), Fov = 62 - k * 11, Rate = 7 }, dt, Vector3.zero)
end

local function owner(dt: number)
	local s = show :: Show
	local character = me.Character
	if not character then
		return
	end
	local beast = s.Beast
	local bright = beast ~= nil and not s.Dark
	s.Side = Util.approach(s.Side, if beast then 3.8 + math.max(beast.Long * 0.4, beast.High * 0.42) else 8.2, 7, dt)
	local at = Stage.At * CFrame.new(-s.Side, 0, if beast then 2 else -2.8) * CFrame.Angles(0, if bright then -0.3 else -0.85, 0)
	if bright and s.Pop > CHEER then
		Avatar.rest(character, at * CFrame.new(0, UPRIGHT, 0))
		return
	end
	local pose = if bright then Pose.cheer(s.Pop) else Pose.eager(s.T * (1 + s.T * 0.2))
	local hop = if bright then math.abs(math.sin(s.Pop * 8)) * 0.9 else 0
	Avatar.set(character, at * CFrame.new(0, hop - Pose.sole(pose), 0), pose)
end

local function wiggle(move: Kinds.Move, k: number, strong: number, step: number): CFrame
	local wave, fade = math.sin(k * math.pi), 1 - k
	local swing = math.sin(k * math.pi * 3) * fade * (0.05 + step * 0.045)
	if move == "Rattle" then
		local fast = math.sin(k * math.pi * 9) * fade * (0.03 + step * 0.02)
		return CFrame.new(fast * 3, wave * strong * 0.5, 0) * CFrame.Angles(fast * 0.6, fast * 2, fast)
	elseif move == "Sway" then
		return CFrame.new(-swing * 4, wave * strong * 0.3, 0) * CFrame.Angles(0, swing * 0.5, swing * 1.8)
	elseif move == "Spin" then
		return CFrame.new(0, wave * strong, 0) * CFrame.Angles(0, (1 - (1 - k) ^ 3) * math.pi * 2 * (if strong > 0 then 1 else 0), swing * 0.6)
	elseif move == "Swell" then
		return CFrame.new(0, wave * strong * 0.6, -wave * strong * 0.6) * CFrame.Angles(wave * strong * 0.09, 0, swing * 0.5)
	end
	return CFrame.new(0, wave * strong, 0) * CFrame.Angles(0, 0, swing)
end

local function crates(dt: number)
	local s = show :: Show
	for index, box in s.Boxes do
		local mine = index == s.Index
		if mine and s.Open >= 0 then
			s.Open += dt
			s.FlyV -= Vector3.new(0, 95 * dt, 0)
			local turn = box.Look.Turn * dt
			s.Fly = (CFrame.new(s.FlyV * dt) * s.Fly) * CFrame.Angles(turn.X, turn.Y, turn.Z)
			Mover.put(box.Lid, if s.Open < 1.1 then s.Fly else away)
			Mover.put(box.Body, away)
			continue
		end
		local fall = math.clamp((s.Clock - box.Late) / Script.Drop, 0, 1)
		local up = 44 * (1 - fall * fall)
		if index > 1 and not mine then
			lid(box, Stage.At * CFrame.new(box.Side + Vector3.new(0, up, 0)) * CFrame.Angles(0, -box.Side.X * 0.03, 0), 0)
		elseif mine then
			local at = Stage.At
			if index > 1 then
				local k = math.clamp(s.T / Script.Drop, 0, 1)
				at = Stage.At * CFrame.new(box.Side * (1 - k) + Vector3.new(0, math.sin(k * math.pi) * 9, 0)) * CFrame.Angles(0, k * math.pi * 2, 0)
			else
				at = Stage.At * CFrame.new(0, up, 0)
			end
			s.ShakeT += dt
			local k = math.clamp(s.ShakeT / 0.3, 0, 1)
			local strong = if s.Shake > 0 then 0.5 + s.Shake * 0.24 else 0
			local gape = if s.Shake > 0 then math.sin(k * math.pi) * (0.16 + s.Shake * 0.07) + math.min(s.Shake, 5) * 0.025 else 0
			lid(box, at * wiggle(box.Look.Move, k, strong, s.Shake), gape)
		end
	end
end

function Crate.step(dt: number)
	local s = show
	if not s then
		return
	end
	s.Clock += dt
	s.T += dt
	s.Pop += dt
	if s.Clock > s.Limit then
		finish()
	end
	for _ = 1, 12 do
		local row = s.Rows[s.Index]
		local beat = row.Beats[s.Beat]
		if s.Finished or not beat or s.T < beat.At then
			break
		end
		run(false)
	end
	if show ~= s then
		return
	end
	local row = s.Rows[s.Index]
	if row.Tier >= 4 and s.Dark then
		s.Orbit = Util.approach(s.Orbit, if row.Tier >= 5 then 0.75 else 0.4, 0.9, dt)
	else
		s.Orbit = Util.approach(s.Orbit, 0, 2.4, dt)
	end
	crates(dt)
	local beast = s.Beast
	if beast then
		local k = s.Pop
		local leap = if s.Dark then 2.2 elseif row.Full then 1.2 else 5.5
		beast.Jump = if k < 0.5 then math.sin(k / 0.5 * math.pi) * leap else math.abs(math.sin((k - 0.5) * 6)) * 0.6 * math.max(0, 1 - (k - 0.5))
		local turn = if not s.Dark and k < 0.5 and not row.Full then (1 - k / 0.5) * math.pi * 2 else 0
		beast:pose(if row.Star and StarCrate.on() then away else Stage.At * CFrame.Angles(0, (if s.Dark then -0.5 else -0.5 * math.clamp((k - FACE) / 0.4, 0, 1)) + turn, 0), 0, 0, 0, dt)
	end
	local first = s.Rows[1]
	SideCrates.step(dt, s.Clock, s.T, s.Index > 1 or (first.Full and s.T >= Script.opened(first.Beats)), Stage.At * CFrame.Angles(0, math.sin(s.Clock * 0.5) * 0.1 + s.Orbit, 0), s.Wide)
	for _, extra in s.Extras do
		extra.T += dt
		local k = math.clamp(extra.T / 0.45, 0, 1)
		local at = extra.From:Lerp(Stage.At * extra.Side, k) + Vector3.new(0, math.sin(k * math.pi) * 6, 0)
		extra.Beast:pose(CFrame.new(at) * CFrame.Angles(0, extra.Side.X * 0.035, 0), 0, 0, 0, dt)
	end
	local flown = row.Star and StarCrate.on()
	SideCrates.hush(flown)
	if not flown then
		shot(dt)
		owner(dt)
	end
	if s.Starred then
		StarCrate.step(dt)
	end
	Stage.step(dt, middle())
	Crate.Beat = os.clock()
end

function Crate.busy(): boolean
	return Crate.On and show ~= nil and os.clock() - Crate.Beat < REST
end

function Crate.opened(): boolean
	return show ~= nil and show.Open >= 0
end

function Crate.bail()
	local s = show
	if s and not s.Finished then
		s.Finished = true
		Crate.On = false
		ContextActionService:UnbindAction("CrateSkip")
		Reveal.hide()
		Audio.muffle(0, 0.3)
		s.Done()
	end
end

function Crate.clear()
	local s = show
	show = nil
	Crate.On = false
	ContextActionService:UnbindAction("CrateSkip")
	Reveal.hide()
	Stage.hide()
	StarCrate.clear()
	SideCrates.clear()
	outline(nil)
	Audio.muffle(0, 0.4)
	Fx.Floor = 0
	Pen.Quiet = false
	local home = Layout.crate(Pen.mine() or 1)
	local spots: { number } = {}
	if s then
		for _, box in s.Boxes do
			Models.give(box.Kind, box.Body)
			Models.give(box.Kind .. "_Lid", box.Lid)
		end
		for _, extra in s.Extras do
			extra.Beast:free()
		end
		if s.Beast then
			s.Beast:free()
		end
		if me.Character then
			Avatar.rest(me.Character, home * CFrame.new(-5.5, UPRIGHT, -9) * CFrame.Angles(0, math.pi + 0.5, 0))
			Avatar.free(me.Character)
		end
		for _, row in s.Rows do
			if Pen.Hide[row.Pet.Id] then
				table.insert(spots, row.Pet.Id)
			end
		end
		for _, side in s.Sides do
			if Pen.Hide[side.Pet.Id] then
				table.insert(spots, side.Pet.Id)
			end
		end
	end
	if next(Pen.Hide) then
		table.clear(Pen.Hide)
		Pen.refresh()
	end
	if #spots > 0 then
		Pen.stage(home.Position)
		local _, yaw = (home * CFrame.Angles(0, -0.5, 0)):ToOrientation()
		for index, id in spots do
			local side = (index - (#spots + 1) / 2) * 7
			Pen.from(id, (home * CFrame.new(side, 0, math.abs(side) * 0.3)).Position, yaw)
		end
		Pen.stage(nil)
	end
end

return Crate
