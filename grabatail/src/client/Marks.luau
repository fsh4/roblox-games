--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Animals = require(Shared.Animals)
local Assets = require(script.Parent.Assets)
local Flair = require(script.Parent.Flair)
local Mover = require(script.Parent.Mover)
local Signs = require(script.Parent.Signs)
local Cards = require(script.Parent.UI.Cards)
local Icons = require(script.Parent.UI.Icons)
local Theme = require(script.Parent.UI.Theme)

local Marks = { Tags = 1, Quiet = false }
local away = CFrame.new(0, -4000, 0)
local LIME, CREAM, GOLD, RED = Util.hex("a6f24a"), Util.hex("ffffff"), Util.hex("ffb02e"), Util.hex("ff5a4a")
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
arrow.Size = UDim2.fromScale(9, 6.4)
arrow.AlwaysOnTop = true
arrow.LightInfluence = 0
arrow.MaxDistance = 1000
arrow.Enabled = false
local picture = Instance.new("ImageLabel")
picture.BackgroundTransparency = 1
picture.AnchorPoint = Vector2.new(0.5, 1)
picture.Position = UDim2.fromScale(0.5, 1)
picture.Size = UDim2.fromScale(4 / 9, 4 / 6.4)
picture.Image = Assets.Images.Point or ""
picture.Parent = arrow
local holder = Instance.new("Part")
holder.Anchored = true
holder.CanCollide, holder.CanTouch, holder.CanQuery, holder.CastShadow = false, false, false, false
holder.Transparency = 1
holder.Size = Vector3.one
holder.CFrame = away
holder.Parent = Workspace
local need = Signs.line(arrow, 0, 0.36, CREAM, 0.16, 0.84)
local bolt = Instance.new("ImageLabel")
bolt.BackgroundTransparency = 1
bolt.AnchorPoint = Vector2.new(1, 0.5)
bolt.Size = UDim2.fromScale(2.4 / 9, 2.4 / 6.4)
bolt.ZIndex = 4
Icons.set(bolt, "Grip")
bolt.Parent = arrow
local glow = Instance.new("Highlight")
glow.Name = "Glow"
glow.DepthMode = Enum.HighlightDepthMode.Occluded
glow.FillTransparency = 0.5
glow.OutlineTransparency = 0
glow.Enabled = false
glow.Parent = holder
local lit: any = nil
local flash = 0
arrow.Adornee = holder
arrow.Parent = holder
local shown = false

function Marks.ring(at: CFrame, ok: boolean, sweet: boolean, dt: number)
	clock += dt
	shown = true
	ringLook.Color3 = if not ok then CREAM elseif sweet then LIME else GOLD
	ringLook.Transparency = if ok then 0 else 0.45
	Mover.put(ring, at * CFrame.Angles(0, clock * 1.6, 0))
end

local function dim()
	if lit then
		lit = nil
		glow.Enabled = false
		glow.Adornee = nil
	end
end

function Marks.target(beast: any, ok: boolean, sweet: boolean, power: number?, max: number?, dt: number, plain: boolean?, behind: boolean?)
	if not beast then
		dim()
		arrow.Enabled = false
		return
	end
	shown = true
	arrow.Enabled = true
	if plain then
		dim()
	elseif lit ~= beast then
		lit = beast
		flash = 1
		glow.Adornee = beast.Folder
		glow.Enabled = true
	end
	flash = math.max(0, flash - dt * 5)
	local depth = if behind then Enum.HighlightDepthMode.AlwaysOnTop else Enum.HighlightDepthMode.Occluded
	if glow.DepthMode ~= depth then
		glow.DepthMode = depth
	end
	local color = if not ok then CREAM elseif sweet then LIME else GOLD
	glow.FillColor, glow.OutlineColor = color, color
	glow.FillTransparency = (if ok then 0.66 + math.sin(clock * 8) * 0.08 else 0.85) - flash * 0.4
	picture.ImageColor3 = color
	picture.ImageTransparency = if ok then 0 else 0.35
	need.Visible, bolt.Visible = power ~= nil, power ~= nil
	if power and max then
		need.Text = Util.short(power)
		need.TextColor3 = if power > max then RED else CREAM
		bolt.Position = UDim2.fromScale(0.58 - #need.Text * 0.055, 0.18)
	end
	local at = beast.Core.Position
	local far = (at - (Workspace.CurrentCamera :: Camera).CFrame.Position).Magnitude
	local k = math.clamp(far / 48, 1, 1.7)
	arrow.Size = UDim2.fromScale(9 * k, 6.4 * k)
	Mover.put(holder, CFrame.new(at + Vector3.new(0, beast.Tall * 0.55 + 2 + 3 * k + math.sin(clock * 9) * 0.5, 0)))
end

type Shout = { Gui: BillboardGui, Beast: any, T: number }
local shouts: { Shout } = {}
local turn = 0
function Marks.shout(beast: any)
	turn = turn % 3 + 1
	local row = shouts[turn]
	if not row then
		local gui = Signs.bill(Vector3.new(0, -4000, 0), 4, 5, 1000, Workspace, 30, 78)
		gui.Name = "Shout"
		gui.AlwaysOnTop = true
		Signs.line(gui, 0, 1, GOLD).Text = "!"
		row = { Gui = gui, Beast = beast, T = 0 }
		shouts[turn] = row
	end
	row.Beast, row.T = beast, 0.9
	row.Gui.Enabled = true
end

local function shouting(dt: number)
	for _, row in shouts do
		if row.T > 0 then
			row.T -= dt
			if row.T <= 0 or row.Beast.Resting then
				row.T = 0
				row.Gui.Enabled = false
			else
				local k = math.min(1, (0.9 - row.T) * 7)
				Mover.put(row.Gui.Adornee :: BasePart, CFrame.new(row.Beast.Core.Position + Vector3.new(0, row.Beast.Tall * 0.5 + 1 + k * 3.4, 0)))
			end
		end
	end
end
Marks.step = shouting

type Tag = { Gui: BillboardGui, Name: TextLabel, Rank: TextLabel, Arrow: ImageLabel, Key: string, Beam: Color3 }
local pool: { Tag } = {}

local function make(): Tag
	local gui = Signs.bill(Vector3.new(0, -4000, 0), 13, 7.4, 1000, Workspace, 30, 50)
	gui.Name = "Rare"
	gui.AlwaysOnTop = true
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 1)
	image.Position = UDim2.fromScale(0.5, 1)
	image.Size = UDim2.fromScale(3 / 13, 3 / 7.4)
	image.Image = Assets.Images.Point or ""
	image.Parent = gui
	return { Gui = gui, Name = Signs.line(gui, 0, 0.33, Theme.White), Rank = Signs.line(gui, 0.33, 0.24, Theme.White), Arrow = image, Key = "", Beam = CREAM }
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
				tag.Rank.Text = rank.Name
				tag.Rank.TextColor3 = Util.hex(rank.Top)
				tag.Beam = if row.Variant > 1 then Util.hex(Animals.Variants[row.Variant].Color) else Util.hex(rank.Top):Lerp(Util.hex(rank.Low), 0.4)
				tag.Arrow.ImageColor3 = tag.Beam
			end
			tag.Name.Visible, tag.Rank.Visible = not Marks.Quiet, not Marks.Quiet
			tag.Gui.Enabled = true
			local beast = row.Beast
			Flair.pillar(index, beast.Core.Position - Vector3.new(0, beast.Tall * 0.5, 0), tag.Beam, key)
			Mover.put(tag.Gui.Adornee :: BasePart, CFrame.new(beast.Core.Position + Vector3.new(0, beast.Tall * 0.55 + 8 + math.sin(clock * 5 + index) * 0.4, 0)))
		elseif tag then
			tag.Gui.Enabled = false
			Flair.pillar(index)
		end
	end
end

function Marks.hide()
	for index, tag in pool do
		tag.Gui.Enabled = false
		Flair.pillar(index)
	end
	if shown then
		shown = false
		arrow.Enabled = false
		dim()
		Mover.put(ring, away)
	end
end

return Marks
