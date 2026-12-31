--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Buck = require(Shared.Buck)
local Road = require(Shared.Road)
local Sim = require(Shared.Sim)
local Tricks = require(Shared.Tricks)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Audio = require(script.Parent.Sound)
local Fx = require(script.Parent.Fx)
local Net = require(script.Parent.Net)
local Banner = require(script.Parent.UI.Banner)
local Cue = require(script.Parent.UI.Cue)
local Events = require(script.Parent.UI.Events)
local Hud = require(script.Parent.UI.Hud)
local Icons = require(script.Parent.UI.Icons)

local Wilds = {}
Wilds.Nap = nil :: Sim.Nap?
Wilds.Go = nil :: ((number) -> ())?
Wilds.Can = nil :: ((number) -> boolean)?
Wilds.Left = nil :: (() -> number?)?

local away = CFrame.new(0, -4000, 0)
local folder = Instance.new("Folder")
folder.Name = "Wilds"
folder.Parent = Workspace

local function solid(shape: Enum.PartType, size: Vector3, color: string, alpha: number): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Shape = shape
	part.Size = size
	part.Color = Util.hex(color)
	part.Material = Enum.Material.Neon
	part.Transparency = alpha
	part.CFrame = away
	part.Parent = folder
	return part
end

local beams = { solid(Enum.PartType.Cylinder, Vector3.new(170, 5, 5), "ffe27a", 0.72), solid(Enum.PartType.Cylinder, Vector3.new(170, 5, 5), "b98cff", 0.66) }

local function beam(index: number, at: Vector3?, beat: number)
	local part = beams[index]
	part.CFrame = if at then CFrame.new(at.X, 85, at.Z) * CFrame.Angles(0, 0, math.pi / 2) else away
	local wide = 4.6 + math.sin(beat * 4) * 0.7
	part.Size = Vector3.new(170, wide, wide)
end

local KINDS = { Short = "Short tail: more coins, less grip", Long = "Long tail: easy to hold", Fan = "Fan tail: it slows down" }
local told: { [string]: number } = {}
local puff, zed, beat = 0, 0, 0

function Wilds.learn(self: Sim.Sim, mount: Sim.Mount)
	local trick = if self:open("Trick") then mount.Info.Trick else nil
	local key = trick or mount.Info.Kind
	local text = if trick then Tricks[trick].Say else KINDS[mount.Info.Kind]
	if text and (told[key] or 0) < (if trick then 2 else 1) then
		told[key] = (told[key] or 0) + 1
		Hud.word(text, if trick then "9fe8ff" else "fff0c2", 1, 1.3)
	end
end

function Wilds.event(self: Sim.Sim, kind: string, a: any, b: any, here: Vector3): boolean
	if kind == "Buck" then
		Audio.play("Warn", 1.2)
		Audio.cry(a.Name, 1.1, 1.1)
		Fx.shake(0.4)
		Fx.burst("Star", here, 6)
	elseif kind == "Rode" then
		Audio.play("Latch", 1.1)
		Audio.play("Perfect", 1.1, 0.7)
		Fx.burst("Star", here, 12)
		Hud.word("You held on!", "8dff3a", 2)
	elseif kind == "Thrown" then
		Audio.play("Swipe")
		Audio.play("Bonk", 0.9)
		Fx.shake(1.1)
		Fx.burst("Star", here, 18)
		Hud.hurt()
		Hud.word(string.format("-%d%% grip!", b * 100), "ff5346", 5, 1.5)
	elseif kind == "Dust" then
		Audio.play("Gale", 1.05, 0.7)
		Hud.word("Dust cloud! Faster!", Worlds.List[self.World].Dust, 2, 1.1)
	elseif kind == "Rise" then
		Audio.play("Flames", 1.1)
		Audio.play("Power")
		Fx.shake(0.8)
		Fx.burst("Flame", here, 14, "ff8a2a")
		Fx.burst("Ember", here, 40)
		Hud.word("Up from the ash!", "ffb03a", 4, 1.4)
	elseif kind == "Skip" then
		Audio.play("Leap", 1.2)
		Fx.burst("Ring", here, 5)
	else
		return false
	end
	return true
end

function Wilds.step(self: Sim.Sim, road: Road.Road, dt: number)
	beat += dt
	local live = self.Phase ~= "Over"
	Cue.buck(if live then self.Buck else 0, self.BuckT, self.BuckHold, Buck.at(self.World).Time)
	local mount = self.Mount
	if self.Dust > 0 and live then
		puff -= dt
		if puff <= 0 then
			puff = 0.05
			local tone = Worlds.List[self.World].Dust
			Fx.burst("Smoke", road:point(self.S - 16 - math.random() * 8, math.random(-24, 24), 3), 2, tone)
			Fx.burst("Dust", road:point(self.S - 7, self.U + math.random(-14, 14), 1), 2, tone)
		end
	end
	if mount and live and self.Phase == "Drag" and mount.Info.Kind == "Fan" then
		zed -= dt
		if zed <= 0 then
			zed = 0.22
			Fx.burst("Ring", road:point(mount.S - mount.Rear, mount.U, mount.Y + 4), 1)
		end
	end
	local glow, sleep = nil :: Vector3?, nil :: Vector3?
	for _, other in self.Herd do
		if other.K == self.Luck.Meteor and other.K > 0 and other.S > self.S then
			glow = road:point(other.S, other.U, 0)
		elseif other.Nap or other.Doze then
			sleep = if other.Nap then road:point(other.S, other.U, 0) else sleep
			if other.Wait == 0 and other.S - self.S < 320 then
				zed -= dt
				if zed <= 0 then
					zed = 0.7
					Fx.burst("Sleep", road:point(other.S, other.U, other.Tall + 1), 1)
				end
			end
		end
	end
	beam(1, sleep, beat)
	beam(2, glow, beat)
end

function Wilds.clear()
	beam(1, nil, 0)
	beam(2, nil, 0)
	Cue.hide()
end

local function pet(nap: Sim.Nap): any
	return { Id = 0, Name = nap.Name, Variant = nap.Variant, Size = 1, Odds = 0 }
end

function Wilds.start()
	Net.on("Nap", function(nap: Sim.Nap)
		Wilds.Nap = nap
		local world = Worlds.List[nap.World]
		Banner.show({
			Line = "Asleep on the road!", Title = Animals.title(nap.Name, nap.Variant), Icon = Icons.animal(nap.Name, nap.Variant), Color = world.Color, Tag = world.Show,
			Foot = Util.comma(math.floor(nap.S / 100) * 100) .. " m", Pet = pet(nap), Sound = "Bell", Rank = 1e9, Key = "Nap",
		})
		if Wilds.Placed then
			Wilds.Placed(nap)
		end
	end)
	Net.on("NapEnd", function(id: number, by: string?)
		local nap = Wilds.Nap
		if not nap or nap.Id ~= id then
			return
		end
		Wilds.Nap = nil
		if by then
			local world = Worlds.List[nap.World]
			Banner.show({
				Line = string.sub(by, 1, 18) .. " woke it up and got", Title = Animals.title(nap.Name, nap.Variant), Icon = Icons.animal(nap.Name, nap.Variant), Color = world.Color, Tag = world.Show, Pet = pet(nap), Rank = 1e8, Key = "Nap",
			})
		end
		if Wilds.Gone then
			Wilds.Gone(id)
		end
	end)
	Events.add("Nap", "Sleep", function(now)
		local nap = Wilds.Nap
		if not nap or nap.Till <= now then
			return nil
		end
		local far = if Wilds.Left then Wilds.Left() else nil
		local world = Worlds.List[nap.World]
		return { On = true, Calm = Events.Place == "Hub", Left = nap.Till - now, Text = if far then Util.comma(math.floor(far)) .. " m" else nil, Color = world.Color, Icon = Icons.animal(nap.Name, nap.Variant) }
	end, function()
		local nap = Wilds.Nap
		if nap and Wilds.Go then
			Wilds.Go(nap.World)
		end
	end, "Sleep")
	Net.send("Nap")
end
Wilds.Placed = nil :: ((Sim.Nap) -> ())?
Wilds.Gone = nil :: ((number) -> ())?

return Wilds
