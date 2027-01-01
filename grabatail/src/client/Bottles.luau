--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Potions = require(Shared.Potions)
local Road = require(Shared.Road)
local Sim = require(Shared.Sim)
local Assets = require(script.Parent.Assets)
local Audio = require(script.Parent.Sound)
local Fx = require(script.Parent.Fx)
local Mover = require(script.Parent.Mover)
local Net = require(script.Parent.Net)
local Spray = require(script.Parent.Spray)
local Icons = require(script.Parent.UI.Icons)

local Bottles = {}
local SEEN, WIDE, PAST, HIGH, SIZE = 235, 8.5, 34, 6.4, 13
local LANES = { 0, 9.5, -9.5, 19, -19 }
local away = CFrame.new(0, -4000, 0)
local spot: { S: number, Key: string, U: number? }? = nil
local part: Part, skin: ImageLabel, art: ImageLabel, gui: BillboardGui = nil :: any, nil :: any, nil :: any, nil :: any
local clock, before = 0, 0

local function build()
	if part then
		return
	end
	part = Instance.new("Part")
	part.Name = "Bottle"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = away
	gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(SIZE, SIZE)
	gui.LightInfluence = 0
	gui.MaxDistance = 400
	gui.Enabled = false
	gui.Parent = part
	art = Instance.new("ImageLabel")
	art.BackgroundTransparency = 1
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.6, 0.6)
	art.ZIndex = 1
	art.Parent = gui
	skin = Instance.new("ImageLabel")
	skin.BackgroundTransparency = 1
	skin.AnchorPoint = Vector2.new(0.5, 0.5)
	skin.Position = UDim2.fromScale(0.5, 0.5)
	skin.Size = UDim2.fromScale(1, 1)
	skin.Image = Assets.Images.Soap or ""
	skin.ZIndex = 2
	skin.Parent = gui
	part.Parent = Workspace
end

local function lane(road: Road.Road, s: number): number
	local best, most = 0, -1
	for _, u in LANES do
		local gap = 60
		for index = (s - 40) // Road.Length, (s + 40) // Road.Length do
			for _, item in road:items(index) do
				if item.Kind ~= "Coin" and math.abs(item.S - s) < 40 then
					gap = math.min(gap, math.max(math.abs(item.S - s), math.abs(item.U - u) - item.Half))
				end
			end
		end
		if gap > most + 6 then
			best, most = u, gap
		end
	end
	return best
end

local function hide()
	if part and gui.Enabled then
		gui.Enabled = false
		Mover.put(part, away)
	end
end

function Bottles.clear()
	spot = nil
	hide()
end

function Bottles.step(self: Sim.Sim, road: Road.Road, dt: number)
	local mine = spot
	if not mine then
		return
	end
	local mount = self.Mount
	local s, u = if mount then mount.S else self.S, if mount then mount.U else self.U
	local gap = mine.S - s
	local last = before
	before = s
	if gap > SEEN or self.Phase == "Over" then
		hide()
		return
	end
	local side = mine.U or lane(road, mine.S)
	mine.U = side
	clock += dt
	if gap < -PAST then
		Bottles.clear()
		Net.send("Sip", false)
		return
	end
	local at = road:point(mine.S, side, HIGH + math.sin(clock * 2.1) * 0.7)
	build()
	if not gui.Enabled then
		gui.Enabled = true
		Icons.set(art, Potions.ByKey[mine.Key].Icon)
	end
	Mover.put(part, CFrame.new(at))
	local wobble = math.sin(clock * 5.2) * 0.035
	skin.Size = UDim2.fromScale(1 + wobble, 1 - wobble)
	art.Rotation = math.sin(clock * 1.7) * 9
	local near = mine.S < math.max(s, self.S) + 4 and mine.S > math.min(last, self.S) - 4
	if near and (math.abs(side - u) < WIDE or math.abs(side - self.U) < WIDE) then
		local color = Potions.ByKey[mine.Key].Color
		Bottles.clear()
		Audio.play("Pop", 0.9)
		Fx.burst("Star", at, 14, color)
		Spray.burst({ At = at, Count = 22, Size = 1.1, Up = 24, Out = 15, Wide = 3, Push = Vector3.new(0, 0, -self.VS * 0.8), Colors = { color, "ffffff", "bff4ff", "ffc2ec" }, Floor = 0, Life = 1 })
		Net.send("Sip", true)
	end
end

function Bottles.Side(): number
	return if spot then spot.U or 0 else 0
end

function Bottles.start()
	Net.on("Flask", function(s: number, key: string)
		if Potions.ByKey[key] then
			spot, before = { S = s, Key = key }, s - 1000
		end
	end)
end

return Bottles
