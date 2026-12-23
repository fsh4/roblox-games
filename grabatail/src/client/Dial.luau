--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Swing = require(Shared.Swing)
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Mover = require(script.Parent.Mover)
local Signs = require(script.Parent.Signs)
local Theme = require(script.Parent.UI.Theme)

local Dial = { Heat = { Util.hex("a6f24a"), Util.hex("ffd23c"), Util.hex("ff5fa2") } }

local W, H, UNIT = 13, 13.6, 5.3 / 500
local TURN, LONG, EYE = 62, 190, 100
local LIDS = { "Shut", "Half", "Wide" }
local CELLS: { [string]: number } = { Ball = 0, Pupil = 1, Shut = 2, Half = 3, Wide = 4, Mad = 5 }
local RISE = 1.5
local STAY, SHUT = 0.36, 0.12

local gui = Signs.bill(Vector3.new(0, -4000, 0), W, H, 400, Workspace, 1)
gui.Name = "Dial"
gui.AlwaysOnTop = true
gui.Enabled = false

local clock, kick, left = 0, 0, 0
local verdict: string? = nil
local last = { X = 0, Level = 1, At = Vector3.zero }

local function piece(x: number, y: number, w: number, h: number, order: number): ImageLabel
	local item = Instance.new("ImageLabel")
	item.BackgroundTransparency = 1
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.Image = Assets.Images.Dial or ""
	item.ImageRectOffset = Vector2.new(x, y)
	item.ImageRectSize = Vector2.new(w, h)
	item.ZIndex = order
	item.Parent = gui
	return item
end

local function put(item: GuiObject, x: number, y: number, w: number, h: number)
	item.Position = UDim2.fromScale(0.5 + x * UNIT / W, 0.5 + y * UNIT / H)
	item.Size = UDim2.fromScale(w * UNIT / W, h * UNIT / H)
end

local function cell(item: ImageLabel, name: string, mirror: boolean?)
	local index = CELLS[name]
	local x, y = 628 + index % 3 * 130, 560 + index // 3 * 130
	item.ImageRectOffset = Vector2.new(if mirror then x + 128 else x, y)
	item.ImageRectSize = Vector2.new(if mirror then -128 else 128, 128)
end

local fan = piece(0, 0, 960, 544, 1)
local hot = piece(0, 560, 448, 336, 2)
local needle = piece(460, 560, 150, 456, 3)

type Eye = { Side: number, Ball: ImageLabel, Pupil: ImageLabel, Lid: ImageLabel }
local eyes: { Eye } = {}
for _, side in { -1, 1 } do
	local eye = { Side = side, Ball = piece(0, 0, 128, 128, 4), Pupil = piece(0, 0, 128, 128, 5), Lid = piece(0, 0, 128, 128, 6) }
	cell(eye.Ball, "Ball")
	cell(eye.Pupil, "Pupil")
	table.insert(eyes, eye)
end
local times = Signs.line(gui, 0, 0.1, Theme.White)
times.AnchorPoint = Vector2.new(0.5, 0.5)

local function draw(size: number)
	local x, level = last.X, last.Level
	local angle = math.rad(x * TURN)
	local swell = 1 + kick * 0.22
	put(fan, 0, 246 * size, 960 * size, 544 * size)
	put(hot, 0, (170 + 168) * size, 448 * size, 336 * size)
	put(needle, math.sin(angle) * LONG * size, math.cos(angle) * LONG * size, 150 * size, 456 * size)
	needle.Rotation = -x * TURN
	hot.Visible = math.abs(x) < Swing.Perfect
	local lid = if verdict == "Slip" or verdict == "Late" then "Mad" elseif verdict then "Wide" else LIDS[level]
	local wide = 150 * size * swell
	for _, eye in eyes do
		local ex, ey = eye.Side * EYE * size, -84 * size
		put(eye.Ball, ex, ey, wide, wide)
		put(eye.Pupil, ex + x * 13 * size, ey + 6 * size, wide * (if verdict and lid == "Wide" then 0.7 else 1), wide * (if verdict and lid == "Wide" then 0.7 else 1))
		put(eye.Lid, ex, ey, wide, wide)
		eye.Pupil.Visible = lid ~= "Shut"
		cell(eye.Lid, lid, eye.Side > 0)
	end
	local tone = Dial.Heat[level]
	times.Text = "x" .. level
	times.TextColor3 = tone
	put(times, 0, -(212 + kick * 20) * size, 500 * size, (92 + level * 14) * size * swell)
end

function Dial.pulse()
	kick = 1
end

function Dial.verdict(kind: string)
	verdict = kind
	left = STAY
	kick = 1
end

function Dial.show(at: Vector3, x: number, level: number, tint: Color3, dt: number)
	clock += dt
	kick = math.max(0, kick - dt * 4)
	verdict = nil
	last.X, last.Level, last.At = x, level, at
	gui.Enabled = true
	needle.ImageColor3 = tint
	for _, eye in eyes do
		eye.Lid.ImageColor3 = tint
	end
	draw(1)
	local shake = if level == 3 then 0.05 else 0
	Mover.put(gui.Adornee :: BasePart, CFrame.new(at + Vector3.new(math.sin(clock * 61) * shake, RISE + math.cos(clock * 53) * shake, 0)))
end

function Dial.hide(dt: number?)
	if not gui.Enabled then
		return
	end
	if not dt or not verdict or left <= 0 then
		gui.Enabled = false
		verdict = nil
		return
	end
	left -= dt
	kick = math.max(0, kick - dt * 5)
	draw(if left < SHUT then math.max(left, 0) / SHUT else 1 + kick * 0.14)
end

return Dial
