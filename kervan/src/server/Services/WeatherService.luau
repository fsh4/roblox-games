-- Journey weather (server): rolls the next spell from the hour, warns everyone before it comes, ramps it in and
-- out, and publishes what it does through Workspace attributes. Lightning strikes are picked here and drawn by
-- every client; rain fills the water of players standing in the open; a roof over your head is shelter.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Weather = require(Shared.Weather)

local WeatherService = {}

local remotes
local S = { cur = "Clear", t = 0, len = Weather.FIRST_CLEAR, next = nil, warned = false, strikeT = 6, tick = 0, rng = Random.new() }
WeatherService.state = S

local function notify(kind, title, text, icon)
	if remotes then
		remotes.Notify:FireAllClients(kind, title, text, icon)
	end
end

local function hour()
	return Workspace:GetAttribute("Hour") or 12
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

-- a roof or a camel's shade over a player: something solid within 40 studs straight up
function WeatherService.sheltered(root: BasePart): boolean
	local ignore = { root.Parent :: Instance }
	local camels = Workspace:FindFirstChild("Camels")
	if camels then
		table.insert(ignore, camels)
	end
	local birds = Workspace:FindFirstChild("Birds")
	if birds then
		table.insert(ignore, birds)
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(root.Position + Vector3.new(0, 2, 0), Vector3.new(0, 40, 0), rayParams)
	return hit ~= nil
end

function WeatherService.publish()
	local k = Weather.get(S.cur)
	local lv = Weather.level(S.t, S.len)
	if S.cur == "Clear" then
		lv = 0
	end
	Workspace:SetAttribute("Weather", S.cur)
	Workspace:SetAttribute("WeatherLevel", math.floor(lv * 100) / 100)
	Workspace:SetAttribute("StormLevel", if S.cur == "Sandstorm" or S.cur == "Storm" or S.cur == "Rain" then math.floor(lv * 100) / 100 else 0)
	Workspace:SetAttribute("WeatherThirst", lerp(1, k.thirst, lv))
	Workspace:SetAttribute("WeatherSpeed", lerp(1, k.camel, lv))
	Workspace:SetAttribute("WeatherNext", S.next or "")
	Workspace:SetAttribute("WeatherIn", math.max(0, math.floor(S.len - S.t)))
end

-- start a spell now (also used by tests)
function WeatherService.set(name: string, len: number?)
	local k = Weather.get(name)
	S.cur = k.name
	S.t = 0
	S.len = len or S.rng:NextNumber(k.len[1], k.len[2])
	S.next = nil
	S.warned = false
	if k.name ~= "Clear" then
		notify("warn", k.title, k.warn or "", "warn")
	end
	WeatherService.publish()
end

function WeatherService.strike()
	local list = Players:GetPlayers()
	if #list == 0 then
		return nil
	end
	local p = list[S.rng:NextInteger(1, #list)]
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local a = S.rng:NextNumber(0, math.pi * 2)
	local d = S.rng:NextNumber(70, 420)
	local pos = Vector3.new(root.Position.X + math.cos(a) * d, root.Position.Y - 3, root.Position.Z + math.sin(a) * d)
	if remotes then
		remotes.Weather:FireAllClients("strike", pos, S.rng:NextInteger(1, 1e6))
	end
	return pos
end

function WeatherService.step(dt)
	S.t += dt
	local k = Weather.get(S.cur)
	if not S.next and S.len - S.t <= Weather.WARN_AHEAD then
		S.next = if S.cur == "Clear" then Weather.pick(hour(), S.rng:NextNumber(), S.cur) else "Clear"
		if S.next ~= "Clear" then
			local nk = Weather.get(S.next)
			notify("warn", nk.title .. " coming", "in " .. Weather.WARN_AHEAD .. " seconds - " .. (nk.warn or ""), "warn")
		end
	end
	if S.t >= S.len then
		WeatherService.set(S.next or "Clear")
		k = Weather.get(S.cur)
	end
	local lv = Weather.level(S.t, S.len)
	if k.lightning and lv > 0.4 then
		S.strikeT -= dt
		if S.strikeT <= 0 then
			S.strikeT = S.rng:NextNumber(3, 9) / lv
			WeatherService.strike()
		end
	end
	S.tick += dt
	if S.tick >= 1 then
		S.tick -= 1
		WeatherService.publish()
		for _, p in Players:GetPlayers() do
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local cover = WeatherService.sheltered(root)
				if p:GetAttribute("Sheltered") ~= cover then
					p:SetAttribute("Sheltered", cover)
				end
				if k.rain and lv > 0.5 and not cover then
					p:SetAttribute("Thirst", math.min(100, (p:GetAttribute("Thirst") or 100) + 1))
				end
			end
		end
	end
end

function WeatherService.start()
	if not Config.isJourney() then
		return
	end
	remotes = Net.server()
	WeatherService.publish()
	RunService.Heartbeat:Connect(function(dt)
		local ok, err = pcall(WeatherService.step, dt)
		if not ok then
			warn("[Kervan] weather: " .. tostring(err))
		end
	end)
end

return WeatherService
