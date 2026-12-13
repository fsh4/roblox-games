-- Procedural poses for the shop merchant, layered over his clips: every frame in PreSimulation each joint's
-- freshly animated Transform is pre-multiplied by an offset that eases toward the current pose (reach up to the
-- top shelf, reach down to the lower one, hold an item before his chest, lean over the counter to set it down).
-- Works on Motor6D and AnimationConstraint joints alike (found by name).
local RunService = game:GetService("RunService")

local MerchantRig = {}
MerchantRig.__index = MerchantRig

local A = CFrame.Angles
MerchantRig.POSES = {
	rest = {},
	reachLow = { Waist = A(-0.38, 0, 0), RightShoulder = A(1.15, 0, 0.12), RightElbow = A(0.25, 0, 0), Neck = A(-0.25, 0, 0) },
	reachHigh = { Waist = A(0.12, 0, 0), RightShoulder = A(2.45, 0, 0.1), RightElbow = A(0.15, 0, 0), Neck = A(0.3, 0, 0) },
	hold = { RightShoulder = A(0.75, 0, 0.15), RightElbow = A(0.9, 0, 0), LeftShoulder = A(0.35, 0, -0.1), Neck = A(-0.1, 0, 0) },
	place = { Waist = A(-0.5, 0, 0), RightShoulder = A(1.05, 0, 0.1), RightElbow = A(0.2, 0, 0), LeftShoulder = A(0.5, 0, -0.1), Neck = A(-0.15, 0, 0) },
	present = { RightShoulder = A(0.55, 0, 0.35), RightElbow = A(0.5, 0, 0), LeftShoulder = A(0.55, 0, -0.35), LeftElbow = A(0.5, 0, 0) },
}

local NAMES = { "Waist", "Neck", "RightShoulder", "RightElbow", "LeftShoulder", "LeftElbow" }

function MerchantRig.new(model: Model)
	local self = setmetatable({}, MerchantRig)
	self.joints = {}
	self.cur = {}
	self.goal = {}
	self.rate = 8
	for _, d in model:GetDescendants() do
		if (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) and table.find(NAMES, d.Name) and not self.joints[d.Name] then
			self.joints[d.Name] = d
			self.cur[d.Name] = CFrame.identity
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	self.animator = hum and hum:FindFirstChildOfClass("Animator")
	self.conn = RunService.PreSimulation:Connect(function(dt)
		self:_step(dt)
	end)
	return self
end

-- ease toward a named pose over about `time` seconds
function MerchantRig:Pose(name: string, time: number?)
	self.goal = MerchantRig.POSES[name] or {}
	self.rate = 3 / math.max(time or 0.3, 0.05)
	self.name = name
end

function MerchantRig:_step(dt)
	if self.animator and self.animator.EvaluationThrottled then
		return
	end
	local k = 1 - math.exp(-self.rate * math.min(dt, 0.1))
	for name, j in self.joints do
		local c = self.cur[name]:Lerp(self.goal[name] or CFrame.identity, k)
		self.cur[name] = c
		if c ~= CFrame.identity then
			j.Transform = c * j.Transform
		end
	end
end

function MerchantRig:Destroy()
	self.conn:Disconnect()
end

return MerchantRig
