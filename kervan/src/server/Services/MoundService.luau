-- v45 sand mounds beside the road (Shared/Mound). Built once the road exists. Each DIG stroke with a shovel in hand
-- (CargoService.play) takes a layer off the nearest mound; the last stroke opens it and what was buried lies in the
-- sand. A shovel wears out after a few mounds.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Journey = require(Shared.Journey)
local Mound = require(Shared.Mound)
local Net = require(Shared.Net)

local MoundService = {}

local JourneyService, CargoService
local remotes
local folder: Folder? = nil
local mounds: { Model } = {}
local wear: { [Player]: number } = {}
local toldAt: { [Player]: number } = {}
MoundService.mounds = mounds

local SAND = { Color3.fromRGB(226, 196, 140), Color3.fromRGB(212, 178, 120), Color3.fromRGB(238, 210, 156) }
local WOOD = Color3.fromRGB(110, 76, 48)
local RAG = Color3.fromRGB(176, 52, 44)

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Exclude

local function part(m: Model, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.Sand
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end

-- a drift of three sand layers, a few stones and a leaning stake with a red rag: the stake is what you spot
function MoundService.build(at: Vector3, yaw: number): Model
	local m = Instance.new("Model")
	m.Name = "SandMound"
	local base = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	local layers = { { 8, 1.1, 6.6, 0 }, { 6.2, 1, 5, 0.25 }, { 4.2, 0.9, 3.4, -0.2 } }
	local y = 0
	for i, l in layers do
		local p = part(m, "Layer" .. i, Vector3.new(l[1], l[2], l[3]), base * CFrame.new(0, y + l[2] / 2, 0) * CFrame.Angles(0, l[4], 0), SAND[i])
		p:SetAttribute("Layer", i)
		y += l[2] * 0.82
	end
	for k, s in { { 2.9, -2.1, 0.7 }, { -3.1, 1.6, 0.55 }, { 1.2, 2.6, 0.45 } } do
		part(m, "Stone" .. k, Vector3.new(s[3] * 1.4, s[3], s[3] * 1.2), base * CFrame.new(s[1], s[3] / 2, s[2]) * CFrame.Angles(0, k, 0), Color3.fromRGB(150, 134, 112), Enum.Material.Slate)
	end
	local stake = base * CFrame.new(1.1, y + 0.8, -0.6) * CFrame.Angles(0.22, 0, -0.18)
	part(m, "Stake", Vector3.new(0.32, 3.4, 0.32), stake, WOOD, Enum.Material.Wood)
	part(m, "Rag", Vector3.new(0.08, 0.7, 1.1), stake * CFrame.new(0, 1.3, 0.58), RAG, Enum.Material.Fabric)
	local hit = part(m, "Hit", Vector3.new(8, 3, 6.6), base * CFrame.new(0, 1.5, 0), SAND[1])
	hit.Transparency = 1
	hit.CanQuery = true
	m.PrimaryPart = hit
	m:SetAttribute("Strokes", Mound.STROKES)
	return m
end

local function groundY(at: Vector3): number
	ground.FilterDescendantsInstances = { folder :: Instance }
	local hit = Workspace:Raycast(at + Vector3.new(0, 40, 0), Vector3.new(0, -120, 0), ground)
	return if hit then hit.Position.Y else at.Y
end

local function clear(place: Vector3, plan): boolean
	for _, q in plan.places do
		if q.x and q.z then
			local need = (q.r or 6) + 8
			if (q.x - place.X) ^ 2 + (q.z - place.Z) ^ 2 < need * need then
				return false
			end
		end
	end
	return true
end

function MoundService.place()
	local st = JourneyService.state
	local seed = Workspace:GetAttribute("JourneySeed") or 1
	local f = Instance.new("Folder")
	f.Name = "Mounds"
	f.Parent = Workspace
	folder = f
	for _, spot in Mound.plan(Journey.KM, Journey.rng(seed * 31 + 17)) do
		local pos = Journey.at(st.sp, spot.s, spot.lat)
		local tries = 0
		while st.plan and not clear(pos, st.plan) and tries < 6 do
			tries += 1
			pos = Journey.at(st.sp, spot.s + tries * 40, spot.lat)
		end
		local at = Vector3.new(pos.X, groundY(pos), pos.Z)
		local m = MoundService.build(at, (spot.s % 628) / 100)
		local s0, lat = Journey.project(st.sp, at)
		m:SetAttribute("S", s0)
		m:SetAttribute("Lat", lat)
		m.Parent = f
		table.insert(mounds, m)
	end
	MoundService.publish()
end

-- the mounds still to dig, for the map: "s,lat;s,lat" in road studs (Workspace attribute MoundMap)
function MoundService.publish()
	local parts = {}
	for _, m in mounds do
		local s0, lat = m:GetAttribute("S"), m:GetAttribute("Lat")
		if type(s0) == "number" and type(lat) == "number" and not m:GetAttribute("Opened") then
			table.insert(parts, string.format("%d,%d", math.floor(s0), math.floor(lat)))
		end
	end
	Workspace:SetAttribute("MoundMap", table.concat(parts, ";"))
end

local function nearest(root: BasePart): Model?
	local best, bd = nil, Mound.REACH
	for _, m in mounds do
		local hit = m.Parent and m.PrimaryPart
		if hit and (m:GetAttribute("Strokes") or 0) > 0 then
			local d = (Vector3.new(hit.Position.X, 0, hit.Position.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude - 3
			if d < bd then
				best, bd = m, d
			end
		end
	end
	return best
end

local function tell(player: Player, text: string)
	local now = os.clock()
	if now - (toldAt[player] or 0) < 2.5 then
		return
	end
	toldAt[player] = now
	if remotes and typeof(player) == "Instance" then
		remotes.Notify:FireClient(player, "info", text, "", "info")
	end
end

local function open(player: Player, m: Model)
	local hit = m.PrimaryPart :: BasePart
	local at = hit.Position - Vector3.new(0, 1.2, 0)
	local rng = Random.new()
	local finds = { Mound.find(rng:NextNumber()) }
	if rng:NextNumber() < Mound.EXTRA then
		table.insert(finds, Mound.find(rng:NextNumber()))
	end
	for i, id in finds do
		local off = Vector3.new(math.cos(i * 2.1) * 1.6, 0, math.sin(i * 2.1) * 1.6)
		CargoService.spawnLoose(id, at + off, { glow = true, yaw = rng:NextNumber() * 6.28 })
	end
	m.PrimaryPart = nil
	m:ClearAllChildren()
	m:SetAttribute("Strokes", 0)
	m:SetAttribute("Opened", true)
	MoundService.publish()
	CargoService.say(player.DisplayName .. " dug up a sand mound")
	wear[player] = (wear[player] or 0) + 1
	if wear[player] >= Mound.WEAR then
		wear[player] = 0
		if CargoService.takeItem(player, "Shovel") then
			tell(player, "Your shovel broke")
		end
	end
	return finds
end

-- one DIG stroke by a traveller holding a shovel; returns the mound dug and what it gave (when it opened)
function MoundService.dig(player: Player, root: BasePart): (Model?, { string }?)
	local m = nearest(root)
	if not m then
		tell(player, "Nothing to dig here. Look for sand mounds with a red rag by the road")
		return nil, nil
	end
	local left = (m:GetAttribute("Strokes") or 1) - 1
	m:SetAttribute("Strokes", left)
	local top = m:FindFirstChild("Layer" .. (left + 1))
	if top and left > 0 then
		top:Destroy()
	end
	if remotes then
		remotes.Cargo:FireAllClients("dug", (m.PrimaryPart :: BasePart).Position, left)
	end
	if left <= 0 then
		return m, open(player, m)
	end
	return m, nil
end

function MoundService.reset()
	if folder then
		folder:Destroy()
	end
	folder = nil
	table.clear(mounds)
end

function MoundService.start()
	if not Config.isJourney() then
		return
	end
	JourneyService = require(script.Parent.JourneyService)
	CargoService = require(script.Parent.CargoService)
	CargoService.onDig = MoundService.dig
	remotes = Net.server()
	Players.PlayerRemoving:Connect(function(p)
		wear[p] = nil
		toldAt[p] = nil
	end)
	local hb
	hb = RunService.Heartbeat:Connect(function()
		if JourneyService.state.sp then
			hb:Disconnect()
			local ok, err = pcall(MoundService.place)
			if not ok then
				warn("[Kervan] mounds: " .. tostring(err))
			end
		end
	end)
end

return MoundService
