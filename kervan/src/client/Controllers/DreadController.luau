--!strict
-- v22 night pressure (journey only). Dead Rails keeps you uneasy with sound and light before anything shows, so:
--  * a low dread bed rises as enemies close in at night and falls away by day;
--  * a few seconds before a pack or a raider group comes, you hear them far off (the server sends a cue);
--  * a hit flashes the screen edges red; low health drains the colour and keeps a red rim.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Sounds = require(Shared.Sounds)

local SoundController = require(script.Parent.SoundController)
local EnemyController = require(script.Parent.EnemyController)
local Panic = require(script.Parent.Panic)

local DreadController = {}

local player = Players.LocalPlayer
local RED = Color3.fromRGB(150, 16, 12)

DreadController.NEAR = 90 -- the bed starts to rise when an enemy is this close
DreadController.LOW = 0.35 -- share of health under which the colour drains

-- 0..1 how strong the dread is: none by day, a little at night, full with an enemy close
function DreadController.level(night: boolean, dist: number): number
	if not night then
		return 0
	end
	local near = math.clamp((DreadController.NEAR - dist) / 60, 0, 1)
	return 0.18 + 0.82 * near
end

local function edge(parent: Instance, name: string, anchor: Vector2, pos: UDim2, size: UDim2, rot: number)
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = anchor
	f.Position = pos
	f.Size = size
	f.BorderSizePixel = 0
	f.BackgroundColor3 = RED
	f.BackgroundTransparency = 1
	f.Visible = false
	local g = Instance.new("UIGradient")
	g.Rotation = rot
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = f
	f.Parent = parent
	return f
end

-- plain edge frames, no CanvasGroup: some phones draw a CanvasGroup as one flat sheet over the whole screen
local function buildVignette(): { Frame }
	local g = Instance.new("ScreenGui")
	g.Name = "KervanDread"
	g.IgnoreGuiInset = true
	g.ScreenInsets = Enum.ScreenInsets.None
	g.ResetOnSpawn = false
	g.DisplayOrder = 1
	g.Parent = player:WaitForChild("PlayerGui")
	return {
		edge(g, "Top", Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.22), 90),
		edge(g, "Bottom", Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.fromScale(1, 0.22), -90),
		edge(g, "Left", Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(0.16, 1), 0),
		edge(g, "Right", Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.fromScale(0.16, 1), 180),
	}
end

-- how much a change of health counts as a blow: none while the body is new or its maximum changed
function DreadController.blow(last: number?, now: number, lastMax: number?, max: number, fresh: boolean): number
	if fresh or not last or lastMax ~= max or now >= last - 0.5 then
		return 0
	end
	return last - now
end

function DreadController.start()
	if not Config.isJourney() then
		return
	end
	local remotes = Net.client()
	local list = {}
	for _, id in Sounds.DREAD do
		table.insert(list, { id = id, volume = 0.45 })
	end
	local bed = SoundController.bed(list)
	local rim = buildVignette()
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "KervanDread"
	cc.Parent = Lighting
	local flash = 0
	local lastHp: number? = nil
	local lastMax: number? = nil
	local bornAt = os.clock()
	player.CharacterAdded:Connect(function()
		bornAt = os.clock()
		lastHp, lastMax, flash = nil, nil, 0
	end)

	remotes.Fight.OnClientEvent:Connect(function(kind, _who, what)
		if kind ~= "cue" then
			return
		end
		if what == "jackal" then
			SoundController.play("howl", 0.35, 0.85 + math.random() * 0.15)
			task.delay(1.4, SoundController.play, "jackal", 0.25, 0.8)
		else
			SoundController.play("yell", 0.2, 0.75)
		end
	end)

	Panic.start()
	local acc = 0
	local dist = math.huge
	local near: Model? = nil
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.25 then
			acc = 0
			local m, d = EnemyController.nearest()
			dist, near = d, m
		end
		local hour: number = (Workspace:GetAttribute("Hour") :: number?) or 12
		local night = hour >= 19 or hour < 5.5
		SoundController.fade(bed, DreadController.level(night, dist), dt)
		local np = near and near.PrimaryPart
		Panic.update(night or (near ~= nil and near:GetAttribute("Enemy") ~= "Scorpion"), dist, if np then np.Position else nil)

		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local share = 1
		if hum and hum.MaxHealth > 0 and hum.Health > 0 then
			share = math.min(hum.Health / hum.MaxHealth, 1)
			local b = DreadController.blow(lastHp, hum.Health, lastMax, hum.MaxHealth, os.clock() - bornAt < 3)
			if b > 0 then
				flash = math.clamp(flash + b / 25, 0.35, 1)
			end
			lastHp, lastMax = hum.Health, hum.MaxHealth
		else
			lastHp, lastMax = nil, nil
		end
		flash = math.max(0, flash - dt * 1.6)
		local low = math.clamp((DreadController.LOW - share) / DreadController.LOW, 0, 1)
		local pulse = low * (0.55 + 0.25 * math.sin(os.clock() * 5))
		local k = math.clamp(math.max(flash, pulse), 0, 0.85)
		for _, f in rim do
			f.Visible = k > 0.01
			f.BackgroundTransparency = 1 - k
		end
		cc.Saturation = -0.7 * low
		cc.Contrast = 0.12 * low
	end)
end

return DreadController
