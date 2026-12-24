--!strict
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Net = require(script.Parent.Net)
local Films = require(script.Parent.Scenes.Films)
local Store = require(script.Parent.Store)

local Cutscene = {}
local TWICE = 2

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

return Cutscene
