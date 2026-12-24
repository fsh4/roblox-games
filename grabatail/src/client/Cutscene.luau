--!strict
local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Grip = require(Shared.Grip)
local Worlds = require(Shared.Worlds)
local Beast = require(script.Parent.Beast)
local Camera = require(script.Parent.Camera)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Guard = require(script.Parent.Guard)
local Input = require(script.Parent.Input)
local Mover = require(script.Parent.Mover)
local Pose = require(script.Parent.Pose)
local Audio = require(script.Parent.Sound)
local Spray = require(script.Parent.Spray)
local Kit = require(script.Parent.UI.Kit)
local Reveal = require(script.Parent.UI.Reveal)

export type Cast = { Name: string, Variant: number, Beast: Beast.Beast, Rope: any, Root: CFrame, Pose: Pose.Pose, Character: Model?, Color: Color3 }
export type Scene = { Length: number, Start: (Cast) -> any, Step: (any, number, number) -> (), Stop: (any) -> () }

local Cutscene = { On = false }
local CLUTTER = { "Word", "Hint", "NewTail", "Events", "Toast", "News" }
local AGAIN, FIRST = 240, 0.5
local scenes: { [string]: Scene } = {
	StarWhale = require(script.Parent.Scenes.StarWhale) :: any,
}
local scene: Scene?
local play: any
local finish: (() -> ())?
local clock, last = 0, -1e4

local drama = Instance.new("ColorCorrectionEffect")
drama.Name = "Drama"
drama.Enabled = false
drama.Parent = Lighting
Cutscene.Drama = drama

function Cutscene.has(name: string): boolean
	return scenes[name] ~= nil
end

function Cutscene.kind(name: string, variant: number, new: boolean, max: number, show: number, count: number, now: number): string?
	if not scenes[name] or show >= 4 then
		return nil
	end
	local special = Animals.Variants[variant].Odds > 0 and Animals.Variants[variant].Odds < 0.01
	local above = Grip.zone(max) < (Worlds.Index[Animals.ByName[name].World] or 1)
	if count == 0 and (new or ((special or above) and now - last >= AGAIN)) then
		return "Full"
	end
	return if show == 3 then nil else "Short"
end

local function prompt(): string
	return if Input.Kind == "Touch" then "Tap to skip" elseif Input.Kind == "Pad" then "Press A to skip" else "Press SPACE to skip"
end

function Cutscene.stop()
	local now, state, done = scene, play, finish
	if not Cutscene.On or not now then
		return
	end
	Cutscene.On = false
	scene, play, finish = nil, nil, nil
	ContextActionService:UnbindAction("SceneSkip")
	Reveal.Skip = nil
	drama.Enabled = false
	Kit.unpark()
	Guard.run("SceneStop", now.Stop, state)
	Spray.clear()
	Reveal.hide()
	Audio.muffle(0, 0.4)
	if clock < now.Length then
		Camera.cut()
	end
	Mover.flush()
	if done then
		Guard.run("SceneDone", done)
	end
end

local function skip()
	if Cutscene.On and clock > FIRST then
		Cutscene.stop()
	end
end

function Cutscene.play(name: string, cast: Cast, done: () -> ()): boolean
	local found = scenes[name]
	if Cutscene.On or not found then
		return false
	end
	local ok, state = pcall(found.Start, cast)
	if not ok then
		Guard.note("Scene", state)
		return false
	end
	last = os.clock()
	Cutscene.On = true
	scene, play, finish, clock = found, state, done, 0
	drama.Brightness, drama.Contrast, drama.Saturation, drama.TintColor = 0, 0, 0, Color3.new(1, 1, 1)
	drama.Enabled = true
	for _, bed in { "Wind", "Gallop", "Slide", "Snore" } do
		Audio.loop(bed, 0)
	end
	Audio.calm(0.4)
	Audio.muffle(0.8, 0.25)
	Kit.park(CLUTTER)
	Reveal.Skip = skip
	Reveal.open()
	Reveal.bars(true)
	Reveal.wait(prompt())
	ContextActionService:BindActionAtPriority("SceneSkip", function(_, state_)
		if state_ == Enum.UserInputState.Begin then
			skip()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Space, Enum.KeyCode.ButtonA, Enum.KeyCode.E)
	return true
end

function Cutscene.step(dt: number)
	local now = scene
	if not Cutscene.On or not now then
		return
	end
	local h = math.min(dt, 0.1)
	clock += h
	if clock >= now.Length then
		Cutscene.stop()
		return
	end
	if not Guard.run("Scene", now.Step, play, clock, h) then
		Cutscene.stop()
		return
	end
	Fx.step(h)
	Flair.step(h)
	Spray.step(h)
	Mover.flush()
end

return Cutscene
