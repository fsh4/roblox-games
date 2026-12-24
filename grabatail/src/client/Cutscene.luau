--!strict
local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Beast = require(script.Parent.Beast)
local Camera = require(script.Parent.Camera)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Guard = require(script.Parent.Guard)
local Mover = require(script.Parent.Mover)
local Net = require(script.Parent.Net)
local Pose = require(script.Parent.Pose)
local Films = require(script.Parent.Scenes.Films)
local Ride = require(script.Parent.Scenes.Ride)
local Audio = require(script.Parent.Sound)
local Spray = require(script.Parent.Spray)
local Store = require(script.Parent.Store)
local Kit = require(script.Parent.UI.Kit)
local Reveal = require(script.Parent.UI.Reveal)

export type Cast = { Name: string, Variant: number, Beast: Beast.Beast, Rope: any, Root: CFrame, Pose: Pose.Pose, Character: Model?, Color: Color3 }

local Cutscene = { On = false }
local CLUTTER = { "Riddle", "Word", "Hint", "NewTail", "Events", "Toast", "News" }
local TWICE, REST, AGAIN, HOLD = 2, 50, 90, 0.45
local play: any
local length = 0
local finish: (() -> ())?
local clock, last = 0, -1e4
local held: number? = nil

local drama = Instance.new("ColorCorrectionEffect")
drama.Name = "Drama"
drama.Enabled = false
drama.Parent = Lighting
Cutscene.Drama = drama

function Cutscene.has(name: string): boolean
	return Films.has(name)
end

local function seen(name: string): number
	local set = Store.Profile and Store.Profile.Set
	return (set and set.Scenes and set.Scenes[name]) or 0
end

function Cutscene.fresh(name: string, variant: number, new: boolean): boolean
	local odds = Animals.Variants[variant].Odds
	return seen(name) < TWICE or (new and odds > 0 and odds < 0.01)
end

function Cutscene.note(name: string)
	local set = Store.Profile and Store.Profile.Set
	if set then
		set.Scenes = set.Scenes or {}
		set.Scenes[name] = seen(name) + 1
		Net.send("Scene", name)
	end
end

function Cutscene.kind(name: string, variant: number, new: boolean, show: number, now: number): string?
	if not Films.has(name) or show >= 4 then
		return nil
	end
	if Cutscene.fresh(name, variant, new) and now - last >= REST then
		return "Road"
	end
	if show == 3 then
		return nil
	end
	return if now - last >= AGAIN then "Quick" else "Splash"
end

function Cutscene.stop()
	local state, done = play, finish
	if not Cutscene.On then
		return
	end
	Cutscene.On = false
	play, finish = nil, nil
	ContextActionService:UnbindAction("SceneSkip")
	Reveal.film(nil)
	held = nil
	drama.Enabled = false
	Kit.unpark()
	Guard.run("SceneStop", Ride.Stop, state)
	Spray.clear()
	Reveal.hide()
	Audio.muffle(0, 0.4)
	if clock < length then
		Camera.cut()
	end
	Mover.flush()
	if done then
		Guard.run("SceneDone", done)
	end
end

local function skip()
	if Cutscene.On then
		Cutscene.stop()
	end
end

function Cutscene.play(cast: Cast, mode: Films.Mode, done: () -> ()): boolean
	if Cutscene.On or not Films.has(cast.Name) then
		return false
	end
	local ok, state = pcall(Ride.Start, cast, mode)
	if not ok then
		Guard.note("Scene", state)
		return false
	end
	last = os.clock()
	if mode == "Road" then
		Cutscene.note(cast.Name)
	end
	Cutscene.On = true
	play, finish, clock, length = state, done, 0, Films.length(cast.Name, mode)
	drama.Brightness, drama.Contrast, drama.Saturation, drama.TintColor = 0, 0, 0, Color3.new(1, 1, 1)
	drama.Enabled = true
	for _, bed in { "Wind", "Gallop", "Slide", "Snore" } do
		Audio.loop(bed, 0)
	end
	Audio.calm(0.4)
	Audio.muffle(0.8, 0.25)
	Kit.park(CLUTTER)
	held = nil
	Reveal.film(skip)
	ContextActionService:BindActionAtPriority("SceneSkip", function(_, state_)
		held = if state_ == Enum.UserInputState.Begin then clock else nil
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.ButtonA, Enum.KeyCode.E)
	return true
end

function Cutscene.step(dt: number)
	if not Cutscene.On then
		return
	end
	local h = math.min(dt, 0.1)
	clock += h
	local from = held
	Reveal.fill(if from then (clock - from) / HOLD else 0)
	if clock >= length or (from and clock - from >= HOLD) then
		Cutscene.stop()
		return
	end
	if not Guard.run("Scene", Ride.Step, play, clock, h) then
		Cutscene.stop()
		return
	end
	Fx.step(h)
	Flair.step(h)
	Spray.step(h)
	Mover.flush()
end

return Cutscene
