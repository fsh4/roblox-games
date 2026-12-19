-- Step 5 cloud test: lobby is a hub, caravan carpets (join / timer / full / ready / leave / launch), journey split.
-- Run: python3 tools/cloud.py run tests/step5_lobbyflow.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local K = Config.CARAVAN
local Services = ServerScriptService.Server.Services

local WS = require(Services.WorldService)
-- cloud tasks run in a reserved-looking server: force the lobby (WorldService honours a preset Mode)
Workspace:SetAttribute("Mode", "Lobby")
local okW, eW = pcall(WS.start)
check("WorldService starts", okW, eW)
check("Mode = Lobby, journey map removed", Workspace:GetAttribute("Mode") == "Lobby" and Workspace:FindFirstChild("RoadPreview") == nil and Workspace:FindFirstChild("Lobby") ~= nil)

local LS = require(Services.LobbyService)
local okL, eL = pcall(LS.start)
check("LobbyService starts", okL, eL)
local n = 0
for _ in LS.zones do
	n += 1
end
check("4 caravan carpets registered", n == 4, n)

-- timer rules (pure)
check("timer starts at 20 s", math.abs(LS.nextTimer(nil, 1, 0, 0.5) - (K.WAIT - 0.5)) < 1e-6)
check("full carpet cuts it to 5 s", LS.nextTimer(14, 4, 0, 0.1) <= K.FULL_WAIT)
check("all ready cuts it to 3 s", LS.nextTimer(14, 2, 2, 0.1) <= K.READY_WAIT)
check("empty carpet has no timer", LS.nextTimer(9, 0, 0, 0.1) == nil)

-- standing on a carpet
local z1 = LS.zones[1]
check("carpet centre is inside zone 1", LS.zoneAt(z1.anchor.Position) == 1)
check("spawn is in no zone", LS.zoneAt(Vector3.new(0, 3, 8)) == nil)
check("next to the carpet is outside", LS.zoneAt(z1.anchor.CFrame * Vector3.new(K.ZONE_HALF + 2, 0, 0)) == nil)

-- stand-ins for players (Folders hold attributes like Players do)
local fakes = {}
for i = 1, 5 do
	local f = Instance.new("Folder")
	f.Name = "Traveller" .. i
	f.Parent = Workspace
	fakes[i] = f
end
check("join", LS.join(1, fakes[1]) and fakes[1]:GetAttribute("CaravanZone") == 1)
check("first on an empty carpet leads it", z1.leader == fakes[1] and z1.anchor:GetAttribute("Leader") == "Traveller1" and fakes[1]:GetAttribute("CaravanLeader") == true)
LS.step(1)
local t1 = z1.anchor:GetAttribute("Timer")
check("timer runs and is published", t1 and t1 <= K.WAIT and t1 >= K.WAIT - 2, t1)
check("leader sets the party size", LS.setSize(fakes[1], 2) and z1.anchor:GetAttribute("Size") == 2)
check("join a party of two", LS.join(1, fakes[2]))
check("only the leader sets the size", LS.setSize(fakes[2], 4) == false and z1.size == 2)
check("party of two is full", LS.refusal(1, fakes[3]) == "full" and LS.join(1, fakes[3]) == false)
check("size never drops below the party", LS.setSize(fakes[1], 1) and z1.size == 2)
LS.setSize(fakes[1], 4)
check("leader makes it friends only", LS.setFriendsOnly(fakes[1], true) and z1.anchor:GetAttribute("Friends") == true)
local realFriend = LS.isFriend
LS.isFriend = function()
	return false
end
check("a stranger is refused on a friends-only carpet", LS.refusal(1, fakes[3]) == "friends")
LS.isFriend = function()
	return nil
end
check("an unknown friendship waits for Roblox", LS.refusal(1, fakes[3]) == "wait")
LS.isFriend = realFriend
LS.setFriendsOnly(fakes[1], false)
check("open carpet lets anyone in", LS.refusal(1, fakes[3]) == nil)
for i = 3, 4 do
	LS.join(1, fakes[i])
end
check("a fifth traveller cannot join a full carpet", LS.join(1, fakes[5]) == false)
LS.step(0.2)
check("full carpet: 5 s", z1.timer <= K.FULL_WAIT, z1.timer)
check("count published", z1.anchor:GetAttribute("Count") == 4)
check("leave", LS.leave(fakes[4]) and #z1.members == 3 and fakes[4]:GetAttribute("CaravanZone") == 0)
check("leader leaves: the next traveller leads", LS.leave(fakes[1]) and z1.leader == fakes[2] and fakes[2]:GetAttribute("CaravanLeader") == true)
LS.join(1, fakes[1])
check("START by the leader cuts the timer", LS.startNow(fakes[2]) and z1.timer <= K.START_WAIT)
check("START by a member does nothing", LS.startNow(fakes[1]) == false)
z1.timer = K.WAIT
for i = 1, 3 do
	z1.ready[fakes[i]] = true
end
LS.step(0.2)
check("everyone ready: 3 s", z1.timer <= K.READY_WAIT, z1.timer)
for _ = 1, 20 do
	LS.step(0.2)
	if z1.leaving or z1.anchor:GetAttribute("Leaving") then
		break
	end
end
check("timer ends: caravan sets out", z1.anchor:GetAttribute("Leaving") == true or z1.timer == K.RETRY)
task.wait(3)
-- a cloud task cannot teleport: the carpet must recover and try again
check("failed teleport: carpet retries, party told", z1.leaving == false and z1.timer and z1.timer > 0 and fakes[1]:GetAttribute("CaravanNotice") ~= nil, tostring(z1.timer) .. " " .. tostring(fakes[1]:GetAttribute("CaravanNotice")))

local shop
for _, d in Workspace.Lobby:GetDescendants() do
	if d:IsA("ProximityPrompt") and d.Name == "ShopPrompt" then
		shop = d
	end
end
check("shop has no prompt (the merchant scene replaced it, see step 6)", shop == nil)

-- UI builders
local Panel = require(Shared.Ui.CaravanPanel)
local g = Instance.new("ScreenGui")
local okP, p = pcall(Panel.build, g)
check("caravan panel builds", okP and p.ready ~= nil and p.leave ~= nil, not okP and p or nil)
local okA = pcall(Panel.apply, p, { count = 2, size = 3, ready = 0, timer = 10, leaving = false, leader = "Traveller1", isLeader = true, friends = false, meReady = false, max = 4 })
check("leader sees size, privacy and START", okA and p.options.Visible and p.readyLabel.Text == "START" and p.sizeText.Text == "3")
Panel.apply(p, { count = 2, size = 3, ready = 0, timer = 10, leaving = false, leader = "Traveller1", isLeader = false, friends = true, meReady = false, max = 4 })
check("member sees who leads, no options", not p.options.Visible and p.readyLabel.Text == "READY" and string.find(p.title.Text, "TRAVELLER1") ~= nil)
check("panel status text", string.find(Panel.statusText(2, 4, 1, 15, false), "2/4") ~= nil and Panel.statusText(4, 4, 0, 0, true) == "Setting out...")
check("v44 the plate sits small at the top, clear of the carpet", p.plate.AnchorPoint.Y == 0 and p.plate.Position.Y.Scale == 0 and p.fullH <= 170 and p.width <= 440)
check("v44 ready shows on the carpet, not as text", string.find(Panel.statusText(2, 4, 1, 15, false), "ready") == nil)
g:Destroy()

local SitPose = require(Shared.Creatures.SitPose)
check("v44 four carpet spots, four sitting poses", #SitPose.CARPET == 4 and SitPose.carpet(5) == SitPose.carpet(1) and SitPose.carpet(2).drop > 0.5)
check("v44 podium riders straddle the camel", SitPose.RIDE.RightHip[3] > 10 and SitPose.RIDE.LeftHip[3] < -10)
local LB = require(ServerScriptService.Server.Services.LeaderboardService)
local top = LB.merge({ { userId = 1, merit = 500 }, { userId = 2, merit = 90 }, { userId = 3, merit = 40 } }, { { userId = 2, merit = 700 }, { userId = 9, merit = 0 } }, 3)
check("v44 the podium takes the best three, players here count with their fresh merit", #top == 3 and top[1].userId == 2 and top[1].merit == 700 and top[2].userId == 1 and top[3].userId == 3)
check("v44 merit reads with thousands", LB.thousands(1154) == "1,154" and LB.thousands(87) == "87" and LB.thousands(1234567) == "1,234,567")
local seats = 0
for _, d in Workspace.Lobby:GetDescendants() do
	if d.Name == "PodiumSeat" then
		seats += 1
	end
	if d.Name == "Board" or d.Name == "Header" then
		seats = -99
	end
end
check("v44 three podium camels to sit on, the empty board is gone", seats == 3, seats)

local client = StarterPlayer.StarterPlayerScripts:FindFirstChild("Client")
for _, name in { "LobbyController", "HudController", "CamelController" } do
	local ok, err = pcall(require, client.Controllers[name])
	check("client module compiles: " .. name, ok, err)
end

for _, line in results do
	print(line)
end
print(string.format("SUMMARY %d checks, %d failed", #results, failed))
return failed
