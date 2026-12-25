--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Config = require(Shared.Config)
local Grip = require(Shared.Grip)
local Faults = require(script.Parent.Faults)
local Sane = require(script.Parent.Sane)

export type Track = { Start: number, At: number, S: number, Far: number, FarAt: number, Reach: number, Gate: number?, High: number, HighAt: number, Hands: number, HandsAt: number, Told: { [string]: boolean } }

local Fair = {}
local rule = Config.Fair

function Fair.reach(start: number, max: number): number
	local s = math.max(start, 0)
	while s < 1e6 and Grip.need(s + 250) <= max * rule.Strength do
		s += 250
	end
	return math.max(s, start + rule.Least)
end

function Fair.new(start: number, max: number, gate: number?): Track
	local now = os.clock()
	return { Start = start, At = now, S = start, Far = start + rule.Slack, FarAt = now, Reach = Fair.reach(start, max), Gate = gate, High = 0, HighAt = now, Hands = 1, HandsAt = now, Told = {} }
end

function Fair.limit(track: Track): number
	local now = os.clock()
	track.Far = math.max(track.S, math.min(track.Far + (now - track.FarAt) * rule.Speed, track.S + rule.Leash))
	track.FarAt = now
	return math.min(track.Far, track.Reach, if track.Gate then track.Gate - 1 else math.huge)
end

function Fair.move(track: Track, s: any): number?
	if not Sane.finite(s) or s < track.S - rule.Back then
		return nil
	end
	track.S = math.clamp(s, track.Start - 60, Fair.limit(track))
	return track.S
end

function Fair.refuse(track: Track, why: string): boolean
	if not track.Told[why] then
		track.Told[why] = true
		Faults.add("Refused " .. why)
	end
	return false
end

function Fair.grab(track: Track, k: number, s: any, how: any, given: number?): boolean
	local now = os.clock()
	if how ~= "Land" and how ~= "Scramble" then
		return Fair.refuse(track, "how")
	elseif now - track.At < rule.First then
		return Fair.refuse(track, "early")
	elseif not Sane.finite(s) or s > Fair.limit(track) + rule.Over or s < track.S - rule.Back then
		return Fair.refuse(track, "place")
	elseif given then
		if s < given - rule.Near then
			return Fair.refuse(track, "guest")
		end
	elseif k < track.High - rule.Behind or k > track.High + rule.Ahead + (now - track.HighAt) * rule.Pace then
		return Fair.refuse(track, "animal")
	end
	track.Hands = math.min(rule.Hands, track.Hands + (now - track.HandsAt) / rule.Gap)
	track.HandsAt = now
	if track.Hands < 1 then
		return Fair.refuse(track, "speed")
	end
	track.Hands -= 1
	if not given then
		track.High = math.max(track.High, k)
		track.HighAt = now
	end
	Fair.move(track, s)
	return true
end

local LOOKS = #Animals.Variants
local KINDS = #Animals.List
local LOW = { 0, -60, -40, 1, 1, 1, 0, -60, -40, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
local HIGH = { 0, 60, 160, 6, KINDS, LOOKS, 0, 60, 160, 1, 1, 24, 0, 0, 0, 100, 0, 5 }
local WHOLE = { [4] = true, [5] = true, [6] = true, [10] = true, [12] = true, [16] = true, [18] = true }
local CARGO = { 13, 14, 15, 17 }

function Fair.packet(data: any): { number }?
	local clean = table.create(18, 0)
	for index = 1, 18 do
		local value = if index > 12 then data[index] or 0 else data[index]
		if not Sane.finite(value) then
			return nil
		end
		value = if WHOLE[index] then math.floor(value) else value
		clean[index] = if HIGH[index] > LOW[index] then math.clamp(value, LOW[index], HIGH[index]) else value
	end
	for _, index in CARGO do
		local code = math.floor(clean[index])
		local kind, look = code // Config.Cart.Code, code % Config.Cart.Code
		clean[index] = if kind >= 1 and kind <= KINDS and look >= 1 and look <= LOOKS then code else 0
	end
	return clean
end

return Fair
