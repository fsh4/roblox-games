--!strict
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Mover = require(script.Parent.Mover)
local Sky = require(script.Parent.Sky)
local Themes = require(script.Parent.Scenes.Themes)

local Cosmos = { On = false }
local away = CFrame.new(0, -4000, 0)
local SIDES = { "SkyboxLf", "SkyboxRt", "SkyboxBk", "SkyboxFt" }
local WIDEST = 1900
local WHITE = Color3.new(1, 1, 1)
export type Panel = { Part: Part, Gui: SurfaceGui, Image: ImageLabel }

local folder = Instance.new("Folder")
folder.Name = "Cosmos"
folder.Parent = Workspace

local holders: { [string]: Instance } = { Light = Lighting, Air = Lighting:WaitForChild("Air"), Tone = Lighting:WaitForChild("Tone") }
local dome = Lighting:WaitForChild("Dome") :: Sky
local kept: { [string]: { [string]: any } } = {}
local sky: { [string]: string } = {}
local night = false
local theme: Themes.Theme = Themes.Star
local faces: { [string]: string } = {}
local level = -1
local ground: Part = nil :: any
local ring: Panel, inner: Panel, stars: Panel = nil :: any, nil :: any, nil :: any

function Cosmos.panel(image: string, face: Enum.NormalId, tiles: number?): Panel
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(1, 1, 0.05)
	part.CFrame = away
	part.Parent = folder
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Panel"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(1024, 1024)
	gui.LightInfluence = 0
	gui.Brightness = 1.4
	gui.MaxDistance = 6000
	gui.Enabled = false
	gui.Adornee = part
	gui.Parent = part
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Image = Assets.Images[image] or ""
	if tiles then
		label.ScaleType = Enum.ScaleType.Tile
		label.TileSize = UDim2.fromScale(1 / tiles, 1 / tiles)
	end
	label.Parent = gui
	return { Part = part, Gui = gui, Image = label }
end

function Cosmos.show(panel: Panel, at: CFrame?, size: number, clear: number, color: Color3?)
	panel.Gui.Enabled = at ~= nil and clear < 0.995
	if not at then
		Mover.put(panel.Part, away)
		return
	end
	panel.Part.Size = if panel.Gui.Face == Enum.NormalId.Top then Vector3.new(size, 0.05, size) else Vector3.new(size, size, 0.05)
	panel.Image.ImageTransparency = clear
	panel.Image.ImageColor3 = color or WHITE
	Mover.put(panel.Part, at)
end

local function build()
	if ground then
		return
	end
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Material = Enum.Material.SmoothPlastic
	part.Reflectance = 0.16
	part.Color = Util.hex("120b46")
	part.CFrame = away
	part.Parent = folder
	ground = part
	ring, inner = Cosmos.panel("Hoop", Enum.NormalId.Top), Cosmos.panel("Hoop", Enum.NormalId.Top)
	stars = Cosmos.panel("StarFloor", Enum.NormalId.Top, 9)
end

local function dress(name: string)
	theme = Themes[name]
	table.clear(faces)
	if theme.Faces then
		for key, image in theme.Faces do
			faces[key] = image
		end
	else
		local picture = theme.Sky :: string
		for _, key in SIDES do
			faces[key] = picture
		end
		faces.SkyboxUp, faces.SkyboxDn = picture .. "Up", "SkyStarDn"
	end
	ground.Color, ground.Reflectance = Util.hex(theme.Floor), theme.Shine or 0
	local tile = theme.Tile
	if tile then
		stars.Image.Image = Assets.Images[tile.Image] or ""
		stars.Image.TileSize = UDim2.fromScale(1 / tile.Count, 1 / tile.Count)
	end
end

function Cosmos.pictures(name: string): { string }
	local row, list = Themes[name], {}
	if row.Faces then
		for _, image in row.Faces do
			table.insert(list, Assets.Images[image])
		end
	else
		table.insert(list, Assets.Images[row.Sky :: string])
		table.insert(list, Assets.Images[row.Sky :: string .. "Up"])
	end
	return list
end

function Cosmos.open(name: string?)
	build()
	if Cosmos.On then
		return
	end
	Sky.settle()
	dress(name or "Star")
	Cosmos.On = true
	night, level = false, -1
	for group, item in holders do
		kept[group] = {}
		for key in (theme :: any)[group] do
			kept[group][key] = (item :: any)[key]
		end
	end
	for key in faces do
		sky[key] = (dome :: any)[key]
	end
end

local function hang(on: boolean)
	if night ~= on then
		night = on
		for key, name in faces do
			(dome :: any)[key] = if on then Assets.Images[name] or sky[key] else sky[key]
		end
	end
end

function Cosmos.dusk(k: number)
	if not Cosmos.On then
		return
	end
	hang(k > 0.42)
	if math.abs(k - level) < 0.002 then
		return
	end
	level = k
	for group, item in holders do
		for key, goal in (theme :: any)[group] do
			local from = kept[group][key];
			(item :: any)[key] = if typeof(goal) == "Color3" then from:Lerp(goal, k) else from + (goal - from) * k
		end
	end
end

function Cosmos.swap(name: string)
	if not Cosmos.On or theme == Themes[name] then
		return
	end
	hang(false)
	dress(name)
	for group, item in holders do
		for key in (theme :: any)[group] do
			if kept[group][key] == nil then
				kept[group][key] = (item :: any)[key]
			end
		end
	end
	for key in faces do
		sky[key] = sky[key] or (dome :: any)[key]
	end
	Cosmos.show(stars, nil, 1, 1)
	level = -1
	Cosmos.dusk(1)
end

function Cosmos.spread(at: CFrame, size: number, color: Color3)
	local wide = math.min(size, WIDEST)
	local shown = wide > 1
	ground.Size = Vector3.new(0.4, math.max(wide, 1), math.max(wide, 1))
	Mover.put(ground, if shown then at * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.pi / 2) else away)
	local edge = math.clamp((wide - WIDEST * 0.6) / (WIDEST * 0.4), 0, 1)
	Cosmos.show(ring, if shown then at * CFrame.new(0, 0.95, 0) else nil, wide * 1.16, edge, color)
	Cosmos.show(inner, if shown then at * CFrame.new(0, 0.85, 0) else nil, wide * 0.93, 0.35 + edge * 0.65, WHITE)
	Cosmos.show(stars, if wide > 60 then at * CFrame.new(0, 0.7, 0) else nil, wide * 0.7, 0.15)
end

function Cosmos.floor(at: CFrame?, slide: number?)
	ground.Size = Vector3.new(0.4, WIDEST, WIDEST)
	Mover.put(ground, if at then at * CFrame.new(0, -0.2, 0) * CFrame.Angles(0, 0, math.pi / 2) else away)
	local tile = theme.Tile
	if tile then
		Cosmos.show(stars, if at then at * CFrame.new(slide or 0, 0.05, 0) else nil, WIDEST * 0.7, tile.Clear, Util.hex(tile.Color))
	end
end

function Cosmos.close()
	if not Cosmos.On then
		return
	end
	Cosmos.dusk(0)
	hang(false)
	Cosmos.On = false
	for group, item in holders do
		for key, value in kept[group] do
			(item :: any)[key] = value
		end
	end
	Mover.put(ground, away)
	for _, panel in { ring, inner, stars } do
		Cosmos.show(panel, nil, 1, 1)
	end
end

return Cosmos
