--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Animals = require(Shared.Animals)
local Swing = require(Shared.Swing)
local Assets = require(script.Parent.Assets)
local Flair = require(script.Parent.Flair)
local Mover = require(script.Parent.Mover)
local Signs = require(script.Parent.Signs)
local Cards = require(script.Parent.UI.Cards)
local Theme = require(script.Parent.UI.Theme)

local Marks = { Tags = 3 }
local away = CFrame.new(0, -4000, 0)
local LIME, CREAM = Util.hex("a6f24a"), Util.hex("ffffff")
local clock = 0

local function flat(image: string, size: number): (Part, Decal)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(size, 0.1, size)
	part.CFrame = away
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.Texture = Assets.Images[image] or ""
	decal.ZIndex = 2
	decal.Parent = part
	part.Parent = Workspace
	return part, decal
end

local ring, ringLook = flat("Ring", 13)
local arrow = Instance.new("BillboardGui")
arrow.Name = "Target"
arrow.Size = UDim2.fromScale(4.4, 4.4)
arrow.AlwaysOnTop = true
arrow.LightInfluence = 0
arrow.Enabled = false
local picture = Instance.new("ImageLabel")
picture.BackgroundTransparency = 1
picture.Size = UDim2.fromScale(1, 1)
picture.Image = Assets.Images.Point or ""
picture.Parent = arrow
local holder = Instance.new("Part")
holder.Anchored = true
holder.CanCollide, holder.CanTouch, holder.CanQuery, holder.CastShadow = false, false, false, false
holder.Transparency = 1
holder.Size = Vector3.one
holder.CFrame = away
holder.Parent = Workspace
arrow.Adornee = holder
arrow.Parent = holder
local shown = false

function Marks.ring(at: CFrame, ok: boolean, dt: number)
	clock += dt
	shown = true
	ringLook.Color3 = if ok then LIME else CREAM
	ringLook.Transparency = if ok then 0 else 0.45
	Mover.put(ring, at * CFrame.Angles(0, clock * 1.6, 0))
end

function Marks.target(beast: any, ok: boolean, dt: number)
	if not beast then
		if arrow.Enabled then
			arrow.Enabled = false
		end
		return
	end
	shown = true
	arrow.Enabled = true
	picture.ImageColor3 = if ok then LIME else CREAM
	picture.ImageTransparency = if ok then 0 else 0.35
	Mover.put(holder, CFrame.new(beast.Core.Position + Vector3.new(0, beast.Tall * 0.55 + 4 + math.sin(clock * 9) * 0.5, 0)))
end

Marks.Heat = { Util.hex("a6f24a"), Util.hex("ffd23c"), Util.hex("ff5fa2") }
local goal = Signs.bill(Vector3.new(0, -4000, 0), 7.4, 7.4, 400, Workspace, 1)
goal.Name = "Catch"
goal.AlwaysOnTop = true
goal.Enabled = false
local function disc(image: string, size: number, order: number): ImageLabel
	local item = Instance.new("ImageLabel")
	item.BackgroundTransparency = 1
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.Position = UDim2.fromScale(0.5, 0.5)
	item.Size = UDim2.fromScale(size, size)
	item.Image = Assets.Images[image] or ""
	item.ZIndex = order
	item.Parent = goal
	return item
end
local WIDE = 5.3 / 7.4
local glow, outer, inner = disc("Glow", 1, 1), disc("Ring", WIDE, 2), disc("Hoop", WIDE * 0.52, 3)
local times = Signs.line(goal, -0.16, 0.3, Theme.White)
local kick = 0

function Marks.pulse(amount: number)
	kick = amount
end

function Marks.catch(at: Vector3?, x: number, level: number, dt: number)
	if not at then
		if goal.Enabled then
			goal.Enabled = false
		end
		return
	end
	clock += dt
	kick = math.max(0, kick - dt * 4)
	local tone = Marks.Heat[level]
	local miss = math.abs(x)
	local hot, warm = miss < Swing.Perfect, miss < Swing.Good
	goal.Enabled = true
	outer.ImageColor3 = if warm then tone else CREAM
	outer.ImageTransparency = if warm then 0 else 0.25
	outer.Rotation = clock * (30 + level * 40)
	inner.ImageColor3 = if hot then CREAM else tone
	inner.Size = UDim2.fromScale(WIDE * (if hot then 0.62 else 0.52), WIDE * (if hot then 0.62 else 0.52))
	glow.ImageColor3 = tone
	glow.ImageTransparency = if hot then 0.1 elseif warm then 0.45 else 0.75
	times.Text = "x" .. level
	times.TextColor3 = tone
	times.Position = UDim2.fromScale(0, -0.1 - kick * 0.06)
	times.Size = UDim2.fromScale(1, 0.17 + level * 0.03 + kick * 0.12)
	Mover.put(goal.Adornee :: BasePart, CFrame.new(at))
end

type Tag = { Gui: BillboardGui, Name: TextLabel, Rank: TextLabel, Arrow: ImageLabel, Key: string }
local pool: { Tag } = {}

local function make(): Tag
	local gui = Signs.bill(Vector3.new(0, -4000, 0), 13, 7.4, 1000, Workspace, 30, 78)
	gui.Name = "Rare"
	gui.AlwaysOnTop = true
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 1)
	image.Position = UDim2.fromScale(0.5, 1)
	image.Size = UDim2.fromScale(3 / 13, 3 / 7.4)
	image.Image = Assets.Images.Point or ""
	image.Parent = gui
	return { Gui = gui, Name = Signs.line(gui, 0, 0.33, Theme.White), Rank = Signs.line(gui, 0.33, 0.24, Theme.White), Arrow = image, Key = "" }
end

function Marks.tag(list: { { Beast: any, Name: string, Variant: number } })
	for index = 1, math.max(#list, #pool) do
		local row = list[index]
		local tag = pool[index]
		if row then
			if not tag then
				tag = make()
				pool[index] = tag
			end
			local key = row.Name .. row.Variant
			if tag.Key ~= key then
				tag.Key = key
				local rank = Cards.rank(row.Name)
				tag.Name.Text = Animals.title(row.Name, row.Variant)
				Cards.dye(tag.Name, { Id = 0, Name = row.Name, Variant = row.Variant, Size = 1, Odds = 2 })
				tag.Rank.Text = string.upper(rank.Name)
				tag.Rank.TextColor3 = Util.hex(rank.Top)
				tag.Arrow.ImageColor3 = Util.hex(rank.Top):Lerp(Util.hex(rank.Low), 0.4)
			end
			tag.Gui.Enabled = true
			local beast = row.Beast
			Flair.pillar(index, beast.Core.Position - Vector3.new(0, beast.Tall * 0.5, 0), tag.Arrow.ImageColor3, key)
			Mover.put(tag.Gui.Adornee :: BasePart, CFrame.new(beast.Core.Position + Vector3.new(0, beast.Tall * 0.55 + 8 + math.sin(clock * 5 + index) * 0.4, 0)))
		elseif tag then
			tag.Gui.Enabled = false
			Flair.pillar(index)
		end
	end
end

function Marks.hide()
	Marks.catch(nil, 0, 1, 0)
	for index, tag in pool do
		tag.Gui.Enabled = false
		Flair.pillar(index)
	end
	if shown then
		shown = false
		arrow.Enabled = false
		Mover.put(ring, away)
	end
end

return Marks
