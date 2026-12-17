--!strict
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Dust = {}

local SAND = Color3.fromRGB(214, 180, 132)
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local GRAIN = "rbxasset://textures/particles/sparkles_main.dds"

local holder: Folder? = nil

local function folder(): Folder
	local f = holder
	if f and f.Parent then
		return f
	end
	local n = Instance.new("Folder")
	n.Name = "DustFx"
	n.Parent = Workspace
	holder = n
	return n
end

local function anchor(pos: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "Dust"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(pos)
	p.Parent = folder()
	return p
end

function Dust.emitter(parent: Instance, kind: "kick" | "puff" | "ring" | "grains"): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.LightEmission = 0
	e.LightInfluence = 1
	e.Color = ColorSequence.new(SAND)
	e.Texture = SMOKE
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-40, 40)
	if kind == "kick" then
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.6) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.7, 1.2)
		e.Speed = NumberRange.new(2, 5)
		e.SpreadAngle = Vector2.new(50, 50)
		e.Acceleration = Vector3.new(0, 1.5, 0)
		e.Drag = 3
		e.EmissionDirection = Enum.NormalId.Top
	elseif kind == "puff" then
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 2.2) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.5, 0.9)
		e.Speed = NumberRange.new(3, 6)
		e.SpreadAngle = Vector2.new(70, 70)
		e.Drag = 5
		e.EmissionDirection = Enum.NormalId.Top
	elseif kind == "ring" then
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1.8) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.45, 0.8)
		e.Speed = NumberRange.new(7, 11)
		e.SpreadAngle = Vector2.new(180, 6)
		e.Drag = 7
		e.Acceleration = Vector3.new(0, 1, 0)
		e.EmissionDirection = Enum.NormalId.Front
	else
		e.Texture = GRAIN
		e.Size = NumberSequence.new(0.12)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.35, 0.6)
		e.Speed = NumberRange.new(6, 10)
		e.SpreadAngle = Vector2.new(35, 35)
		e.Acceleration = Vector3.new(0, -40, 0)
		e.Color = ColorSequence.new(SAND:Lerp(Color3.new(0.5, 0.4, 0.3), 0.3))
		e.EmissionDirection = Enum.NormalId.Top
		e.Rotation = NumberRange.new(0)
		e.RotSpeed = NumberRange.new(0)
	end
	e.Parent = parent
	return e
end

-- a short burst at a ground point; size 1 is a dropped bag, 0.5 a pickup
function Dust.burst(pos: Vector3, size: number)
	local p = anchor(pos)
	local ring = Dust.emitter(p, "ring")
	local puff = Dust.emitter(p, "puff")
	local grains = Dust.emitter(p, "grains")
	ring.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4 * size), NumberSequenceKeypoint.new(1, 2 * size) })
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * size), NumberSequenceKeypoint.new(1, 2.4 * size) })
	ring:Emit(math.floor(10 + 8 * size))
	puff:Emit(math.floor(3 + 4 * size))
	grains:Emit(math.floor(8 + 10 * size))
	task.delay(1.5, function()
		p:Destroy()
	end)
end

-- a running foot on sand: a faint puff behind the heel
function Dust.step(pos: Vector3)
	local p = anchor(pos)
	local puff = Dust.emitter(p, "puff")
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1.1) })
	puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) })
	puff.Speed = NumberRange.new(1, 2.5)
	puff:Emit(2)
	task.delay(1, function()
		p:Destroy()
	end)
end

-- v22: a small warm glint where something was picked up or put away (pos in the world)
function Dust.glint(pos: Vector3, color: Color3?)
	local p = anchor(pos)
	local e = Dust.emitter(p, "grains")
	e.Color = ColorSequence.new(color or Color3.fromRGB(255, 214, 120))
	e.LightEmission = 0.8
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0) })
	e.Speed = NumberRange.new(4, 8)
	e.Acceleration = Vector3.new(0, -8, 0)
	e.SpreadAngle = Vector2.new(60, 60)
	e.Lifetime = NumberRange.new(0.4, 0.7)
	e:Emit(14)
	task.delay(1, function()
		p:Destroy()
	end)
end

-- a blow landing: a quick puff and a few flecks
function Dust.hit(pos: Vector3, color: Color3?)
	local p = anchor(pos)
	local puff = Dust.emitter(p, "puff")
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1.4) })
	puff.Lifetime = NumberRange.new(0.25, 0.4)
	puff:Emit(4)
	local fleck = Dust.emitter(p, "grains")
	fleck.Color = ColorSequence.new(color or Color3.fromRGB(150, 40, 32))
	fleck:Emit(8)
	task.delay(1, function()
		p:Destroy()
	end)
end

-- the server places a dropped thing on the ground; here it falls the last bit and settles
function Dust.fall(model: Model, height: number, landed: (() -> ())?)
	local home = model:GetPivot()
	local t0 = os.clock()
	local fallTime = math.sqrt(2 * height / 120)
	local done = false
	local conn: RBXScriptConnection
	conn = RunService.PreRender:Connect(function()
		if not model.Parent then
			conn:Disconnect()
			return
		end
		local t = os.clock() - t0
		local y, sq = 0, 1
		if t < fallTime then
			y = height - 60 * t * t
		else
			if not done then
				done = true
				if landed then
					landed()
				end
			end
			local k = (t - fallTime) / 0.32
			if k >= 1 then
				model:PivotTo(home)
				conn:Disconnect()
				return
			end
			y = math.abs(math.sin(k * math.pi)) * 0.35 * (1 - k)
			sq = 1 - 0.12 * math.sin(k * math.pi * 2) * (1 - k)
		end
		local tilt = math.max(0, 1 - t / (fallTime + 0.2)) * 0.25
		model:PivotTo(home * CFrame.new(0, y, 0) * CFrame.Angles(tilt, 0, tilt * 0.6) * CFrame.new(0, (sq - 1) * 0.3, 0))
	end)
end

return Dust
