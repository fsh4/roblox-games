--!strict
local Workspace = game:GetService("Workspace")

local Films = require(script.Parent.Films)
local Mover = require(script.Parent.Parent.Mover)
local Signs = require(script.Parent.Parent.Signs)

local away = CFrame.new(0, -4000, 0)
local CLEAR = 46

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
	Films.step(s, t, dt)
end

function Scene.Stop(s: any)
	s.Return()
	Signs.hush(nil)
	Films.stop(s)
end

return Scene
