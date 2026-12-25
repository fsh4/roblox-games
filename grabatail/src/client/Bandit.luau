--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Road = require(Shared.Road)
local Sim = require(Shared.Sim)
local Thief = require(Shared.Thief)
local Util = require(Shared.Util)
local Audio = require(script.Parent.Sound)
local Beast = require(script.Parent.Beast)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Icons = require(script.Parent.UI.Icons)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Signs = require(script.Parent.Signs)
local Spray = require(script.Parent.Spray)
local Hud = require(script.Parent.UI.Hud)

local Bandit = {}

local SCALE, SACK = 1.3, 0.92
local folder = Instance.new("Folder")
folder.Name = "Bandit"
folder.Parent = Workspace

local beast: Beast.Beast? = nil
local sack: MeshPart? = nil
local coins: { [Thief.Drop]: MeshPart } = {}
local clock, jingle, bait = 0, 0, 0
local dig: { At: CFrame, T: number }? = nil

local away = Vector3.new(0, -4000, 0)
local mark = Signs.bill(away, 6, 9, 1000, Workspace, 34, 120)
mark.Name = "Thief"
mark.AlwaysOnTop = true
for index, icon in { "Coin", "Point" } do
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, index - 1)
	image.Position = UDim2.fromScale(0.5, index - 1)
	image.Size = if index == 1 then UDim2.fromScale(1, 6 / 9) else UDim2.fromScale(0.5, 3 / 9)
	if index == 1 then
		Icons.set(image, icon)
	else
		Icons.whole(image, icon)
		image.ImageColor3 = Util.hex("ffcf2e")
	end
	image.Parent = mark
end

local function hide()
	Mover.put(mark.Adornee :: BasePart, CFrame.new(away))
	if beast then
		beast:free()
		beast = nil
	end
	if sack then
		Models.give("LootSack", sack)
		sack = nil
	end
	dig = nil
end

function Bandit.clear()
	hide()
	for drop, part in coins do
		Models.give("Coin", part)
		coins[drop] = nil
	end
end

function Bandit.event(self: Sim.Sim, kind: string, a: any, b: any, road: Road.Road): boolean
	if kind == "Thief" then
		hide()
		beast = Beast.new(Thief.Name, 1, folder, SCALE);
		(beast :: Beast.Beast):face("Run")
		sack = Models.take("LootSack", folder, SACK)
		jingle = 0.4
		Audio.play("Sneak")
		Hud.word("Coin thief! Catch it!", "ffcf2e", 3, 1.6)
		Fx.burst("Dust", road:point(a.S, a.U, 1), 14)
	elseif kind == "Loot" then
		local at = road:point(a.S, a.U, 4)
		hide()
		Audio.play("Jackpot")
		Audio.play("Coins", 1.05)
		Audio.play("Smash", 1.1, 0.7)
		Spray.burst({ At = at, Count = 40, Size = 1.25, Up = 38, Out = 20, Wide = 3, Push = Vector3.new(0, 0, -self.VS * 0.86), Colors = { "ffc928", "ffe27a", "f0a818", "fff0a0" }, Floor = 0, Life = 1.5 })
		Fx.burst("Coin", at, 40, "ffd84a")
		Fx.burst("Confetti", at + Vector3.new(0, 3, 0), 30)
		Flair.wave(road:frame(a.S, a.U, 0.3), "ffcf2e", 54, 0.6)
		Fx.shake(0.6)
		Hud.word("Got the loot! +" .. Util.short(b), "ffcf2e", 5, 1.6)
	elseif kind == "Dig" then
		if beast then
			dig = { At = road:frame(a.S, a.U, 0), T = 0 }
			Audio.at("Burst", road:point(a.S, a.U, 1), 240, 0.8, 0.85)
			Fx.burst("Dust", road:point(a.S, a.U, 1), 22)
		end
	elseif kind == "Drop" then
		Audio.play("Coin", 1 + (self.Count % 8) * 0.045)
		Fx.burst("Coin", road:point(a.S, a.U, 2.6), 5)
	else
		return false
	end
	return true
end

function Bandit.step(self: Sim.Sim, road: Road.Road, dt: number)
	clock += dt
	local thief = self.Thief
	local body, bag = beast, sack
	if body and bag then
		local at: CFrame
		local speed, turn = 0, 0
		if dig then
			dig.T += dt
			at = dig.At * CFrame.new(0, -dig.T * 26, 0) * CFrame.Angles(0, dig.T * 16, 0)
			if dig.T > 0.45 then
				hide()
				return
			end
		elseif thief then
			local hop = math.abs(math.sin(clock * 8)) * 0.8
			at = road:frame(thief.S, thief.U, hop)
			speed, turn = thief.V, thief.VU
			jingle -= dt
			if jingle <= 0 then
				jingle = 0.52
				Audio.at("Coin", at.Position, 200, 0.5, 1.3 + math.random() * 0.25)
			end
			bait -= dt
			if bait <= 0 then
				bait = 0.09
				Fx.burst("Coin", at.Position + Vector3.new(0, 6, 0), 1, "ffd84a")
			end
		else
			hide()
			return
		end
		body:pose(at, speed, turn, 0, dt)
		local back = body.Core * CFrame.new(0, body.Tall * 0.36, body.Long * 0.16) * CFrame.Angles(math.sin(clock * 16) * 0.09, 0, math.sin(clock * 8) * 0.16)
		Mover.put(bag, back * Models.offset("LootSack", SACK))
		Mover.put(mark.Adornee :: BasePart, if dig then CFrame.new(away) else CFrame.new(at.Position + Vector3.new(0, body.High + 7.4 + math.abs(math.sin(clock * 5)) * 1.6, 0)))
	end
	for _, drop in self.Drops do
		local part = coins[drop]
		if not part then
			part = Models.take("Coin", folder)
			coins[drop] = part
		end
		local up = 2.6 + math.sin(math.min(drop.Age / 0.4, 1) * math.pi) * 4
		Mover.put(part, road:frame(drop.S, drop.U, up) * CFrame.Angles(0, clock * 3.4 + drop.S, 0))
	end
	for drop, part in coins do
		if not table.find(self.Drops, drop) then
			Models.give("Coin", part)
			coins[drop] = nil
		end
	end
end

return Bandit
