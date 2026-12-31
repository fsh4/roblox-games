--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Rules = require(Shared.Conga)
local Sim = require(Shared.Sim)
local Util = require(Shared.Util)
local Beast = require(script.Parent.Beast)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Mover = require(script.Parent.Mover)
local Rope = require(script.Parent.Rope)
local Audio = require(script.Parent.Sound)
local Hud = require(script.Parent.UI.Hud)
local LineBar = require(script.Parent.UI.LineBar)

type Hat = { Parts: { Part }, Tops: { CFrame } }

local Conga = {}
local LINKS, HATS = 5, 8
local PAIRS = { { "ff5fa2", "ffd84a" }, { "4ab8ff", "fff6fb" }, { "7be84a", "ff7a3a" }, { "b06bff", "8df3ff" } }
local away = CFrame.new(0, -4000, 0)
local folder: Folder? = nil
local ropes: { Rope.Rope } = {}
local hats: { Hat } = {}
local shown = false

local function hat(parent: Instance, index: number): Hat
	local pair = PAIRS[(index - 1) % #PAIRS + 1]
	local parts, tops = {}, {}
	local y = 0
	for step, row in { { 1.5, 0.45 }, { 1.12, 0.45 }, { 0.74, 0.45 }, { 0.5, 0.5 } } do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
		part.Material = Enum.Material.Plastic
		part.TopSurface = Enum.SurfaceType.Studs
		part.Color = Util.hex(if step == 4 then "ffffff" else pair[(step - 1) % 2 + 1])
		part.Size = Vector3.new(row[1], row[2], row[1])
		part.CFrame = away
		part.Parent = parent
		parts[step], tops[step] = part, CFrame.new(0, y + row[2] / 2, 0)
		y += row[2]
	end
	return { Parts = parts, Tops = tops }
end

local function build()
	local made = Instance.new("Folder")
	made.Name = "Conga"
	made.Parent = Workspace
	folder = made
	for index = 1, LINKS do
		ropes[index] = Rope.new(made)
	end
	for index = 1, HATS do
		hats[index] = hat(made, index)
	end
end

local function wear(item: Hat, at: CFrame?, scale: number)
	for index, part in item.Parts do
		if at then
			local top = item.Tops[index]
			Mover.put(part, at * CFrame.new(top.Position * scale))
		else
			Mover.put(part, away)
		end
	end
end

local function hide()
	if shown then
		shown = false
		for _, rope in ropes do
			rope:hide()
		end
		for _, item in hats do
			wear(item, nil, 1)
		end
	end
end

function Conga.reset()
	hide()
	LineBar.show(false)
end

function Conga.step(self: Sim.Sim, herd: { [Sim.Mount]: Beast.Beast }, dt: number)
	if not self.Conga or self.Phase == "Over" or not self:party(self.S) then
		Conga.reset()
		return
	end
	if not folder then
		build()
	end
	shown = true
	LineBar.show(Hud.on())
	LineBar.set(self.Line, self.Danced)
	local list: { Sim.Mount } = {}
	local held = self.Mount
	if held and held.Line and herd[held] then
		table.insert(list, held)
	end
	for _, mount in self.Herd do
		if mount ~= held and mount.Line and not mount.Free and herd[mount] and mount.S > self.S then
			table.insert(list, mount)
		end
	end
	table.sort(list, function(a: Sim.Mount, b: Sim.Mount)
		return a.S < b.S
	end)
	for index, rope in ropes do
		local back, front = list[index], list[index + 1]
		if back and front then
			local tail, nose = herd[front], herd[back]
			if rope.Tail ~= front.Name then
				rope.Tail = front.Name
				rope:dress(front.Name, front.Variant)
				rope.Thick = 0.62
			end
			local ahead = nose.Core.LookVector
			rope:draw(tail.Tail.Position, nose.Core.Position + ahead * (nose.Long * 0.5), 1.4, dt, 1.4)
		else
			rope:hide()
		end
	end
	local heads: { [number]: Sim.Mount } = {}
	for _, mount in list do
		local slot = mount.K % HATS + 1
		heads[slot] = heads[slot] or mount
	end
	for index, item in hats do
		local mount = heads[index]
		local beast = if mount then herd[mount] else nil
		if beast then
			local joint = beast.Joints.Head
			local top = if joint then joint else beast.Joints.Body
			local size = top.Part.Size
			local scale = math.clamp(math.min(size.X, size.Z) * 0.62, 1.6, 4.4) / 1.5
			wear(item, (if joint then beast.Head else beast.Core) * top.Centre * CFrame.new(0, size.Y / 2 - 0.1, 0) * CFrame.Angles(0, 0, math.sin(self.Clock * 5.2 + mount.K) * 0.14), scale)
			for step, part in item.Parts do
				local round = Vector3.new(({ 1.5, 1.12, 0.74, 0.5 })[step], if step == 4 then 0.5 else 0.45, ({ 1.5, 1.12, 0.74, 0.5 })[step]) * scale
				if math.abs(part.Size.X - round.X) > 0.02 then
					part.Size = round
				end
			end
		else
			wear(item, nil, 1)
		end
	end
end

function Conga.line(self: Sim.Sim, count: number, landed: boolean)
	if self.Danced then
		return
	end
	if landed then
		LineBar.pop(count)
		Audio.play("Rise", 0.8 + math.min(count, Rules.Need) * 0.09, 0.5)
		if count == Rules.Need - 1 then
			Hud.word("One more!", "ff6fd0", 3, 1.2)
		end
	elseif count > 0 then
		Hud.word("Line at " .. count, "ff6fd0", 2)
	end
end

function Conga.prize(self: Sim.Sim, k: number, size: number, variant: number, here: Vector3)
	if self.Danced then
		return
	end
	self:prize(k, size, variant)
	local look = Animals.Variants[variant]
	Hud.word(look.Name .. " conga pet!", look.Color, 5, 1.8)
	Audio.play("Jackpot", 1, 0.7)
	Fx.burst("Star", here + Vector3.new(0, 3, 0), 26, look.Color)
	Fx.burst("Confetti", here + Vector3.new(0, 6, 0), 30)
	Flair.wave(CFrame.new(here), look.Color, 34)
end

return Conga
