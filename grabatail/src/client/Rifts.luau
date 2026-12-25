--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Rebirth = require(Shared.Rebirth)
local Rift = require(Shared.Rift)
local Road = require(Shared.Road)
local Sim = require(Shared.Sim)
local Worlds = require(Shared.Worlds)
local Audio = require(script.Parent.Sound)
local Beast = require(script.Parent.Beast)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Models = require(script.Parent.Models)
local Signs = require(script.Parent.Signs)
local Store = require(script.Parent.Store)
local Crystals = require(script.Parent.UI.Crystals)
local Hud = require(script.Parent.UI.Hud)
local Theme = require(script.Parent.UI.Theme)

type Herd = { [Sim.Mount]: Beast.Beast }
local Rifts = {}
local folder = Instance.new("Folder")
folder.Name = "Rifts"
folder.Parent = Workspace
local WALLS = { "WallTeal", "WallPink", "WallTeal", "WallPink", "WallTeal" }
local AMBER, CYAN = "ffb02e", "8ff7e8"
local SHAPE = 0.8

local walls: { MeshPart } = {}
local board: BillboardGui?
local spots: { CFrame } = {}
local hit = 0
local disguise: { [Sim.Mount]: boolean } = {}

local function clear()
	for index, part in walls do
		Models.give(WALLS[index], part)
	end
	table.clear(walls)
	table.clear(spots)
	if board then
		board:Destroy()
		board = nil
	end
end

function Rifts.reset(road: Road.Road, gate: number?)
	clear()
	table.clear(disguise)
	hit = 0
	Crystals.set(0)
	Crystals.hide()
	if not gate then
		return
	end
	for index, name in WALLS do
		local part = Models.take(name, folder)
		local at = road:frame(gate + 7, (index - 3) * 9.8) * CFrame.Angles(0, (index - 3) * 0.05, 0)
		spots[index] = at
		part.CFrame = at * Models.offset(name, 1)
		walls[index] = part
	end
	local world = Worlds.at(gate)
	local gui = Signs.bill(road:point(gate + 6, 0, 19), 20, 6, 520, folder)
	Signs.line(gui, 0, 0.56, Theme.White).Text = Worlds.List[world].Show
	Signs.line(gui, 0.56, 0.44, Theme.Gold).Text = Crystals.need(world, Store.Profile.Rebirths)
	board = gui
end

function Rifts.real(herd: Herd, mount: Sim.Mount, take: (Sim.Mount) -> Beast.Beast)
	if not disguise[mount] then
		return
	end
	disguise[mount] = nil
	local old = herd[mount]
	if old then
		Fx.burst("Dust", old.Core.Position, 8, AMBER)
		herd[mount] = nil
		old:free()
		take(mount)
	end
end

function Rifts.event(self: Sim.Sim, kind: string, a: any, b: any, here: Vector3, herd: Herd, take: (Sim.Mount, Beast.Beast?) -> Beast.Beast, parent: Instance): boolean
	if kind == "Lit" then
		Crystals.set(a)
		Audio.play("Tink", 0.9 + a * 0.12)
		Fx.burst("Spark", here, 10, CYAN)
	elseif kind == "Called" then
		Crystals.set(self.Lit)
		local rank = a.Info.Rarity
		Audio.play("IceBreak", 1.1, 0.7)
		Audio.play("Shine")
		Fx.shake(0.35)
		if a.Name == Rift.Pet then
			Audio.play("Glory")
			Audio.play("Harp")
			Fx.burst("Confetti", here + Vector3.new(0, 6, 0), 40)
		end
		Hud.word(Animals.title(a.Name, a.Variant) .. "!", if a.Variant > 1 then Animals.Variants[a.Variant].Color else Rift.Phases[(Rift.phase(Workspace:GetServerTimeNow()))].Color, 4, if rank >= 7 then 1.8 else 1.4)
	elseif kind == "Roar" then
		local mount: Sim.Mount, prey: { Sim.Mount } = a, b
		local beast = herd[mount]
		if beast then
			beast:roar()
		end
		Audio.play("Primal")
		Fx.shake(0.45)
		Flair.wave(CFrame.new(here.X, 0.4, here.Z), AMBER, 90, 0.9)
		if #prey > 0 then
			Hud.word("Prey ahead! x3 coins", AMBER, 3, 1.4)
		end
		for _, other in prey do
			local old = herd[other]
			if old and not disguise[other] and other.Name ~= "Raptor" then
				disguise[other] = true
				herd[other] = nil
				local at = old.Core.Position
				old:free()
				take(other, Beast.new("Raptor", 1, parent, SHAPE))
				Fx.burst("Dust", at, 12, AMBER)
				Fx.burst("Ring", at, 5)
			end
		end
	elseif kind == "Grown" then
		Rifts.real(herd, a, take)
	elseif kind == "Shut" then
		hit = 1
		local world = Worlds.at(self.Gate :: number)
		Audio.play("Smash")
		Audio.play("Tink", 0.8)
		Audio.rest(1.4)
		Fx.shake(0.9)
		Fx.burst("Spark", here + Vector3.new(0, 4, 14), 26, CYAN)
		Fx.burst("Star", here + Vector3.new(0, 4, 14), 18)
		Hud.run(false)
		Hud.hint("", 0)
		Crystals.shut(world, Store.Profile.Rebirths)
	else
		return false
	end
	return true
end

function Rifts.step(self: Sim.Sim, dt: number)
	Crystals.live(self, Hud.on())
	if #walls == 0 or hit <= 0 then
		return
	end
	hit = math.max(0, hit - dt * 1.8)
	for index, part in walls do
		local late = math.max(0, 1 - math.abs(index - 3) * 0.12)
		local push = math.sin((1 - hit) * math.pi * 3) * hit * late
		part.CFrame = spots[index] * CFrame.new(0, 0, push * 2.4) * CFrame.Angles(push * 0.08, 0, 0) * Models.offset(WALLS[index], 1)
	end
end

function Rifts.clear()
	clear()
	table.clear(disguise)
	Crystals.hide()
end

function Rifts.locked(world: number): number?
	local profile = Store.Profile
	return if profile then Rebirth.lock(world, profile.Rebirths or 0, profile.Best or 0) else nil
end

return Rifts
