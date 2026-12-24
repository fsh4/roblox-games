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

local W, H, UNIT = 13, 9.4, 5.3 / 500
local LONG, HOVER, DIP = 430, -112, 74
local LEAN, SQUASH = 11, 0.16
local RISE = 2.1
local STAY, SHUT = 0.36, 0.12

local gui = Signs.bill(Vector3.new(0, -4000, 0), W, H, 400, Workspace, 1)
gui.Name = "Dial"
gui.AlwaysOnTop = true
gui.Enabled = false

local clock, kick, left = 0, 0, 0
local verdict: string? = nil
local last = { X = 0, Level = 1, Drift = 0 }
local BAD = Util.hex("ffb3a6")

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

local bar = piece(0, 0, 960, 200, 1)
local hot = piece(0, 210, 400, 200, 2)
local glove = piece(0, 420, 300, 340, 4)
local times = Signs.line(gui, 0, 0.1, Theme.White)
times.AnchorPoint = Vector2.new(0.5, 0.5)

local function draw(size: number)
	local x, level = last.X, last.Level
	local caught = verdict ~= nil
	local missed = verdict == "Slip" or verdict == "Late"
	local inside = math.abs(x) < Swing.Perfect
	put(bar, 0, 170 * size, 960 * size, 200 * size)
	put(hot, 0, 170 * size, 400 * size, 200 * size)
	hot.Visible = inside and not missed
	local press = if caught then 1 else 0
	local bob = math.sin(clock * (6 + level * 3)) * 7
	local flat = 1 - kick * SQUASH
	glove.ImageRectOffset = Vector2.new(if caught then 310 else 0, 420)
	glove.Rotation = if caught then 0 else -last.Drift * LEAN
	glove.ImageColor3 = if missed then BAD else Theme.White
	put(glove, x * LONG * size, (HOVER + 90 + press * DIP + bob * (1 - press)) * size, 270 * size * (2 - flat), 306 * size * flat)
	times.Text = "x" .. level
	times.TextColor3 = Theme.White
	times.Visible = not caught
	put(times, 0, 170 * size, 260 * size, (84 + level * 12) * size * (1 + kick * 0.3))
end

function Dial.pulse()
	kick = 1
end

function Dial.verdict(kind: string)
	verdict = kind
	left = STAY
	kick = 1
end

function Dial.show(at: Vector3, x: number, level: number, dt: number)
	clock += dt
	kick = math.max(0, kick - dt * 4)
	verdict = nil
	last.Drift += (math.clamp((x - last.X) / math.max(dt, 0.001) / 4, -1, 1) - last.Drift) * math.min(1, dt * 12)
	last.X, last.Level = x, level
	gui.Enabled = true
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
