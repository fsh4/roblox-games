--!strict
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

type Item = { Part: BasePart, Box: CFrame, Half: Vector3, Now: number, Goal: number }

local Veil = {}
local me = Players.LocalPlayer
local CROWN = { Oak = 0.24, Cherry = 0.24, Autumn = 0.2, Pine = 0.12 }
local SOLID = { Bush = true, Rock = true, Mushroom = true, ShopGloves = true, ShopTrade = true, LedgerBest = true, LedgerPen = true, LedgerLuck = true, Barn = true, Windmill = true, GiantTree = true, Podium = true }
local CLEAR = 0.78
local items: { Item } = {}
local wait = 0

function Veil.start(root: Instance)
	for _, part in root:GetChildren() do
		if part:IsA("BasePart") then
			local lift = (CROWN :: any)[part.Name]
			if lift or (SOLID :: any)[part.Name] then
				local size = part.Size
				local low = size.Y * (lift or 0)
				table.insert(items, {
					Part = part,
					Box = part.CFrame * CFrame.new(0, low / 2, 0),
					Half = Vector3.new(size.X * 0.44, (size.Y - low) * 0.48, size.Z * 0.44),
					Now = 0,
					Goal = 0,
				})
			end
		end
	end
end

local function crosses(item: Item, from: Vector3, to: Vector3): boolean
	local a, b = item.Box:PointToObjectSpace(from), item.Box:PointToObjectSpace(to)
	local d, h = b - a, item.Half
	local enter: number, leave: number = 0, 1
	for _, row in { Vector3.new(a.X, d.X, h.X), Vector3.new(a.Y, d.Y, h.Y), Vector3.new(a.Z, d.Z, h.Z) } do
		local at: number, step: number, half: number = row.X, row.Y, row.Z
		if math.abs(step) < 1e-4 then
			if math.abs(at) > half then
				return false
			end
		else
			local one, two = (-half - at) / step, (half - at) / step
			enter = math.max(enter, math.min(one, two))
			leave = math.min(leave, math.max(one, two))
		end
	end
	return enter < leave
end

function Veil.step(dt: number)
	wait -= dt
	if wait <= 0 then
		wait = 0.1
		local character = me.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
		local to = if root then root.CFrame.Position + Vector3.new(0, 0.6, 0) else eye
		if (to - eye).Magnitude > 60 then
			to = eye
		end
		for _, item in items do
			local near = (item.Box.Position - eye).Magnitude < item.Half.Magnitude + 40
			item.Goal = if near and crosses(item, eye, to) then CLEAR else 0
		end
	end
	for _, item in items do
		if item.Now ~= item.Goal then
			local gap = item.Goal - item.Now
			item.Now = if math.abs(gap) < 0.02 then item.Goal else item.Now + gap * (1 - math.exp(-dt * 12))
			item.Part.Transparency = item.Now
		end
	end
end

return Veil
