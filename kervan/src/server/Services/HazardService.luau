-- Thorn scrub (8d2): the plan says where every thorn bush stands, so twice a second each moving camel is checked
-- against them; a camel pushed through one is cut (CamelService.hurt), at most once per bush every few seconds.
-- The scorpions that also wound camels live with the other creatures in EnemyService.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Journey = require(Shared.Journey)
local Needs = require(Shared.Needs)

local HazardService = {}
HazardService.THORN_WOUND = 7
HazardService.THORN_COOL = 2.5
HazardService.MIN_SPEED = 2.5

local CamelService, JourneyService
local S = { plan = nil, thorns = {}, cool = {} }
HazardService.state = S

-- where the thorn bushes are: { pos, r } from a plan
function HazardService.thornsOf(plan)
	local out = {}
	for _, p in plan.places do
		if p.kind == "Thorns" then
			table.insert(out, { pos = Vector3.new(p.x, 0, p.z), r = Journey.THORN_RADIUS[p.variant] or 2.6 })
		end
	end
	return out
end

local function thorns()
	local plan = JourneyService and JourneyService.state and JourneyService.state.plan
	if plan and plan ~= S.plan then
		S.plan = plan
		S.thorns = HazardService.thornsOf(plan)
	end
	return S.thorns
end

-- one camel against the thorns; returns how many bushes cut it now
function HazardService.checkCamel(model, list, now: number): number
	local root = model:FindFirstChild("Root") :: BasePart?
	if not root then
		return 0
	end
	local v = root.AssemblyLinearVelocity
	if Vector3.new(v.X, 0, v.Z).Magnitude < HazardService.MIN_SPEED and model:GetAttribute("ForceMoving") ~= true then
		return 0
	end
	local at = Vector3.new(root.Position.X, 0, root.Position.Z)
	local cool = S.cool[model]
	if not cool then
		cool = {}
		S.cool[model] = cool
	end
	local cuts = 0
	for i, t in list do
		if (t.pos - at).Magnitude < t.r and (cool[i] or 0) <= now then
			cool[i] = now + HazardService.THORN_COOL
			local room = Needs.THORN_MAX - (model:GetAttribute("Wound") or 0)
			if room > 0 then
				cuts += 1
				CamelService.hurt(model, math.min(HazardService.THORN_WOUND, room), "Thorns")
			end
		end
	end
	return cuts
end

function HazardService.step()
	local list = thorns()
	if #list == 0 or not CamelService then
		return
	end
	local now = os.clock()
	for model in CamelService.camels do
		if model.Parent and model:GetAttribute("Ambient") ~= true then
			HazardService.checkCamel(model, list, now)
		end
	end
	for model in S.cool do
		if not model.Parent then
			S.cool[model] = nil
		end
	end
end

function HazardService.start()
	if not Config.isJourney() then
		return
	end
	CamelService = require(script.Parent.CamelService)
	JourneyService = require(script.Parent.JourneyService)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.5 then
			acc = 0
			HazardService.step()
		end
	end)
end

return HazardService
