--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Road = require(Shared.Road)
local Sim = require(Shared.Sim)
local Story = require(Shared.Story)
local Audio = require(script.Parent.Sound)
local Fx = require(script.Parent.Fx)
local Models = require(script.Parent.Models)
local Net = require(script.Parent.Net)
local Signs = require(script.Parent.Signs)
local Hud = require(script.Parent.UI.Hud)
local Leaves = require(script.Parent.UI.Leaves)
local Theme = require(script.Parent.UI.Theme)
local Util = require(Shared.Util)

local Pages = {}
local NAMES = { "PageGold", "PageStar" }
local TEXT = { { "Golden pet", "or better" }, { "Rare pet", "any look" } }
local HUES = { "ffcf2e", "ff8fd0" }
local AHEAD, TURN = 620, 0.6

local folder = Instance.new("Folder")
folder.Name = "Pages"
folder.Parent = Workspace

type Gate = { Part: MeshPart, At: CFrame, Side: number }
local gates: { Gate } = {}
local boards: { BillboardGui } = {}
local shown, turning, picked = 0, 0, 0

local function clear()
	for _, gate in gates do
		Models.give(NAMES[gate.Side], gate.Part)
	end
	for _, board in boards do
		board:Destroy()
	end
	table.clear(gates)
	table.clear(boards)
	shown, turning, picked = 0, 0, 0
end

local function place(road: Road.Road, page: number)
	clear()
	shown = page
	local s = Story.place(page)
	for side, name in NAMES do
		local u = if side == Story.Gold then -Story.Gap else Story.Gap
		local part = Models.take(name, folder)
		local at = road:frame(s, u)
		part.CFrame = at * Models.offset(name, 1)
		gates[side] = { Part = part, At = at, Side = side }
		local gui = Signs.bill(road:point(s, u, 27), 20, 7.4, AHEAD, folder)
		Signs.line(gui, 0, 0.58, Util.hex(HUES[side])).Text = TEXT[side][1]
		Signs.line(gui, 0.58, 0.42, Theme.White).Text = TEXT[side][2]
		boards[side] = gui
	end
end

function Pages.event(self: Sim.Sim, kind: string, a: any, b: any, here: Vector3): boolean
	if kind == "Page" then
		Net.send("Page", a, b)
		Leaves.turn(self.Read, b)
		Audio.play("Page")
		Audio.play("Chimes", 1 + self.Read % Story.Need * 0.08)
		Fx.burst("Star", here + Vector3.new(0, 4, 0), 14, HUES[b])
		if a == shown then
			picked, turning = b, TURN
		end
		return true
	elseif kind == "Called" and a.Info.World == Story.World then
		local rank = a.Info.Rarity
		Audio.play("Shine")
		if a.Name == Story.Pet then
			Audio.play("Glory")
			Audio.play("Harp")
			Fx.burst("Confetti", here + Vector3.new(0, 6, 0), 40)
		end
		Hud.word(Animals.title(a.Name, a.Variant) .. "!", if a.Variant > 1 then Animals.Variants[a.Variant].Color else HUES[Story.Star], 4, if rank >= 7 then 1.8 else 1.3)
		return true
	end
	return false
end

function Pages.step(self: Sim.Sim, road: Road.Road, dt: number)
	local inside = Story.inside(self.S + AHEAD) and self.Phase ~= "Over"
	Leaves.live(Hud.on() and inside and Story.inside(self.S), self.Read)
	if turning > 0 then
		turning = math.max(0, turning - dt)
		local gate = gates[picked]
		local open = 1 - (turning / TURN) ^ 2
		local hinge = CFrame.new(if picked == Story.Gold then -12 else 12, 0, 0)
		gate.Part.CFrame = gate.At * hinge * CFrame.Angles(0, open * 1.9 * (if picked == Story.Gold then 1 else -1), 0) * hinge:Inverse() * Models.offset(NAMES[picked], 1)
		if turning > 0 then
			return
		end
	end
	local page = Story.passed(self.S - 30) + 1
	if not inside then
		if shown > 0 then
			clear()
		end
	elseif page ~= shown and Story.place(page) - self.S < AHEAD then
		place(road, page)
	end
end

function Pages.clear()
	clear()
	Leaves.reset()
end

return Pages
