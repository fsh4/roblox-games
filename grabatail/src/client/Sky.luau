--!strict
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Assets = require(script.Parent.Assets)

local Sky = { World = 0 }
local air = Lighting:WaitForChild("Air") :: Atmosphere
local tone = Lighting:WaitForChild("Tone") :: ColorCorrectionEffect
local dome = Lighting:WaitForChild("Dome") :: Sky

local function hang(name: string)
	local side = Assets.Images["Sky" .. name]
	if side then
		dome.SkyboxLf, dome.SkyboxRt, dome.SkyboxBk = side, side, side
		dome.SkyboxFt = Assets.Images["Sky" .. name .. "Sun"] or side
		dome.SkyboxUp = Assets.Images["Sky" .. name .. "Up"]
		dome.SkyboxDn = Assets.Images["Sky" .. name .. "Dn"]
	end
end

function Sky.set(index: number, time: number)
	if Sky.World == index then
		return
	end
	Sky.World = index
	local s = Worlds.List[index].Sky
	local light = { ClockTime = s.Clock, Ambient = Util.hex(s.Ambient), OutdoorAmbient = Util.hex(s.Outdoor), Brightness = s.Bright, ExposureCompensation = s.Expo }
	local fog = { Density = s.Density, Color = Util.hex(s.Haze), Decay = Util.hex(s.Haze) }
	local grade = { TintColor = Util.hex(s.Tint), Saturation = s.Sat }
	task.delay(time * 0.5, function()
		if Sky.World == index then
			hang(Worlds.List[index].Name)
		end
	end)
	if time <= 0 then
		for key, value in light do
			(Lighting :: any)[key] = value
		end
		for key, value in fog do
			(air :: any)[key] = value
		end
		for key, value in grade do
			(tone :: any)[key] = value
		end
		return
	end
	local info = TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	TweenService:Create(Lighting, info, light):Play()
	TweenService:Create(air, info, fog):Play()
	TweenService:Create(tone, info, grade):Play()
end

return Sky
