--!strict
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Assets = require(script.Parent.Assets)
local Moods = require(script.Parent.Skies.Moods)

type Goals = { { Item: Instance, Values: { [string]: any } } }

local Sky = { World = 0 }
local air = Lighting:WaitForChild("Air") :: Atmosphere
local tone = Lighting:WaitForChild("Tone") :: ColorCorrectionEffect
local dome = Lighting:WaitForChild("Dome") :: Sky
local mood: Moods.Mood?
local tweens: { Tween } = {}
local turn = 0
local waiting = false

local function hang()
	waiting = false
	local images = Assets.Images :: { [string]: string }
	local faces = if mood then mood.Faces else nil
	if faces then
		for key, name in faces do
			(dome :: any)[key] = images[name]
		end
		return
	end
	local name = "Sky" .. Worlds.List[Sky.World].Name
	local side = images[name]
	if side then
		dome.SkyboxLf, dome.SkyboxRt, dome.SkyboxBk = side, side, side
		dome.SkyboxFt = images[name .. "Sun"] or side
		dome.SkyboxUp = images[name .. "Up"]
		dome.SkyboxDn = images[name .. "Dn"]
	end
end

local function mixed(values: { [string]: any }, over: { [string]: any }?): { [string]: any }
	local live = mood
	if live and over then
		for key, goal in over do
			local from = values[key]
			values[key] = if typeof(goal) == "Color3" then from:Lerp(goal, live.Mix) else from + (goal - from) * live.Mix
		end
	end
	return values
end

local function goals(): Goals
	local s = Worlds.List[Sky.World].Sky
	local light = { ClockTime = s.Clock, Ambient = Util.hex(s.Ambient), OutdoorAmbient = Util.hex(s.Outdoor), Brightness = s.Bright, ExposureCompensation = s.Expo }
	local fog = { Density = s.Density, Color = Util.hex(s.Haze), Decay = Util.hex(s.Haze) }
	local grade = { TintColor = Util.hex(s.Tint), Saturation = s.Sat }
	return {
		{ Item = Lighting, Values = mixed(light, if mood then mood.Light else nil) },
		{ Item = air, Values = mixed(fog, if mood then mood.Fog else nil) },
		{ Item = tone, Values = mixed(grade, if mood then mood.Grade else nil) },
	}
end

local function still()
	turn += 1
	for _, tween in tweens do
		tween:Cancel()
	end
	table.clear(tweens)
end

local function land()
	still()
	hang()
	for _, row in goals() do
		for key, value in row.Values do
			(row.Item :: any)[key] = value
		end
	end
end

local function move(time: number)
	if time <= 0 then
		land()
		return
	end
	still()
	local mine = turn
	waiting = true
	task.delay(time * 0.5, function()
		if turn == mine then
			hang()
		end
	end)
	local info = TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	for _, row in goals() do
		local tween = TweenService:Create(row.Item, info, row.Values)
		table.insert(tweens, tween)
		tween:Play()
	end
	task.delay(time + 0.1, function()
		if turn == mine then
			table.clear(tweens)
		end
	end)
end

function Sky.set(index: number, time: number)
	if Sky.World ~= index then
		Sky.World = index
		move(time)
	end
end

function Sky.mood(next: Moods.Mood?, time: number)
	if mood ~= next then
		mood = next
		move(time)
	end
end

function Sky.settle()
	if waiting or #tweens > 0 then
		land()
	end
end

return Sky
