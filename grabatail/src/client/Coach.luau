--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared.Sim)
local Swing = require(Shared.Swing)
local Input = require(script.Parent.Input)
local Hud = require(script.Parent.UI.Hud)
local Pointer = require(script.Parent.UI.Pointer)

local Coach = {}
local AIMS, FALLS, STUCK = 3, 12, 2.6
local STEERED, STEER_MOST, HOME_MOST = 0.7, 4.5, 8
local TAP, THUMB, KEYS = UDim2.fromScale(0.61, 0.7), UDim2.fromScale(0.2, 0.76), UDim2.fromScale(0.5, 0.74)

local steered, steering, homing, stuck, reading = 0, 0, 0, 0, 0
local READ = 3.2

function Coach.reset()
	steered, steering, homing, stuck, reading = 0, 0, 0, 0, 0
	Pointer.set(nil)
end

local function leap(): Pointer.Aim
	if Input.Kind == "Touch" then
		return { Item = Hud.LeapButton }
	end
	return { Keys = { if Input.Kind == "Pad" then "A" else "Space" }, At = KEYS }
end

local function steer(): Pointer.Aim?
	if Input.Kind == "Touch" then
		return { At = THUMB, Slide = true }
	elseif Input.Kind == "Key" then
		return { Keys = { "A", "D" }, At = KEYS }
	end
	return nil
end

function Coach.step(self: Sim.Sim, lesson: number, runs: number, dt: number)
	if self.Phase == "Aim" and runs < AIMS then
		if Input.Kind == "Pad" then
			Pointer.set({ Keys = { "A" }, At = KEYS }, "Aim")
		else
			Pointer.set({ At = TAP, Beat = math.abs(self.Swing) < Swing.Perfect }, "Aim")
		end
		return
	elseif self.Phase == "Tumble" and self.Lock and not self.Due and runs < FALLS then
		Pointer.set(leap(), "Catch")
		return
	elseif runs > 1 or self.Phase == "Over" or self.Phase == "Tumble" then
		Pointer.set(nil)
		return
	end
	if lesson == 1 and self.Phase == "Drag" and steered < STEERED and steering < STEER_MOST then
		steering += dt
		steered += math.abs(Input.Steer) * dt
		Pointer.set(steer(), "Steer")
		return
	elseif lesson == 2 and self.Phase == "Drag" then
		Pointer.set(leap(), "Leap")
		return
	end
	stuck = if self.Phase == "Drag" and self.Lock and self.Cool == 0 then stuck + dt else 0
	if lesson == 4 and runs == 0 and reading < READ and self.Phase == "Drag" then
		reading += dt
		Pointer.set({ Item = Hud.GripBar }, "Grip")
	elseif lesson >= 5 and homing < HOME_MOST and self.Phase == "Drag" then
		homing += dt
		Pointer.set({ Item = Hud.HomeButton }, "Home")
	elseif lesson >= 3 and stuck > STUCK then
		Pointer.set(leap(), "Again")
	else
		Pointer.set(nil)
	end
end

return Coach
