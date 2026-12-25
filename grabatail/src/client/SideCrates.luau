--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Util = require(Shared.Util)
local Beast = require(script.Parent.Beast)
local Kinds = require(script.Parent.CrateKinds)
local Fit = require(script.Parent.Fit)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Signs = require(script.Parent.Signs)
local Audio = require(script.Parent.Sound)
local Stage = require(script.Parent.Stage)
local Cards = require(script.Parent.UI.Cards)
local Theme = require(script.Parent.UI.Theme)

export type Row = { Pet: Catch.Pet, Look: Kinds.Kind, Sold: number }
type Side = { Row: Row, Body: MeshPart, Lid: MeshPart, At: number, Late: number, X: number, Z: number, T: number, Landed: boolean, Fly: CFrame, FlyV: Vector3, Beast: Beast.Beast?, Bill: BillboardGui? }

local SideCrates = { First = 0.72, Gap = 0.4, Quick = 0.13 }
local SIZE, FALL, WARN = 0.36, 0.36, 0.34
local SPOTS = { Vector2.new(0.72, -2.6), Vector2.new(0.56, 7), Vector2.new(0.86, 10), Vector2.new(0.42, 14) }
local away = CFrame.new(0, -4000, 0)
local sides: { Side } = {}

function SideCrates.wait(count: number, quick: boolean): number
	return if count == 0 then 0 elseif quick then count * SideCrates.Quick + 0.35 else SideCrates.First - 0.5 + count * SideCrates.Gap
end

function SideCrates.load(rows: { Row }, quick: boolean)
	for index, row in rows do
		local kind = row.Look.Body
		sides[index] = {
			Row = row, Body = Models.take(kind, Stage.Folder, SIZE), Lid = Models.take(kind .. "_Lid", Stage.Folder, SIZE), At = if quick then 0.1 + (index - 1) * SideCrates.Quick else SideCrates.First + (index - 1) * SideCrates.Gap,
			Late = if quick then -1 else index * 0.12, X = 9, Z = SPOTS[(index - 1) % #SPOTS + 1].Y, T = -1, Landed = quick, Fly = away, FlyV = Vector3.zero, Beast = nil, Bill = nil,
		}
	end
end

function SideCrates.opened(): number
	local count = 0
	for _, side in sides do
		count += if side.T >= 0 then 1 else 0
	end
	return count
end

local function color(pet: Catch.Pet): string
	return if pet.Variant > 1 then Animals.Variants[pet.Variant].Color else Cards.rank(pet.Name).Low
end

local function label(row: Row, high: number): BillboardGui
	local pet = row.Pet
	local gui = Signs.bill(Vector3.zero, 6, 2, 90, Stage.Folder)
	gui.StudsOffsetWorldSpace = Vector3.new(0, high + 0.9, 0)
	local top = Signs.line(gui, 0, 0.5, Theme.White)
	top.Text = Catch.title(pet)
	Cards.dye(top, pet)
	local low = Signs.line(gui, 0.5, 0.42, if row.Sold > 0 then Theme.Gold else Theme.Cash)
	low.Text = if row.Sold > 0 then "Sold +" .. Util.short(row.Sold) else Cards.rate(Catch.income(pet))
	return gui
end

local function pop(side: Side, at: CFrame, quiet: boolean)
	local row = side.Row
	local pet, look = row.Pet, row.Look
	local tone = color(pet)
	local beast = Beast.new(pet.Name, pet.Variant, Stage.Folder, Fit.scale(pet.Name, 4.4, 4, 4.4) * (1 + (pet.Size - 1) * 0.12))
	beast:face("Idle")
	beast.Stroll = true
	side.Beast, side.T = beast, 0
	side.Fly = at * Models.offset(look.Body .. "_Lid", SIZE)
	side.FlyV = Vector3.new(look.Lid.X, look.Lid.Y * 0.72, look.Lid.Z * 0.5)
	Mover.put(side.Body, away)
	side.Bill = label(row, beast.High)
	if quiet then
		return
	end
	local mid = at.Position + Vector3.new(0, 1.6, 0)
	Audio.play("Pop", 1.1 + #sides * 0.04, 0.9)
	Audio.voice(pet.Name, 0.55, 1.15)
	Fx.debris(mid, look.Bits, 7, Vector3.new(2, look.Up * 0.55, 13))
	Fx.burst(look.Burst, mid, 6, look.Tone)
	Fx.burst("Star", mid, if pet.Odds >= 1000 then 14 else 7, tone)
	Flair.wave(at * CFrame.new(0, 0.3, 0), tone, if pet.Odds >= 1000 then 17 else 11)
end

function SideCrates.step(dt: number, clock: number, t: number, rush: boolean, base: CFrame, wide: (number) -> number)
	for index, side in sides do
		local goal = wide(side.Z) * SPOTS[(index - 1) % #SPOTS + 1].X
		side.X = if clock < 0.2 then goal else Util.approach(side.X, goal, 5, dt)
		local at = base * CFrame.new(side.X, 0, side.Z) * CFrame.Angles(0, 0.34, 0)
		if side.T < 0 then
			local fall = math.clamp((clock - side.Late) / FALL, 0, 1)
			if fall >= 1 and not side.Landed then
				side.Landed = true
				Audio.play("Land", 1.45 + index * 0.08, 0.45)
				Fx.burst("Dust", at.Position + Vector3.new(0, 0.5, 0), 5, "ffffff")
			end
			if rush or t >= side.At then
				pop(side, at, rush and index > 1)
			else
				local k = math.clamp((t - side.At + WARN) / WARN, 0, 1)
				local hop = math.sin(k * math.pi) * 0.9
				local tilt = math.sin(k * math.pi * 6) * 0.1 * math.min(k * 4, 1)
				local box = at * CFrame.new(0, 26 * (1 - fall * fall) + hop, 0) * CFrame.Angles(0, 0, tilt)
				local kind = side.Row.Look.Body
				Mover.put(side.Body, box * Models.offset(kind, SIZE))
				Mover.put(side.Lid, box * Models.hinge(kind .. "_Lid", SIZE, k * 0.18))
				continue
			end
		end
		side.T += dt
		side.FlyV -= Vector3.new(0, 80 * dt, 0)
		local turn = side.Row.Look.Turn * dt
		side.Fly = (CFrame.new(side.FlyV * dt) * side.Fly) * CFrame.Angles(turn.X, turn.Y, turn.Z)
		Mover.put(side.Lid, if side.T < 0.9 then side.Fly else away)
		local beast = side.Beast
		if beast then
			local k = side.T
			local spin = if k < 0.45 then (1 - k / 0.45) * math.pi * 2 else 0
			beast.Jump = if k < 0.45 then math.sin(k / 0.45 * math.pi) * 3 else math.abs(math.sin((k - 0.45) * 7)) * 0.5 * math.max(0, 1 - (k - 0.45))
			beast:pose(at * CFrame.Angles(0, spin, 0), 0, 0, 0, dt)
			local bill = side.Bill
			if bill then
				Mover.put(bill.Parent :: BasePart, at)
			end
		end
	end
end

function SideCrates.hush(on: boolean)
	for _, side in sides do
		if side.Bill then
			side.Bill.Enabled = not on
		end
	end
end

function SideCrates.clear()
	for _, side in sides do
		local kind = side.Row.Look.Body
		Models.give(kind, side.Body)
		Models.give(kind .. "_Lid", side.Lid)
		if side.Beast then
			side.Beast:free()
		end
		if side.Bill and side.Bill.Parent then
			side.Bill.Parent:Destroy()
		end
	end
	table.clear(sides)
end

return SideCrates
