--!strict
-- The group gift: a player in the Saz Games group claims +250 Silver once per account. The client only asks; the
-- server checks the membership (a fresh join can take a moment to show up, so a "just joined" claim is re-checked
-- a few times) and pays through the profile, so the gift can never be taken twice.
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Group = require(Shared.Group)
local Net = require(Shared.Net)
local DataService = require(script.Parent.DataService)

local Service = {}

local remotes: any
local last: { [Player]: number } = {}
local busy: { [Player]: boolean } = {}

local function member(player: Player): boolean
	local ok, res = pcall(player.IsInGroupAsync, player, Group.ID)
	if ok and res == true then
		return true
	end
	local ok2, groups = pcall(GroupService.GetGroupsAsync, GroupService, player.UserId)
	if ok2 and type(groups) == "table" then
		for _, g in groups :: { any } do
			if type(g) == "table" and g.Id == Group.ID then
				return true
			end
		end
	end
	return false
end

local function reply(player: Player, status: string)
	if player.Parent then
		remotes.Group:FireClient(player, "result", status, Group.REWARD)
	end
end

-- the verdict for one claim; pays on "ok"
function Service.claim(player: Player, joinedHint: boolean): string
	local d = DataService.get(player)
	if not d then
		return "wait"
	end
	if d.GroupReward == true then
		return "done"
	end
	local isMember = member(player)
	if not isMember and joinedHint then
		for _ = 1, Group.RECHECKS do
			task.wait(Group.RECHECK_WAIT)
			if not player.Parent then
				return "wait"
			end
			isMember = member(player)
			if isMember then
				break
			end
		end
	end
	local verdict = Group.verdict(d.GroupReward == true, isMember, joinedHint)
	if verdict == "ok" then
		local paid = false
		DataService.change(player, function(data)
			if data.GroupReward ~= true then
				data.GroupReward = true
				data.Silver += Group.REWARD
				paid = true
			end
		end)
		if not paid then
			return "done"
		end
	end
	return verdict
end

-- the welcome gift: a few seconds after the first visit, once per account, no strings attached
function Service.welcome(player: Player): boolean
	local paid = false
	DataService.change(player, function(data)
		if data.WelcomeGift ~= true then
			data.WelcomeGift = true
			data.Silver += Group.WELCOME
			paid = true
		end
	end)
	if paid and player.Parent then
		remotes.Group:FireClient(player, "welcome", Group.WELCOME)
	end
	return paid
end

local function greet(player: Player)
	if workspace:GetAttribute("Mode") == "Journey" then
		return
	end
	task.delay(Group.WELCOME_DELAY, function()
		local d = player.Parent and DataService.get(player)
		if d and d.WelcomeGift ~= true then
			Service.welcome(player)
		end
	end)
end

function Service.start()
	remotes = Net.server()
	DataService.Loaded:Connect(greet)
	for _, p in Players:GetPlayers() do
		if DataService.isLoaded(p) then
			greet(p)
		end
	end
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
		busy[p] = nil
	end)
	remotes.Group.OnServerEvent:Connect(function(player: Player, action: any, hint: any)
		if action == "seen" then
			DataService.change(player, function(data)
				data.GroupSeen = true
			end)
			return
		end
		if action ~= "claim" or busy[player] then
			return
		end
		local now = os.clock()
		if last[player] and now - last[player] < Group.COOLDOWN then
			return
		end
		last[player] = now
		busy[player] = true
		local status = Service.claim(player, hint == true)
		busy[player] = nil
		reply(player, status)
	end)
end

return Service
