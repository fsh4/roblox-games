--!strict
local Workspace = game:GetService("Workspace")

local GiantWhale = require(script.Parent.GiantWhale)
local Mover = require(script.Parent.Parent.Mover)
local Signs = require(script.Parent.Parent.Signs)

local SHOTS = { { "Grab", 0.72 }, { "Turn", 0.85 }, { "Rise", 0.75 }, { "Draw", 1.25 }, { "Wake", 0.75 }, { "Face", 1.1 }, { "Leap", 1.75 }, { "Tail", 1.1 }, { "Plunge", 0.95 }, { "Back", 0.9 } }
local away = CFrame.new(0, -4000, 0)
local CLEAR = 46
local length = 0
for _, row in SHOTS :: { { any } } do
	length += row[2]
end

local Scene = { Length = length, Shots = SHOTS }

function Scene.Start(cast: any): any
	local camera = Workspace.CurrentCamera :: Camera
	local spot = cast.Root.Position
	local low = CFrame.new(spot.X, 0, spot.Z)
	local s = GiantWhale.start({
		Name = cast.Name, Variant = cast.Variant, Low = low, At = low * CFrame.new(0, GiantWhale.High, 0), Character = cast.Character, From = camera.CFrame, Fov = camera.FieldOfView, Shots = SHOTS :: any,
	})
	s.Root, s.Held = cast.Root, cast.Pose
	local kept: { [BasePart]: CFrame } = {}
	local road = Workspace:FindFirstChild("Road")
	local things = road and road:FindFirstChild("Things")
	local herd = Workspace:FindFirstChild("Herd")
	for _, folder in { things, herd } :: { Instance } do
		for _, part in folder:GetDescendants() do
			if part:IsA("BasePart") and not part:IsDescendantOf(cast.Beast.Folder) and (part.CFrame.Position - spot).Magnitude < CLEAR then
				kept[part] = part.CFrame
				Mover.put(part, away)
			end
		end
	end
	Signs.hush(cast.Beast.Folder)
	s.Vanish = function()
		for _, part in cast.Rope.Parts do
			kept[part] = part.CFrame
		end
		for _, part in cast.Beast.Folder:GetDescendants() do
			if part:IsA("BasePart") then
				kept[part] = part.CFrame
			end
		end
		for part, at in kept do
			if at.Position.Y > -1000 then
				Mover.put(part, away)
			end
		end
	end
	s.Return = function()
		for part, at in kept do
			Mover.put(part, at)
		end
		table.clear(kept)
	end
	cast.Beast:face("Wake")
	return s
end

function Scene.Step(s: any, t: number, dt: number)
	GiantWhale.step(s, t, dt)
end

function Scene.Stop(s: any)
	s.Return()
	Signs.hush(nil)
	GiantWhale.stop(s)
end

return Scene
