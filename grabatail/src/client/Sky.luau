--!strict
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)

local Sky = { World = 0 }
local air = Lighting:WaitForChild("Air") :: Atmosphere
local tone = Lighting:WaitForChild("Tone") :: ColorCorrectionEffect

function Sky.set(index: number, time: number)
	if Sky.World == index then
		return
	end
	Sky.World = index
	local s = Worlds.List[index].Sky
	local light = { ClockTime = s.Clock, Ambient = Util.hex(s.Ambient), OutdoorAmbient = Util.hex(s.Outdoor), Brightness = s.Bright }
	local fog = { Density = s.Density, Color = Util.hex(s.Haze), Decay = Util.hex(s.Decay), Glare = s.Glare }
	local grade = { TintColor = Util.hex(s.Tint), Saturation = s.Sat }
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
	if s.Clock < Lighting.ClockTime - 12 then
		light.ClockTime = 24
	end
	TweenService:Create(Lighting, info, light):Play()
	TweenService:Create(air, info, fog):Play()
	TweenService:Create(tone, info, grade):Play()
end

return Sky
