-- holding, carrying, drinking, eating: every player's arms (and head) are posed here from replicated
-- attributes (Held, Carry, DragSpeed, Using), on every client, on top of the Animator (Shared/Creatures/HoldPose)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HoldPose = require(Shared:WaitForChild("Creatures"):WaitForChild("HoldPose"))
local Enemies = require(Shared:WaitForChild("Enemies"))

local PoseController = {}

local RANGE = 160
local BLEND = 7 -- per second

local states = setmetatable({}, { __mode = "k" }) -- character -> { joints, weights }
local hits = setmetatable({}, { __mode = "k" }) -- character -> { kind, at }
local HOLDS = { Flintlock = "HoldGun", Darbuka = "Drum", Whip = "HoldWhip", OilLamp = "HoldLamp", Torch = "HoldTorch", Shovel = "HoldWhip" }
local me = Players.LocalPlayer

local function findJoints(ch)
	local out = {}
	for _, d in ch:GetDescendants() do
		if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then
			for _, name in HoldPose.JOINTS do
				if d.Name == name or d.Name == HoldPose.R6[name] then
					out[name] = out[name] or d
				end
			end
		end
	end
	return out
end

local function stateOf(ch)
	local st = states[ch]
	if not st or (st.joints.RightShoulder and not st.joints.RightShoulder.Parent) then
		st = { joints = findJoints(ch), weights = {} }
		states[ch] = st
	end
	return st
end

-- the weapon clips start and end in the hold pose themselves, so the hold offset must not stack on them
local STRIKES = {}
for _, list in Enemies.COMBO do
	for _, name in list do
		STRIKES["rbxassetid://" .. tostring((Enemies.ANIMS :: any)[name])] = true
	end
end
STRIKES["rbxassetid://" .. tostring(Enemies.ANIMS.gunReload)] = true

local function striking(animator: Animator?): boolean
	if not animator then
		return false
	end
	for _, tr in animator:GetPlayingAnimationTracks() do
		if STRIKES[tr.Animation and tr.Animation.AnimationId or ""] and tr.WeightCurrent > 0.05 then
			return true
		end
	end
	return false
end

local function wanted(p)
	if p:GetAttribute("Dismounting") then
		return "Hop"
	end
	local using = p:GetAttribute("Using")
	if p == me then
		local mine = p:GetAttribute("UsingLocal")
		if mine and mine ~= "" then
			using = mine
		end
	end
	local carry = p:GetAttribute("Carry")
	local dragging = (p:GetAttribute("DragSpeed") or 16) <= 9
	local ch = p.Character
	local hold = nil
	if ch then
		for _, m in ch:GetChildren() do
			local id = if m:IsA("Model") and string.sub(m.Name, 1, 5) == "Held_" then string.sub(m.Name, 6) else nil
			if id then
				-- a weapon keeps the plain hold (its gear has its own grip); every other thing has its own pose
				hold = HOLDS[id] or (if Enemies.WEAPONS[id] then nil else "HoldItem")
				break
			end
		end
	end
	return HoldPose.pick(using, carry, p:GetAttribute("Held"), dragging, hold)
end

local function step(dt)
	local cam = Workspace.CurrentCamera
	local t = os.clock()
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if not hum or not root or hum.Health <= 0 then
			continue
		end
		if (root.Position - cam.CFrame.Position).Magnitude > RANGE then
			continue
		end
		local animator = hum:FindFirstChildOfClass("Animator")
		if animator and animator.EvaluationThrottled then
			continue
		end
		local st = stateOf(ch)
		local want = wanted(p)
		local strike = (want == "Hold" or want == "HoldGun") and striking(animator)
		local any = false
		for pose in HoldPose.POSES do
			local w = st.weights[pose] or 0
			local goal = if pose == want and not strike then 1 else 0
			if strike then
				w = 0
			elseif st.struck and pose == want then
				w = 1
			else
				w += math.clamp(goal - w, -BLEND * dt, BLEND * dt)
			end
			st.weights[pose] = w
			any = any or w > 0.001
		end
		st.struck = strike
		local hit = hits[ch]
		if hit and t - hit.at > (HoldPose.STRIKE_TIME[hit.kind] or 0) then
			hits[ch] = nil
			hit = nil
		end
		if not any and not hit then
			continue
		end
		for name, j in st.joints do
			local off = CFrame.identity
			-- the arm of a hold pose is set outright (blended in by weight) so it stays put while the player walks
			for pose, w in st.weights do
				if w > 0.001 then
					local abs = HoldPose.absolute(pose, name)
					if abs then
						j.Transform = j.Transform:Lerp(abs, math.min(w, 1))
					end
				end
			end
			if hit then
				local o = HoldPose.strike(hit.kind, name, t - hit.at)
				if o then
					off = o
				end
			end
			for pose, w in st.weights do
				if w > 0.001 then
					local o = HoldPose.offset(pose, name, t, w)
					if o then
						off = o * off
					end
				end
			end
			if off ~= CFrame.identity then
				j.Transform = off * j.Transform
			end
		end
	end
end

-- a darbuka beat or a whip crack on this character (kind: doum, tek, crack)
function PoseController.hit(ch: Model, kind: string)
	hits[ch] = { kind = kind, at = os.clock() }
end

function PoseController.start()
	RunService.PreSimulation:Connect(step)
end

return PoseController
