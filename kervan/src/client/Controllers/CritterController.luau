-- Scorpions as each player sees them (8d2), animated here by writing their Motor6D Transforms: the six legs scuttle
-- in two alternating triplets as fast as it moves, the claws open and snap, the tail sways and whips down when it
-- stings. A camel that is cut or stung flinches with a red puff and a groan.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local ScorpionRig = require(Shared.ScorpionRig)
local Dust = require(script.Parent.Dust)
local SoundController = require(script.Parent.SoundController)

local player = Players.LocalPlayer

local CritterController = {}

type Critter = {
	model: Model,
	root: BasePart,
	motors: { [string]: Motor6D },
	phase: number,
	speed: number,
	sting: number,
	stingT: number,
	dead: number,
	seed: number,
}
local critters: { [Model]: Critter } = {}

local function approach(a: number, b: number, rate: number, dt: number): number
	return a + (b - a) * math.min(1, rate * dt)
end

local function track(model: Model)
	if critters[model] or model:GetAttribute("Enemy") ~= "Scorpion" then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local motors: { [string]: Motor6D } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			motors[d.Name] = d
		end
	end
	critters[model] = {
		model = model,
		root = root,
		motors = motors,
		phase = math.random() * math.pi * 2,
		speed = 0,
		sting = (model:GetAttribute("Sting") :: number?) or 0,
		stingT = 0,
		dead = 0,
		seed = math.random() * 10,
	}
end

local function set(c: Critter, name: string, cf: CFrame)
	local m = c.motors[name]
	if m then
		m.Transform = cf
	end
end

-- the pose for one frame; pure so the tests can call it
function CritterController.pose(speed: number, phase: number, t: number, strike: number, dead: number, chase: boolean)
	local out: { [string]: CFrame } = {}
	local amp = math.clamp(speed / 8, 0, 1) * (1 - dead)
	for side, s in { L = -1, R = 1 } do
		for i = 1, 3 do
			local off = (if (i % 2 == 1) == (side == "L") then 0 else math.pi) + i * 0.4
			local sw = math.sin(phase + off) * 0.45 * amp
			local lift = math.max(0, math.sin(phase + off + math.pi / 2)) * 0.35 * amp
			out["Leg" .. side .. i] = CFrame.Angles(0, sw, s * (lift - dead * 0.7))
		end
	end
	local snap = math.max(0, math.sin(t * (if chase then 7 else 2.2))) ^ 4
	for side, s in { L = -1, R = 1 } do
		out["Arm" .. side] = CFrame.Angles(-0.1 * snap - dead * 0.3, s * (0.15 * math.sin(t * 1.3) + (if chase then 0.2 else 0)), 0)
		out["Jaw" .. side] = CFrame.Angles(0, s * (0.5 - 0.5 * snap), 0)
	end
	local sway = math.sin(t * 1.6) * 0.12 * (1 - dead)
	for i = 1, ScorpionRig.TAIL do
		local curl = (if chase then 0.12 else 0) - strike * (if i <= 2 then -0.35 else 0.55) - dead * 0.35
		out["Tail" .. i] = CFrame.Angles(curl, sway * (0.4 + i * 0.15), 0)
	end
	out.Body = CFrame.new(0, -dead * 0.25 + math.abs(math.sin(phase * 2)) * 0.03 * amp, 0) * CFrame.Angles(0, 0, dead * 0.2)
	return out
end

local function animate(c: Critter, dt: number, t: number)
	local st = (c.model:GetAttribute("State") :: string?) or "Wait"
	local v = c.root.AssemblyLinearVelocity
	c.speed = approach(c.speed, Vector3.new(v.X, 0, v.Z).Magnitude, 10, dt)
	c.dead = approach(c.dead, if st == "Dead" then 1 else 0, 6, dt)
	c.phase = (c.phase + dt * (1.5 + c.speed * 0.9) * math.pi * 2) % (math.pi * 2)
	local n = (c.model:GetAttribute("Sting") :: number?) or 0
	if n ~= c.sting then
		c.sting = n
		c.stingT = 0.4
	end
	c.stingT = math.max(0, c.stingT - dt)
	local strike = if c.stingT > 0 then math.sin((1 - c.stingT / 0.4) * math.pi) else 0
	for name, cf in CritterController.pose(c.speed, c.phase, t + c.seed, strike, c.dead, st == "Chase") do
		set(c, name, cf)
	end
end

local watched: { [Model]: boolean } = {}

local function watchCamel(model: Model)
	if watched[model] then
		return
	end
	watched[model] = true
	model:GetAttributeChangedSignal("Hurt"):Connect(function()
		local root = model:FindFirstChild("Root") :: BasePart?
		if not root then
			return
		end
		Dust.hit(root.Position + Vector3.new(0, -1, 0), Color3.fromRGB(150, 40, 32))
		local mine = model:GetAttribute("OwnerId") == player.UserId
		SoundController.playAt(root, "grunt", if mine then 0.7 else 0.4, nil, 0.8)
	end)
end

function CritterController.start()
	if not Config.isJourney() then
		return
	end
	task.spawn(function()
		local folder = Workspace:WaitForChild("Enemies", 30)
		if folder then
			folder.ChildAdded:Connect(function(m)
				if m:IsA("Model") then
					task.defer(track, m)
				end
			end)
			folder.ChildRemoved:Connect(function(m)
				critters[m :: Model] = nil
			end)
			for _, m in folder:GetChildren() do
				if m:IsA("Model") then
					track(m)
				end
			end
		end
	end)
	task.spawn(function()
		local camels = Workspace:WaitForChild("Camels", 30)
		if camels then
			camels.ChildAdded:Connect(function(m)
				if m:IsA("Model") then
					watchCamel(m)
				end
			end)
			camels.ChildRemoved:Connect(function(m)
				watched[m :: Model] = nil
			end)
			for _, m in camels:GetChildren() do
				if m:IsA("Model") then
					watchCamel(m)
				end
			end
		end
	end)
	RunService.PreSimulation:Connect(function(dt)
		local t = os.clock()
		local cam = Workspace.CurrentCamera
		for model, c in critters do
			if not model.Parent then
				critters[model] = nil
			elseif (c.root.Position - cam.CFrame.Position).Magnitude < 160 then
				animate(c, dt, t)
			end
		end
	end)
end

return CritterController
