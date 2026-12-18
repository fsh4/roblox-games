-- v38 going back the way you came: a banner at the top of the screen blinks WRONG WAY until you turn round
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

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "WrongWay"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5
	gui.Enabled = false
	box = W.box(gui, "Box", UDim2.new(0.5, 0, 0, 70), UDim2.new(0, 300, 0, 58), T.ink, { anchor = Vector2.new(0.5, 0), corner = 14, tr = 0.3, z = 2 })
	W.text(box, "Title", UDim2.new(0, 0, 0, 4), UDim2.new(1, 0, 0, 30), "WRONG WAY", { font = T.title, size = 28, color = Color3.fromRGB(255, 96, 72), alignX = Enum.TextXAlignment.Center, z = 3 })
	W.text(box, "Hint", UDim2.new(0, 0, 0, 34), UDim2.new(1, 0, 0, 18), "the city is the other way - turn round", { font = T.body, size = 14, color = T.cream, alignX = Enum.TextXAlignment.Center, z = 3, stroke = false })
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
		return false
	end
	if not sp or sp.seed ~= seed then
		sp = Journey.spine(seed)
		sp.seed = seed
	end
	local s, off = Journey.project(sp, r.Position)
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
			box.Position = UDim2.new(0.5, 0, 0, 70 + 4 * k)
		end
	end)
end

return WrongWayController
