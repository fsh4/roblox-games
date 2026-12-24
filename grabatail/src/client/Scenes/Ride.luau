--!strict
local Workspace = game:GetService("Workspace")

local Films = require(script.Parent.Films)
local Mover = require(script.Parent.Parent.Mover)
local Signs = require(script.Parent.Parent.Signs)

local away = CFrame.new(0, -4000, 0)
local CLEAR = 60
local GLIDE = 34

local Scene = {}

function Scene.Start(cast: any, mode: Films.Mode): any
	local camera = Workspace.CurrentCamera :: Camera
	local spot = cast.Root.Position
	local low = CFrame.new(spot.X, 0, spot.Z)
	local s = Films.start({ Name = cast.Name, Variant = cast.Variant, Low = low, Character = cast.Character, From = camera.CFrame, Fov = camera.FieldOfView, Mode = mode })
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
	local rope: { [BasePart]: CFrame } = {}
	for _, part in cast.Rope.Parts do
		rope[part], kept[part] = part.CFrame, part.CFrame
	end
	for _, part in cast.Beast.Folder:GetDescendants() do
		if part:IsA("BasePart") then
			kept[part] = part.CFrame
		end
	end
	local from, gone = cast.Beast.Spot, 0
	s.Coast = function(k: number, dt: number): Vector3
		local speed = GLIDE * (1 - k) ^ 1.6 + 5
		gone += speed * dt
		local shift = Vector3.new(0, 0, -gone)
		cast.Beast:pose(from + shift, speed, 0, 0, dt)
		for part, at in rope do
			if at.Position.Y > -1000 then
				Mover.put(part, at + shift)
			end
		end
		return spot + shift
	end
	s.Vanish = function()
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
	Films.step(s, t, dt)
end

function Scene.Stop(s: any)
	s.Return()
	Signs.hush(nil)
	Films.stop(s)
end

return Scene
