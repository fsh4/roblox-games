-- v40 flames flicker: every light tagged FlameLight (a lantern, a torch, anywhere in the world or in a hand)
-- breathes on layered noise, a little in brightness and a little in reach, each out of step with the others.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local FlameController = {}

local RANGE = 120
local lights = {} :: { [PointLight]: number }

local function add(light: Instance)
	if light:IsA("PointLight") and not lights[light] then
		lights[light] = (#tostring(light:GetFullName()) * 7.31) % 100
	end
end

local function frame()
	local cam = Workspace.CurrentCamera
	local t = os.clock()
	for light, ph in lights do
		if not light.Parent then
			lights[light] = nil
			continue
		end
		local base = light.Parent :: Instance
		local at = if base:IsA("BasePart") then base.Position else nil
		if at and (at - cam.CFrame.Position).Magnitude > RANGE then
			continue
		end
		local b0 = light:GetAttribute("BaseB") or 1.5
		local r0 = light:GetAttribute("BaseR") or 20
		local n = math.noise(t * 6 + ph, ph, 0) * 0.5 + math.noise(t * 17, ph * 2, 1) * 0.25
		light.Brightness = b0 * (0.88 + n * 0.5)
		light.Range = r0 * (0.95 + math.noise(t * 3, ph, 2) * 0.08)
	end
end

function FlameController.start()
	for _, l in CollectionService:GetTagged("FlameLight") do
		add(l)
	end
	CollectionService:GetInstanceAddedSignal("FlameLight"):Connect(add)
	RunService.PreRender:Connect(frame)
end

return FlameController
