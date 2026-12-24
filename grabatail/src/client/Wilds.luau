--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Rarity = require(Shared.Rarity)
local Road = require(Shared.Road)
local Sim = require(Shared.Sim)
local Tricks = require(Shared.Tricks)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Audio = require(script.Parent.Sound)
local Fx = require(script.Parent.Fx)
local Net = require(script.Parent.Net)
local Cue = require(script.Parent.UI.Cue)
local Events = require(script.Parent.UI.Events)
local Hud = require(script.Parent.UI.Hud)
local Toast = require(script.Parent.UI.Toast)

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

type Rock = { Ball: Part, Trail: Trail, From: Vector3, To: Vector3, T: number, Span: number }
local rocks: { Rock } = {}
local wait = 0

local function meteor(): Rock
	local ball = solid(Enum.PartType.Ball, Vector3.one * 7, "ffd9ff", 0)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(0, 3.2, 0), Vector3.new(0, -3.2, 0)
	a.Parent, b.Parent = ball, ball
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Lifetime = 0.7
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(Util.hex("ffe9ff"), Util.hex("8a5bff"))
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Enabled = false
	trail.Parent = ball
	return { Ball = ball, Trail = trail, From = Vector3.zero, To = Vector3.zero, T = 1, Span = 1 }
end

local function shower(on: boolean, road: Road.Road, s: number, dt: number)
	wait -= dt
	if on and wait <= 0 then
		wait = 0.22 + math.random() * 0.4
		if #rocks < 7 then
			table.insert(rocks, meteor())
		end
		for _, rock in rocks do
			if rock.T >= 1 then
				local side = if math.random() < 0.5 then -1 else 1
				rock.To = road:point(s + math.random(150, 420), side * math.random(46, 130), 0)
				rock.From = rock.To + Vector3.new(math.random(60, 120), 190, -math.random(20, 90))
				rock.T, rock.Span = 0, 1.3 + math.random() * 0.6
				rock.Ball.CFrame = CFrame.new(rock.From)
				rock.Trail:Clear()
				rock.Trail.Enabled = true
				break
			end
		end
	end
	for _, rock in rocks do
		if rock.T < 1 then
			rock.T += dt / rock.Span
			if rock.T >= 1 then
				rock.Trail.Enabled = false
				rock.Ball.CFrame = away
				Fx.burst("Gust", rock.To + Vector3.new(0, 2, 0), 5, "b98cff")
				Fx.burst("Sky", rock.To + Vector3.new(0, 2, 0), 12, "e6d4ff")
				Audio.at("Boomer", rock.To, 260, 0.35, 1.5 + math.random() * 0.3)
			else
				rock.Ball.CFrame = CFrame.new(rock.From:Lerp(rock.To, rock.T))
			end
		end
	end
end

local KINDS = { Short = "Short tail: more coins, less grip", Long = "Long tail: easy to hold", Fan = "Fan tail: it slows down" }
local told: { [string]: number } = {}
local puff, zed, beat = 0, 0, 0

function Wilds.learn(mount: Sim.Mount)
	local trick = mount.Info.Trick
	local key = trick or mount.Info.Kind
	local text = if trick then Tricks[trick].Say else KINDS[mount.Info.Kind]
	if text and (told[key] or 0) < (if trick then 6 else 2) then
		told[key] = (told[key] or 0) + 1
		Hud.word(text, if trick then "9fe8ff" else "fff0c2", 1, 1.3)
	end
end

function Wilds.event(self: Sim.Sim, kind: string, a: any, b: any, here: Vector3): boolean
	if kind == "Buck" then
		Audio.play("Warn", 1.2)
		Audio.cry(a.Name, 1.1, 1.1)
		Fx.shake(0.4)
	elseif kind == "Rode" then
		Audio.play("Latch", 1.1)
		Audio.play("Perfect", 1.1, 0.7)
		Fx.burst("Star", here, 12)
		Hud.word("You held on!", "8dff3a", 2)
	elseif kind == "Thrown" then
		Audio.play("Swipe")
		Fx.shake(0.7)
		Hud.hurt()
		Hud.word("It shook you!", "ff6b5e", 2)
	elseif kind == "Dust" then
		Audio.play("Gale", 1.05, 0.7)
		Hud.word("Dust cloud! Faster!", Worlds.List[self.World].Dust, 2, 1.1)
	elseif kind == "Riddle" then
		if b then
			Audio.play("Power")
			Audio.play("Perfect", 1.15)
			Fx.burst("Confetti", here + Vector3.new(0, 5, 0), 40)
			Fx.burst("Star", here, 20)
			Hud.word("Correct!", "8dff3a", 3, 1.1)
		else
			Audio.play("No")
			Audio.play("Swipe")
			Fx.shake(0.5)
			Hud.hurt()
			Hud.word("Wrong gate!", "ff6b5e", 3, 1.1)
		end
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
	Cue.buck(if live then self.Buck else 0, self.BuckT, self.BuckHold)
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
		elseif other.Nap then
			sleep = road:point(other.S, other.U, 0)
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
	shower(live and self.Luck.Stampede == true and self.Luck.Wild == 4, road, self.S, dt)
	local first = math.floor(self.S / Road.Length)
	local found = false
	if live and Worlds.List[self.World].Name == "Myth" then
		for index = first, first + 2 do
			for _, item in road:items(index) do
				if item.Kind == "Riddle" and not self.Taken[item.Key] and item.S > self.S and item.S - self.S < 430 and not found then
					found = true
					Cue.ask(item.Key, item.Who :: number, item.Name :: string)
				end
			end
		end
	end
	if not found then
		Cue.ask(0, 1, "Left")
	end
end

function Wilds.clear()
	beam(1, nil, 0)
	beam(2, nil, 0)
	Cue.hide()
	for _, rock in rocks do
		rock.T = 1
		rock.Trail.Enabled = false
		rock.Ball.CFrame = away
	end
end

function Wilds.start()
	Net.on("Nap", function(nap: Sim.Nap)
		Wilds.Nap = nap
		local world = Worlds.List[nap.World]
		Toast.say(Animals.title(nap.Name, nap.Variant) .. " asleep: " .. world.Show .. "!")
		Audio.play("Bell", 0.9, 0.8)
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
			Toast.say(string.sub(by, 1, 14) .. " got the " .. Animals.title(nap.Name, nap.Variant) .. "!")
		end
		if Wilds.Gone then
			Wilds.Gone(id)
		end
	end)
	Events.add("Nap", "Cow:N", function(now)
		local nap = Wilds.Nap
		if not nap or nap.Till <= now then
			return nil
		end
		local far = if Wilds.Left then Wilds.Left() else nil
		local info = Animals.ByName[nap.Name]
		return {
			On = true, Calm = Events.Place == "Hub", Left = nap.Till - now, Text = if far then Util.comma(math.floor(far)) .. " m" else nil, Line = "Asleep in " .. Worlds.List[nap.World].Show,
			Color = if nap.Variant > 1 then Animals.Variants[nap.Variant].Color else Rarity.List[info.Rarity].Top, Icon = nap.Name .. ":" .. Animals.Variants[nap.Variant].Id, Sign = "Clock",
		}
	end, function()
		local nap = Wilds.Nap
		if nap and Wilds.Go then
			Wilds.Go(nap.World)
		end
	end)
	Net.send("Nap")
end
Wilds.Placed = nil :: ((Sim.Nap) -> ())?
Wilds.Gone = nil :: ((number) -> ())?

return Wilds
