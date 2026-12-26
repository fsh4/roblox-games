--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Curio = require(Shared.Curio)
local Road = require(Shared.Road)
local Sim = require(Shared.Sim)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Aura = require(script.Parent.Aura)
local Audio = require(script.Parent.Sound)
local Beast = require(script.Parent.Beast)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Net = require(script.Parent.Net)
local RoadView = require(script.Parent.RoadView)
local Spray = require(script.Parent.Spray)
local Hud = require(script.Parent.UI.Hud)
local Reel = require(script.Parent.UI.Reel)

local Curios = {}
Curios.Swap = nil :: ((Sim.Mount, Beast.Beast) -> ())?

type Wait = { Key: number, K: number, T: number, Kind: string }
type Growth = { Mount: Sim.Mount, From: number, T: number, Beat: number, Color: string, Size: number, Name: string, Rank: number }

local RAINBOW = { "ff4d5e", "ff9a2e", "ffe03a", "5ee04a", "38c8ff", "6f7bff", "d768ff" }
local BEAT, BEATS, PATIENCE = 0.18, 4, 4.5
local wait: Wait? = nil
local growth: Growth? = nil
local combo = 0

function Curios.take(self: Sim.Sim, item: Road.Item, mount: Sim.Mount, road: Road.Road)
	RoadView.take(item.Key)
	local spot = road:point(item.S, item.U, 4)
	Audio.play("Cube")
	Spray.burst({ At = spot, Count = 26, Size = 1.5, Up = 30, Out = 17, Wide = 3, Push = Vector3.new(0, 0, -self.VS * 0.75), Colors = RAINBOW, Floor = 0, Life = 1.2 })
	Fx.burst("Star", spot, 16, "fff27a")
	Flair.wave(road:frame(item.S, item.U, 0.3), "ffffff", 26, 0.4)
	Fx.shake(0.25)
	local kind = if item.Name == "CubeSize" then "Size" else "Skin"
	wait = { Key = item.Key, K = mount.K, T = 0, Kind = kind }
	Hud.push(Reel.Room)
	local luck = Curio.luck(self.Luck.Boost, self.Glove.Luck)
	Reel.spin(kind, mount.Name, mount.Variant, Curio.odds(kind, Worlds.at(item.S), luck), luck)
	Net.send("Cube", item.Key, mount.K)
end

local function rank(kind: string, value: number): number
	for index, row in Curio.Rows[kind] do
		if row.Value == value then
			return if kind == "Size" then index else math.max(1, index - 1)
		end
	end
	return 1
end

local CHEERS = { "Lucky", "Perfect", "Jackpot", "Glory" }

local function reveal(self: Sim.Sim, road: Road.Road, kind: string, value: number, size: number, variant: number, k: number, same: boolean, herd: { [Sim.Mount]: Beast.Beast })
	local before = self.Coins
	local mount = self:grow(k, size, variant, same)
	local name, color = Curio.name(kind, value)
	local level = rank(kind, value)
	Audio.play(CHEERS[math.min(level, 4)], 1)
	if level >= 3 then
		Audio.play("Harp", 1)
	end
	Hud.word(name .. "!", color, 6, 1.5)
	if mount and mount == self.Mount then
		Hud.held(mount)
	end
	if not mount then
		return
	end
	local beast = herd[mount]
	if same then
		local equal = value == (if kind == "Size" then mount.Size else mount.Variant)
		Hud.word((if equal then "Already " .. name else "Yours is better") .. "! +" .. Util.short(self.Coins - before), "ffcf2e", 6, 1.5)
		Fx.burst("Coin", road:point(mount.S, mount.U, mount.Tall), 30)
		return
	end
	if not beast then
		return
	end
	if kind == "Skin" then
		local made = Beast.new(mount.Name, variant, beast.Folder.Parent :: Instance, beast.Scale)
		if Curios.Swap then
			Curios.Swap(mount, made)
		end
		Aura.burst(variant, road:point(mount.S, mount.U, mount.Tall * 0.6), 0, math.min(mount.Scale, 1.6))
		Audio.play("Grow", 1.2, 0.6)
		Flair.wave(road:frame(mount.S, mount.U, 0.3), color, 46, 0.6)
		Spray.burst({ At = road:point(mount.S, mount.U, 3), Count = 24, Size = 1.2, Up = 34, Out = 18, Wide = 4, Push = Vector3.new(0, 0, -mount.V * 0.9), Colors = { color, "ffffff", color }, Floor = 0, Life = 1.2 })
		Fx.shake(0.5)
		Audio.cry(mount.Name, 1.2, 1)
		return
	end
	Audio.play("Grow", 1.06 - 0.06 * size, 1)
	growth = { Mount = mount, From = beast.Scale, T = 0, Beat = -1, Color = color, Size = size, Name = name, Rank = level }
end

function Curios.start(now: () -> (Sim.Sim?, Road.Road, { [Sim.Mount]: Beast.Beast }))
	Net.on("Cube", function(key: number, k: number, kind: string, value: number, size: number, variant: number, same: boolean)
		local mine = wait
		local self, road, herd = now()
		if not self then
			return
		end
		if mine and mine.Key == key and Reel.busy() then
			wait = nil
			Reel.answer(value, function()
				local live = now()
				if live == self then
					reveal(self, road, kind, value, size, variant, k, same, herd)
				end
			end)
		else
			self:grow(k, size, variant, same)
		end
	end)
end

function Curios.clear()
	wait, growth, combo = nil, nil, 0
	Reel.hide()
	Hud.push(0)
end

function Curios.smash(self: Sim.Sim): boolean
	local mount = self.Mount
	if not self.Rush and not (mount and mount.Size >= Curio.Smash) then
		combo = 0
		return false
	end
	combo += 1
	Audio.chain(combo % 14 + 1)
	return true
end

function Curios.step(self: Sim.Sim, road: Road.Road, herd: { [Sim.Mount]: Beast.Beast }, dt: number)
	local busy = Reel.busy()
	Reel.step(dt)
	if busy and not Reel.busy() then
		Hud.push(0)
	end
	local mine = wait
	if mine then
		mine.T += dt
		if mine.T > PATIENCE then
			wait = nil
			Reel.hide()
			Hud.push(0)
			self:pay(Curio.Same, "Cube")
		end
	end
	local g = growth
	if g then
		g.T += dt
		local mount = g.Mount
		local beast = herd[mount]
		if not beast then
			growth = nil
			return
		end
		local beat = math.floor(g.T / BEAT)
		if beat ~= g.Beat and beat < BEATS then
			g.Beat = beat
			Flair.wave(road:frame(mount.S, mount.U, 0.3), if beat % 2 == 0 then g.Color else "ffffff", 22 + beat * 9 + g.Size * 4, 0.42)
			Fx.burst("Dust", road:point(mount.S, mount.U, 1), 8)
			Fx.shake(0.18 + beat * 0.08)
		end
		local part = math.clamp(g.T / BEAT, 0, BEATS)
		local whole = math.floor(part)
		local into = part - whole
		local ease = math.min(1, into * 2.6)
		ease = ease * ease * (3 - 2 * ease)
		local done = g.T >= BEAT * BEATS
		local k = if done then 1 else (whole + ease) / BEATS
		local swell = if done then math.sin(math.min((g.T - BEAT * BEATS) / 0.34, 1) * math.pi) * 0.13 else math.sin(into * math.pi) * 0.1
		beast:resize((g.From + (mount.Goal - g.From) * k) * (1 + swell), true)
		if done and g.Beat < BEATS then
			g.Beat = BEATS
			local top = road:point(mount.S, mount.U, mount.Tall + 1)
			Fx.shake(0.55 + g.Rank * 0.22)
			Fx.burst("Confetti", top, 18 + g.Rank * 14)
			Fx.burst("Star", top, 12 + g.Rank * 8, g.Color)
			Flair.wave(road:frame(mount.S, mount.U, 0.35), g.Color, 50 + g.Rank * 14, 0.7)
			Spray.burst({ At = road:point(mount.S, mount.U, 1), Count = 14 + g.Rank * 8, Size = 1.3, Up = 30, Out = 24, Wide = 5, Push = Vector3.new(0, 0, -mount.V * 0.9), Colors = { g.Color, "ffffff", g.Color, "ffe27a" }, Floor = 0, Life = 1.3 })
			Audio.play("Stomp", 1, 0.8)
			Audio.cry(mount.Name, 1.35, mount.Goal ^ -0.35)
			if g.Rank >= 3 then
				Fx.burst("Shock", road:point(mount.S, mount.U, 0.4), 1, g.Color)
			end
		end
		if g.T > BEAT * BEATS + 0.36 then
			beast:resize(mount.Goal)
			growth = nil
		end
	end
end

return Curios
