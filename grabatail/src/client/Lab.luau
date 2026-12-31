--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Intro = require(Shared.Intro)
local Rules = require(Shared.Potions)
local Fx = require(script.Parent.Fx)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Signs = require(script.Parent.Signs)
local Store = require(script.Parent.Store)
local Theme = require(script.Parent.UI.Theme)

local Lab = {}
local FLASK, HUSH = 0.62, 110
local flask: MeshPart?
local line: TextLabel?
local clock, puff, turn = 0, 0, 0

function Lab.far(at: Vector3): number
	return ((Rules.Site.Position - at) * Vector3.new(1, 0, 1)).Magnitude
end

function Lab.on(): boolean
	return Intro.on(Store.Profile, "Potion")
end

function Lab.step(at: Vector3?, dt: number)
	local bottle, text = flask, line
	if not bottle or not text or not at or Lab.far(at) > HUSH then
		return
	end
	clock += dt
	puff -= dt
	local spot = Rules.Site * CFrame.new(0, 9.4 + math.sin(clock * 1.6) * 0.35, -2.5) * CFrame.Angles(0.12, clock * 0.9, 0)
	Mover.put(bottle, spot * Models.offset("PotionFlask", FLASK))
	if puff < 0 then
		puff = 0.7
		turn = turn % #Rules.List + 1
		Fx.burst("Glow", (Rules.Site * CFrame.new(math.random(-20, 20) / 10, 7, -2.5)).Position, 2, Rules.List[turn].Color)
	end
	local open = Lab.on()
	text.Text = if open then "Better looks" else "Rebirth " .. Rules.Births
	text.TextColor3 = if open then Theme.Cash else Theme.Gold
end

function Lab.start(parent: Folder)
	local body = Models.clone("PotionLab", 1)
	body.CFrame = Rules.Site * Models.offset("PotionLab", 1)
	body.CanCollide, body.CastShadow = false, true
	body.Parent = parent
	flask = Models.take("PotionFlask", parent, FLASK)
	local gui = Signs.bill(Rules.Site * Vector3.new(0, 18.4, -2), 11, 3.2, 130, parent, nil, 50)
	Signs.line(gui, 0, 0.56, Theme.White).Text = "Potion Lab"
	line = Signs.line(gui, 0.54, 0.44, Theme.Gold)
end

return Lab
