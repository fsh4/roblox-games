-- v29 cloud test: caravan servers stay private to their party, failed teleports go back to the same server, and
-- the road's caravans are listed in a MemoryStore map with a heartbeat.
-- Run: python3 tools/cloud.py run tests/step22_servers.luau <version>
local MemoryStoreService = game:GetService("MemoryStoreService")
local ServerScriptService = game:GetService("ServerScriptService")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local CS = require(ServerScriptService.Server.Services.CaravanServers)

local party = CS.partyOf({ caravan = 2, party = { 11, 22, 33 } })
check("the party comes with the teleport", party ~= nil and party[11] and party[22] and party[33] and not party[44])
check("bad or empty teleport data carries no party", CS.partyOf(nil) == nil and CS.partyOf({ party = {} }) == nil and CS.partyOf({ party = "x" }) == nil)
check("party members are let in", CS.admit(party, 22))
check("a stranger is turned away", not CS.admit(party, 44))
check("with no party known (Studio) nobody is turned away", CS.admit(nil, 44))

local now = os.time()
check("a caravan with a fresh heartbeat is live", CS.live({ code = "abc", open = true, beat = now - 10 }, now))
check("a silent caravan is gone", not CS.live({ code = "abc", open = true, beat = now - CS.STALE - 1 }, now))
check("an arrived caravan takes no one back", not CS.live({ code = "abc", open = false, beat = now }, now))
check("junk is not a caravan", not CS.live(nil, now) and not CS.live({ open = true, beat = now }, now))
check("retries and windows are sane", CS.RETRIES >= 2 and CS.USER_TTL >= 600 and CS.BEAT < CS.STALE and CS.TTL > 3600)

local ok, map = pcall(MemoryStoreService.GetSortedMap, MemoryStoreService, CS.MAP .. "_test")
if ok and map then
	local key = "T" .. math.random(1, 1e9)
	local w = pcall(map.SetAsync, map, key, { code = "c", caravan = 1, party = { 1 }, at = now, beat = now, players = 1, open = true }, 60)
	local r, v = pcall(map.GetAsync, map, key)
	check("the registry stores a caravan and reads it back", w and r and type(v) == "table" and CS.live(v, os.time()), tostring(w) .. "/" .. tostring(r))
	pcall(map.RemoveAsync, map, key)
else
	check("memory store reachable", false, tostring(map))
end

-- v46 admin JOIN: where a player is decides the teleport
local function codeOf(psid)
	return if psid == "PS1" then "CODE1" else nil
end
local o1, w1 = CS.route(nil, codeOf)
check("JOIN: a player not on any server cannot be joined", o1 == nil and w1 ~= nil)
local o2 = CS.route({ job = "JOB-LOBBY", psid = "", lobby = true }, codeOf)
check("JOIN: a player in a Han goes by server id", o2 ~= nil and o2.ServerInstanceId == "JOB-LOBBY" and o2:GetTeleportData().admin == true)
local o3 = CS.route({ job = "JOB-ROAD", psid = "PS1", lobby = false }, codeOf)
check("JOIN: a player on the road goes by the caravan's access code", o3 ~= nil and o3.ReservedServerAccessCode == "CODE1" and o3:GetTeleportData().server == "PS1")
local o4, w4 = CS.route({ job = "JOB-ROAD", psid = "PS9", lobby = false }, codeOf)
check("JOIN: a caravan with no code on record is refused", o4 == nil and w4 ~= nil)
local o5 = CS.route({ job = game.JobId, psid = "", lobby = true }, codeOf)
check("JOIN: never to the server you are on", o5 == nil)

print(table.concat(results, "\n"))
print(string.format("%d checks, %d failed", #results, failed))
return string.format("%d checks, %d failed", #results, failed)
