--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Director = require(script.Parent.Director)
local GiantWhale = require(script.Parent.GiantWhale)

export type Mode = "Road" | "Quick" | "Long" | "Short"
export type Set = { Name: string, Variant: number, Low: CFrame, Character: Model?, From: CFrame, Fov: number, Mode: Mode }

local WHALE: { [Mode]: { { any } } } = {
	Road = { { "Grab", 0.72 }, { "Turn", 0.85 }, { "Rise", 0.75 }, { "Draw", 1.4 }, { "Wake", 0.9 }, { "Face", 1.2 }, { "Pass", 2.1 }, { "Leap", 2.1 }, { "Tail", 1.5 }, { "Plunge", 1 }, { "Back", 0.9 } },
	Quick = { { "Grab", 0.45 }, { "Leap", 1.5 }, { "Back", 0.7 } },
	Long = { { "Turn", 0.85 }, { "Rise", 0.75 }, { "Draw", 1.3 }, { "Wake", 0.85 }, { "Face", 1.2 }, { "Pass", 2.1 }, { "Leap", 2 }, { "Tail", 1.5 }, { "Plunge", 0.95 } },
	Short = { { "Turn", 0.7 }, { "Leap", 1.5 }, { "Plunge", 0.9 } },
}
local BACK = 200

local films: { [string]: Director.Film } = {}
for _, name in Config.Scenes do
	if name ~= "StarWhale" then
		films[name] = (require :: any)(script.Parent:WaitForChild(name))
	end
end

local Films = {}

function Films.has(name: string): boolean
	return name == "StarWhale" or films[name] ~= nil
end

function Films.of(name: string): Director.Film?
	return films[name]
end

function Films.length(name: string, mode: Mode): number
	local film = films[name]
	if film then
		return Director.length(film, mode)
	end
	local all = 0
	for _, row in WHALE[mode] do
		all += row[2]
	end
	return all
end

function Films.start(set: Set): any
	if set.Name == "StarWhale" then
		local back = if set.Mode == "Long" or set.Mode == "Short" then BACK else 0
		return GiantWhale.start({ Name = set.Name, Variant = set.Variant, Low = set.Low, At = set.Low * CFrame.new(0, GiantWhale.High, back), Character = set.Character, From = set.From, Fov = set.Fov, Shots = WHALE[set.Mode] :: any })
	end
	return Director.start({ Film = films[set.Name], Variant = set.Variant, Low = set.Low, Character = set.Character, From = set.From, Fov = set.Fov, Mode = set.Mode })
end

function Films.step(s: any, t: number, dt: number)
	if s.Film then
		Director.run(s, t, dt)
	else
		GiantWhale.step(s, t, dt)
	end
end

function Films.stop(s: any)
	if s.Film then
		Director.stop(s)
	else
		GiantWhale.stop(s)
	end
end

return Films
