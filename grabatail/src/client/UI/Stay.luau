--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Config = require(Shared.Config)
local Grip = require(Shared.Grip)
local Util = require(Shared.Util)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Stay = {}
local me = Players.LocalPlayer
local WIDE = 1400

local function line(name: string, y: number, high: number, size: number, text: string, color: Color3): (Frame, TextLabel)
	local box = Kit.group(name, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, y), WIDE, high, "Hud", Kit.Hand)
	box.ZIndex = 60
	box.Visible = false
	return box, Kit.text(box, { Text = text, Size = size, Color = color, Box = UDim2.fromScale(1, 1), Z = 6 })
end

local top = line("Stay", 0.15, 120, 92, "PLEASE DON'T LEAVE!", Theme.White)
local low, why = line("StayWhy", 0.86, 80, 58, "", Theme.Paint.Lime.Top)

local function reason(): string
	local profile = Store.Profile
	local pets = if profile then Catch.total(profile.Pets) else 0
	if pets <= 0 then
		return "Your next pet is waiting on the road!"
	end
	local night = me:GetAttribute("Night") == true
	local span, rate = if night then Config.Pen.Night else Config.Pen.Away, if night then Config.Pen.NightRate else Config.Pen.AwayRate
	local coins = math.floor(pets * (if me:GetAttribute("Coins") then 2 else 1) * Grip.share(profile.Max, profile.Best) * rate * span)
	return "Your pets earn " .. Util.short(coins) .. " coins in " .. span // 3600 .. " hours while you are offline!"
end

function Stay.show(on: boolean)
	if on then
		why.Text = reason()
		Kit.pop(top, 0.8, 0.24)
		Kit.pop(low, 0.8, 0.24)
	end
	top.Visible, low.Visible = on, on
end

function Stay.start()
	GuiService.MenuOpened:Connect(function()
		Stay.show(Store.Profile ~= nil and me:GetAttribute("Loaded") == 1)
	end)
	GuiService.MenuClosed:Connect(function()
		Stay.show(false)
	end)
end

return Stay
