-- v38 going back the way you came: a small banner at the top of the screen says WRONG WAY. v40: only once you are
-- well behind the furthest point you reached, and it stays until you are close to it again.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Journey = require(Shared.Journey)
local T = require(Shared.Ui.Theme)
local W = require(Shared.Ui.Widgets)

local WrongWayController = {}

local player = Players.LocalPlayer
local samples: { { t: number, s: number } } = {}
local sp = nil
local gui, box
local showing = false
local best = 0
local BACK_FAR, BACK_NEAR = 300, 140

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "WrongWay"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5
	gui.Enabled = false
	box = W.box(gui, "Box", UDim2.new(0.5, 0, 0, 56), UDim2.new(0, 190, 0, 38), T.ink, { anchor = Vector2.new(0.5, 0), corner = 10, tr = 0.35, z = 2 })
	W.text(box, "Title", UDim2.new(0, 0, 0, 2), UDim2.new(1, 0, 0, 20), "WRONG WAY", { font = T.title, size = 17, color = Color3.fromRGB(255, 96, 72), alignX = Enum.TextXAlignment.Center, z = 3 })
	W.text(box, "Hint", UDim2.new(0, 0, 0, 21), UDim2.new(1, 0, 0, 14), "the city is the other way", { font = T.body, size = 11, color = T.cream, alignX = Enum.TextXAlignment.Center, z = 3, stroke = false })
	gui.Parent = player:WaitForChild("PlayerGui")
end

local function root(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function WrongWayController.step()
	local seed = Workspace:GetAttribute("JourneySeed")
	local r = root()
	if not seed or not r or Workspace:GetAttribute("CaravanState") ~= "OnRoad" then
		table.clear(samples)
		best = 0
		return false
	end
	if not sp or sp.seed ~= seed then
		sp = Journey.spine(seed)
		sp.seed = seed
	end
	local s, off = Journey.project(sp, r.Position)
	best = math.max(best, s)
	local back = best - s
	if showing then
		return back > BACK_NEAR and math.abs(off) <= Journey.WRONG_WAY.near
	end
	if back < BACK_FAR then
		table.clear(samples)
		return false
	end
	local now = os.clock()
	table.insert(samples, { t = now, s = s })
	while #samples > 1 and now - samples[1].t > Journey.WRONG_WAY.window do
		table.remove(samples, 1)
	end
	local first = samples[1]
	if now - first.t < Journey.WRONG_WAY.window * 0.6 then
		return showing
	end
	return Journey.wrongWay(first.s, s, now - first.t, off)
end

function WrongWayController.start()
	if not Config.isJourney() then
		return
	end
	build()
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.25 then
			acc = 0
			local ok, wrong = pcall(WrongWayController.step)
			showing = ok and wrong == true
		end
		gui.Enabled = showing
		if showing then
			local k = (math.sin(os.clock() * 7) + 1) / 2
			box.BackgroundTransparency = 0.15 + 0.45 * k
			box.Position = UDim2.new(0.5, 0, 0, 56 + 3 * k)
		end
	end)
end

return WrongWayController
