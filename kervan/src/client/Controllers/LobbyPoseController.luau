-- the lobby's still poses, on every client: travellers on a caravan carpet sit down (one pose per spot, front row
-- side by side, back row behind) with a green outline once they are ready, and the three best travellers ride the
-- small podium camels, the winner waving (Shared/Creatures/SitPose)
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local SitPose = require(Shared.Creatures.SitPose)

local LobbyPoseController = {}

local BLEND = 5
local READY = Color3.fromRGB(86, 232, 110)
local RIDER_TAG = "PodiumRider"
local RAD = math.rad

type State = { joints: { [string]: any }, w: number, glow: Highlight? }
local states: { [Model]: State } = setmetatable({}, { __mode = "k" }) :: any

local function findJoints(ch: Model)
	local out = {}
	for _, d in ch:GetDescendants() do
		if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then
			for _, name in SitPose.JOINTS do
				if d.Name == name then
					out[name] = out[name] or d
				end
			end
		end
	end
	return out
end

local function stateOf(ch: Model): State
	local st = states[ch]
	if not st or (st.joints.Root and not st.joints.Root.Parent) then
		st = { joints = findJoints(ch), w = if st then st.w else 0, glow = if st then st.glow else nil }
		states[ch] = st
	end
	return st
end

local function angles(a: { number }): CFrame
	return CFrame.Angles(RAD(a[1]), RAD(a[2]), RAD(a[3]))
end

-- set a pose outright, blended over what the Animator gave by w; the body is lowered by drop * hip height
local function apply(st: State, pose: any, w: number, hip: number, extra: any?)
	for name, j in st.joints do
		local a = (extra and extra[name]) or pose[name]
		if name == "Root" then
			if pose.drop > 0 then
				j.Transform = CFrame.new(0, -pose.drop * hip * w, 0) * j.Transform
			end
		elseif a then
			j.Transform = j.Transform:Lerp(angles(a), w)
		end
	end
end

local function glow(ch: Model, st: State, on: boolean)
	if on and not st.glow then
		local h = Instance.new("Highlight")
		h.Name = "ReadyGlow"
		h.FillTransparency = 1
		h.OutlineColor = READY
		h.OutlineTransparency = 0
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Adornee = ch
		h.Parent = ch
		st.glow = h
	elseif not on and st.glow then
		st.glow:Destroy()
		st.glow = nil
	end
end

local function sitters(dt: number)
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if not ch or not hum then
			continue
		end
		local seat = p:GetAttribute("CaravanSeat")
		local on = (p:GetAttribute("CaravanZone") or 0) > 0 and type(seat) == "number" and seat > 0 and hum.Health > 0
		local st = states[ch]
		if not on and not st then
			continue
		end
		st = stateOf(ch)
		st.w = math.clamp(st.w + (if on then BLEND else -BLEND) * dt, 0, 1)
		glow(ch, st, on and p:GetAttribute("CaravanReady") == true)
		if st.w > 0.001 then
			apply(st, SitPose.carpet(if on then seat else 1), st.w * st.w * (3 - 2 * st.w), hum.HipHeight)
		elseif not on then
			states[ch] = nil
		end
	end
end

local function riders()
	local t = os.clock()
	for _, m in CollectionService:GetTagged(RIDER_TAG) do
		if not m:IsA("Model") or not m.Parent then
			continue
		end
		local st = stateOf(m)
		local wave = nil
		if m:GetAttribute("Place") == 1 then
			wave = {
				RightShoulder = SitPose.WAVE.RightShoulder,
				RightElbow = { SitPose.WAVE.RightElbow[1] + 28 * math.sin(t * 7), 0, 0 },
			}
		end
		for _, j in st.joints do
			j.Transform = CFrame.identity
		end
		apply(st, SitPose.RIDE, 1, 0, wave)
	end
end

function LobbyPoseController.start()
	if Config.isJourney() then
		return
	end
	RunService.PreSimulation:Connect(function(dt)
		sitters(dt)
		riders()
	end)
end

return LobbyPoseController
