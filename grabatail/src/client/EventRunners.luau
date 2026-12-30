--!nonstrict
local Shared = game:GetService("ReplicatedStorage").Shared
local Worlds = require(Shared.Worlds)
local Road = require(Shared.Road)
local Store = require(script.Parent.Store)
local Out = {}
local finish = Worlds.List[2].From
local queue = {}
local fallback
local provider
function Out.road()
	if provider and Store.Profile and Store.Profile.Road then
		return provider()
	end
	fallback = fallback or Road.new(1)
	return fallback
end
function Out.add(model, at, start, speed, lane, pose, free)
	local parts = {}
	for _, o in model:GetDescendants() do
		if o:IsA("BasePart") then
			table.insert(parts, o)
		end
	end
	table.insert(queue, { model = model, at = at, start = start, speed = speed, lane = lane, pose = pose, free = free, parts = parts, elapsed = 0 })
end
local function fade(r, a)
	if r.alpha == a then
		return
	end
	r.alpha = a
	for _, p in r.parts do
		p.LocalTransparencyModifier = a
	end
end
function Out.step(dt, now, eye)
	if #queue == 0 then
		return
	end
	local road = Out.road()
	for i = #queue, 1, -1 do
		local r = queue[i]
		local age = math.max(0, now - r.start)
		local speed = r.speed
		local distance = speed * age
		local s = distance - r.at.Z
		if s >= finish or not r.model.Parent then
			fade(r, 0)
			r.free()
			table.remove(queue, i)
			continue
		end
		local frame
		if s < 0 then
			local u = math.clamp(distance / r.at.Z, 0, 1)
			local x = r.at.X + (r.lane - r.at.X) * (1 - (1 - u) ^ 2)
			frame = CFrame.lookAt(Vector3.new(x, 0, -s), Vector3.new(x + 2 * (r.lane - r.at.X) * (1 - u) / r.at.Z, 0, -s - 1))
		else
			local side = r.lane + 1.6 * math.sin(s * 0.024) * math.min(1, s / 70)
			frame = road:frame(s, side)
		end
		local d = (frame.Position - eye).Magnitude
		local alpha = math.clamp(math.max((d - 520) / 210, (s - finish + 140) / 140), 0, 1)
		r.elapsed += dt
		if alpha >= 1 then
			fade(r, 1)
		elseif r.alpha == 1 or d < 130 or r.elapsed >= (if d < 300 then 0.033 else 0.066) then
			r.pose(frame, math.min(r.elapsed, 0.1), age, speed)
			r.elapsed = 0
			fade(r, alpha)
		end
	end
end
function Out.start(getRoad)
	provider = getRoad
	game:GetService("RunService").PreSimulation:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if cam then
			Out.step(dt, workspace:GetServerTimeNow(), cam.CFrame.Position)
		end
	end)
end
return Out
