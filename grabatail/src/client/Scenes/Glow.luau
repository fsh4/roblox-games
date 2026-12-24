--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Util = require(Shared.Util)
local Vfx = require(script.Parent.Vfx)

export type Look = { Image: string, Color: string, Clear: number, Bright: number?, Speed: number?, Tile: number?, Taper: number?, Soft: boolean?, Front: number? }
type Item = { Beam: Beam, A: Attachment, B: Attachment, Clear: number, Taper: number, Color: string, Image: string, Used: boolean }

local Glow = {}
local items: { [string]: Item } = {}
local host: Part = nil :: any

local function make(): Item
	if not host then
		host = Instance.new("Part")
		host.Name = "Glow"
		host.Anchored = true
		host.CanCollide, host.CanTouch, host.CanQuery, host.CastShadow = false, false, false, false
		host.Transparency = 1
		host.Size = Vector3.one
		host.Parent = Workspace
	end
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a, b
	beam.FaceCamera = true
	beam.LightInfluence = 0
	beam.LightEmission = 1
	beam.Segments = 1
	beam.Enabled = false
	a.Parent, b.Parent, beam.Parent = host, host, host
	return { Beam = beam, A = a, B = b, Clear = -1, Taper = -1, Color = "", Image = "", Used = false }
end

local function paint(item: Item, look: Look, long: number)
	local beam = item.Beam
	if item.Image ~= look.Image then
		item.Image = look.Image
		beam.Texture = Vfx[look.Image] or ""
	end
	if item.Color ~= look.Color then
		item.Color = look.Color
		beam.Color = ColorSequence.new(Util.hex(look.Color))
	end
	local taper = look.Taper or 0
	if math.abs(item.Clear - look.Clear) > 0.004 or item.Taper ~= taper then
		item.Clear, item.Taper = look.Clear, taper
		beam.Transparency = if taper > 0
			then NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(taper, look.Clear), NumberSequenceKeypoint.new(1 - taper, look.Clear), NumberSequenceKeypoint.new(1, 1) })
			else NumberSequence.new(look.Clear)
	end
	beam.LightEmission = if look.Soft then 0.2 else 1
	beam.Brightness = look.Bright or 1
	beam.ZOffset = look.Front or 0
	beam.TextureSpeed = look.Speed or 0
	if look.Tile then
		beam.TextureMode, beam.TextureLength = Enum.TextureMode.Wrap, look.Tile
	else
		beam.TextureMode, beam.TextureLength = Enum.TextureMode.Stretch, 1
	end
	beam.Enabled = look.Clear < 0.99 and long > 0.01
	item.Used = true
end

function Glow.strip(key: string, from: Vector3, to: Vector3, wide: number, look: Look, thin: number?)
	local item = items[key]
	if not item then
		item = make()
		items[key] = item
	end
	item.A.CFrame, item.B.CFrame = CFrame.new(from), CFrame.new(to)
	item.Beam.Width0, item.Beam.Width1 = wide, thin or wide
	paint(item, look, (from - to).Magnitude)
end

function Glow.quad(key: string, at: Vector3, wide: number, high: number, spin: number, look: Look)
	local eye = (Workspace.CurrentCamera :: Camera).CFrame
	local up = eye.UpVector * math.cos(spin) + eye.RightVector * math.sin(spin)
	local flat = at - eye.Position
	if flat.Magnitude > 0.1 then
		up = (up - flat.Unit * up:Dot(flat.Unit)).Unit
	end
	Glow.strip(key, at - up * high / 2, at + up * high / 2, wide, look)
end

function Glow.sweep()
	for _, item in items do
		if not item.Used and item.Beam.Enabled then
			item.Beam.Enabled = false
		end
		item.Used = false
	end
end

function Glow.clear()
	for _, item in items do
		item.Beam.Enabled = false
		item.Used = false
	end
end

return Glow
