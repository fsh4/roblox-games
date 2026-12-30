--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Intro = require(Shared.Intro)
local Road = require(Shared.Road)
local Sim = require(Shared.Sim)
local Store = require(script.Parent.Store)
local Hud = require(script.Parent.UI.Hud)
local Kit = require(script.Parent.UI.Kit)
local Menu = require(script.Parent.UI.Menu)
local Toast = require(script.Parent.UI.Toast)

local Unlocks = {}
local AGAIN, NEAR, FAR, WAIT = 3, 20, 170, 0.8
local TILES: { [string]: string } = { Sell = "SELL", Gift = "Gift", Book = "Index", Quests = "Quests" }
local MEET: { [string]: { Text: string, Time: number } } = {
	Cube = { Text = "Ride into the <y>Curiosity Block</y>!", Time = 2.6 },
	Nap = { Text = "A <p>sleeping animal</p>! Leap on it and it comes <g>home</g>", Time = 3 },
	Chase = { Text = "This one <p>chases</p> you! Leap onto its <g>tail</g>", Time = 2.6 },
	Buck = { Text = "It wants to <p>throw you off</p>! Steer where the arrow points", Time = 2.6 },
}
local known: { [string]: boolean }? = nil
local met: { [string]: boolean } = {}

local function on(key: string): boolean
	return Intro.on(Store.Profile, key)
end

function Unlocks.start()
	if known then
		return
	end
	local list = {}
	for _, step in Intro.Steps do
		list[step.Key] = on(step.Key)
	end
	known = list
end

local function fresh(place: string): { string }
	Unlocks.start()
	local list, names = known :: { [string]: boolean }, {}
	for _, step in Intro.Steps do
		local name = (step :: any)[place]
		if name and not list[step.Key] and on(step.Key) then
			list[step.Key] = true
			table.insert(names, name)
			local tile = if place == "Lobby" and TILES[step.Key] then Menu.find(TILES[step.Key]) else nil
			if tile then
				Kit.pop(tile, 0.5, 0.5)
			end
		end
	end
	return names
end

local function join(names: { string }): string
	return if #names < 2 then names[1] or "" else table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names]
end

function Unlocks.home()
	local names = fresh("Lobby")
	if #names > 0 then
		task.delay(WAIT, function()
			while Toast.up() do
				task.wait(0.1)
			end
			Toast.say("New: " .. join(names) .. "!")
		end)
	end
end

function Unlocks.ride()
	local names = fresh("Road")
	if #names > 0 then
		Hud.hint("New on the road: <g>" .. join(names) .. "</g>", 4, true)
	end
end

function Unlocks.meet(key: string)
	local profile = Store.Profile
	if met[key] then
		return
	end
	met[key] = true
	if profile.Open or profile.Runs >= Intro.from(key) + AGAIN then
		return
	end
	Hud.hint(MEET[key].Text, MEET[key].Time)
end

function Unlocks.step(self: Sim.Sim, road: Road.Road)
	if self.Phase ~= "Drag" or Store.Profile.Open then
		return
	end
	if not met.Nap and self:open("Nap") then
		for _, mount in self.Herd do
			if mount.Nap and mount.Wait == 0 and mount.S - self.S < FAR then
				Unlocks.meet("Nap")
			end
		end
	end
	if not met.Cube and self:open("Cube") then
		for index = math.max(0, (self.S + NEAR) // Road.Length), math.max(0, (self.S + FAR) // Road.Length) do
			for _, item in road:items(index) do
				if item.Kind == "Cube" and item.S > self.S + NEAR and item.S < self.S + FAR and not self.Taken[item.Key] then
					Unlocks.meet("Cube")
				end
			end
		end
	end
end

return Unlocks
