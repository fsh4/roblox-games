-- Camel: model factory + the pure rules shared by server and client (unit tested in tests/step4_camel.luau)
local Config = require(script.Parent.Parent.Config)

local C = Config.CAMEL
local Camel = {}

Camel.DATA = {
	Ride = require(script.Parent.CamelRideData),
	Pack = require(script.Parent.CamelPackData),
}
Camel.CLIPS = require(script.Parent.CamelClips)

-- loops vs one-shots (a one-shot holds its last frame)
Camel.LOOP = {
	Idle = true, Walk = true, Trot = true, Gallop = true, Rest = true, Chew = true, Eat = true, Drink = true,
	Kneel = false, Rise = false, Look = false, Roar = false, Collapse = false,
}
-- stud/s at which each loop's legs match the ground; playback rate = speed / this (clamped)
Camel.STRIDE = { Walk = 10.5, Trot = 15.2, Gallop = 27.9 }
-- what a standing camel does now and then while it waits (client-side flavour, weights)
Camel.IDLE_VARIANTS = { { "Chew", 3 }, { "Look", 2 }, { "Eat", 2 }, { "Drink", 1 } }
-- gaits in which the body sits low (the saddle follows it down)
Camel.LOW = { Kneel = true, Rest = true, Collapse = true }

-- server model: one invisible collider + steering constraints (+ the saddle seat). The look is built on each client.
function Camel.build(kind: string, name: string?)
	local model = Instance.new("Model")
	model.Name = name or ("Camel" .. kind)
	model:SetAttribute("Camel", true)
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Gait", "Rest")
	model:SetAttribute("Fatigue", 0)
	model:SetAttribute("Tired", false)
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = C.COLLIDER
	root.Transparency = 1
	root.CanCollide = true
	root.CanQuery = true
	root.CanTouch = false
	root.CustomPhysicalProperties = PhysicalProperties.new(0.6, 0, 0, 100, 1) -- frictionless: constraints steer it
	root.CFrame = CFrame.new(0, C.COLLIDER.Y / 2, 0)
	root.Parent = model
	model.PrimaryPart = root
	local a0 = Instance.new("Attachment")
	a0.Name = "Drive"
	a0.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Name = "Move"
	lv.Attachment0 = a0
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.ForceLimitMode = Enum.ForceLimitMode.Magnitude
	lv.MaxForce = 4e5
	lv.PlaneVelocity = Vector2.zero
	lv.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Name = "Face"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = a0
	ao.Responsiveness = 30
	ao.MaxTorque = 1e8
	ao.CFrame = CFrame.identity
	ao.Parent = root
	local function addSeat(seatName: string, at: Vector3)
		local seat = Instance.new("Seat")
		seat.Name = seatName
		seat.Size = Vector3.new(2, 0.2, 2)
		seat.Transparency = 1
		seat.CanCollide = false
		seat.CanTouch = false -- only CamelService seats riders (after the camel kneels)
		seat.Massless = true
		seat.CFrame = CFrame.new(at + Vector3.new(0, 0.1, 0))
		seat:SetAttribute("CamelSeat", true)
		local w = Instance.new("Weld")
		w.Name = seatName .. "Weld"
		w.Part0 = root
		w.Part1 = seat
		w.C0 = root.CFrame:Inverse() * seat.CFrame
		w:SetAttribute("Base", w.C0)
		w.Parent = seat
		seat.Parent = model
	end
	if kind == "Ride" then
		addSeat("Saddle", C.SEAT)
		addSeat("Pillion", C.PILLION)
	end
	return model
end

-- the data of a camel in other colours (breeds: Progress.CAMELS[i].colors, codes as in the data's Colors)
function Camel.tinted(kind: string, colors: { [string]: string }?)
	local base = Camel.DATA[kind] or Camel.DATA.Ride
	if not colors then
		return base
	end
	local d = table.clone(base)
	d.Colors = table.clone(base.Colors)
	for k, v in colors do
		d.Colors[k] = v
	end
	return d
end

-- client look for a camel of this kind (needs RigVisual; required lazily so the server never loads it)
function Camel.visual(kind: string, colors: { [string]: string }?)
	local RigVisual = require(script.Parent.RigVisual)
	local v = RigVisual.new(Camel.tinted(kind, colors), C.COLLIDER.Y / 2, "Camel" .. kind .. "Look")
	local _, ring = v:Socket("head", C.LEAD_RING, "LeadRing")
	v.Ring = ring
	local _, back = v:Socket("body", C.LINE_BACK, "LineBack")
	v.Back = back
	return v
end

-- gait name for a horizontal speed (what clients animate, and what fatigue counts)
function Camel.gaitFor(speed: number): string
	if speed > (C.TROT + C.GALLOP) / 2 then
		return "Gallop"
	elseif speed > (C.WALK + C.TROT) / 2 then
		return "Trot"
	elseif speed > 1.2 then
		return "Walk"
	end
	return "Idle"
end

-- E2 fatigue: trot/gallop fill it, walking and standing empty it; full -> tired (forced walk) until it drops
function Camel.stepFatigue(st, dt: number, gait: string)
	if gait == "Gallop" then
		st.fatigue += 100 / C.GALLOP_TIME * dt * (st.mul or 1)
	elseif gait == "Trot" then
		st.fatigue += 100 / C.TROT_TIME * dt * (st.mul or 1)
	elseif gait == "Walk" then
		st.fatigue -= 100 / C.RECOVER_WALK * dt
	else
		st.fatigue -= 100 / C.RECOVER_REST * dt
	end
	st.fatigue = math.clamp(st.fatigue, 0, 100)
	if st.fatigue >= 100 then
		st.tired = true
	elseif st.tired and st.fatigue < C.TIRED_UNTIL then
		st.tired = false
	end
	return st
end

-- top speed a camel may use right now
function Camel.maxSpeed(tired: boolean): number
	return tired and C.WALK or C.GALLOP
end

-- AI speed for following: mode "lead" (halter) or "whistle"; d = horizontal distance to the target.
-- Brakes early (v = sqrt(2 a s)) so it stops at the gap instead of overshooting into the player.
function Camel.followSpeed(mode: string, d: number, tired: boolean): number
	local gap = mode == "whistle" and C.WHISTLE_GAP or C.LEAD_GAP
	if d <= gap then
		return 0
	end
	local want
	if mode == "whistle" then
		want = C.GALLOP
	else
		want = if d > 40 then C.GALLOP elseif d > 20 then C.TROT else C.WALK
	end
	if tired then
		want = math.min(want, C.WALK)
	end
	return math.min(want, math.sqrt(2 * C.ACCEL * 1.5 * (d - gap)) + 1)
end

-- katar: the place of a tied camel, one body length and a gap behind the camel in front (its Root CFrame)
function Camel.lineSlot(front: CFrame): Vector3
	local back = front.LookVector * -1
	local flatBack = Vector3.new(back.X, 0, back.Z)
	if flatBack.Magnitude < 0.01 then
		flatBack = Vector3.new(0, 0, 1)
	end
	return front.Position + flatBack.Unit * (C.COLLIDER.Z + C.LINE_GAP)
end

-- katar: how a tied camel moves toward its place. It matches the speed of the camel in front and closes
-- the gap; once past its place (the line stopped or backed up) it stands. Returns speed and the yaw to face
-- (nil = keep the current one).
function Camel.lineDrive(pos: Vector3, facing: Vector3, slot: Vector3, frontSpeed: number, tired: boolean): (number, number?)
	local to = Vector3.new(slot.X - pos.X, 0, slot.Z - pos.Z)
	local d = to.Magnitude
	local ahead = to:Dot(Vector3.new(facing.X, 0, facing.Z))
	local cap = if tired then C.WALK else C.GALLOP
	if ahead < 0 and d < 6 then
		return 0, nil
	end
	if d < 1 then
		return math.min(frontSpeed, cap), nil
	end
	local want = math.clamp(frontSpeed + d * 0.9 - 0.6, 0, cap)
	return want, math.atan2(-to.X, -to.Z)
end

-- turn `cur` (yaw radians) toward `want` by at most rate*dt
function Camel.turn(cur: number, want: number, maxStep: number): number
	local d = (want - cur + math.pi) % (2 * math.pi) - math.pi
	return cur + math.clamp(d, -maxStep, maxStep)
end

-- v38 small ledges (a town kerb, a step, a low wall, a crate): a camel walks up anything up to STEP studs high
-- instead of stopping at it. Returns the height of the ledge ahead, or nil when there is none it can take
Camel.STEP = 4.2
Camel.STEP_GAP = 0.35 -- seconds between two hops
function Camel.ledge(root: BasePart, fwd: Vector3, params: RaycastParams): number?
	local ws = workspace
	local size = C.COLLIDER
	local bottom = root.Position.Y - size.Y / 2
	local reach = size.Z / 2 + 1.8
	local base = Vector3.new(root.Position.X, bottom + 0.4, root.Position.Z)
	local hit = ws:Raycast(base, fwd * reach, params)
	if not hit or math.abs(hit.Normal.Y) > 0.5 then
		return nil
	end
	local p = hit.Position + fwd * 0.8
	local top = ws:Raycast(Vector3.new(p.X, bottom + Camel.STEP + 1, p.Z), Vector3.new(0, -(Camel.STEP + 1.3), 0), params)
	if not top or top.Normal.Y < 0.7 then
		return nil
	end
	local h = top.Position.Y - bottom
	if h < 0.6 or h > Camel.STEP then
		return nil
	end
	for _, up in { h + 0.6, h + size.Y * 0.7 } do
		if ws:Raycast(Vector3.new(root.Position.X, bottom + up, root.Position.Z), fwd * (reach + 1.5), params) then
			return nil
		end
	end
	return h
end

-- the hop up: just enough lift to clear the ledge; the plane drive carries the body on over it
function Camel.hop(root: BasePart, h: number)
	local v = root.AssemblyLinearVelocity
	if v.Y > 4 then
		return false
	end
	local up = math.sqrt(2 * workspace.Gravity * (h + 0.45))
	root.AssemblyLinearVelocity = Vector3.new(v.X, up, v.Z)
	return true
end

return Camel
