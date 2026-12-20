-- Admin panel rules, shared by the server (checks every command) and the client (draws the panel). Pure: no
-- services, so tests and Lune can use it.
local Admin = {}

-- the game is group-owned: admins are the group's owner and the members holding one of these roles (Studio is always admin)
Admin.ROLES = { Admin = true, Friends = true } :: { [string]: boolean }

Admin.WEATHER = { "Clear", "Heat", "Sandstorm", "Storm", "Rain" }
Admin.HOURS = { 6, 9, 12, 15, 18, 21, 0, 3 }
Admin.TIME_SPEED = { 0, 1, 4, 12 }
Admin.TEMP = { min = -30, max = 30, step = 5 }
Admin.SPEED = { 0.5, 1, 2, 3 }
Admin.CAMEL_SPEED = { 0.5, 1, 2, 3 }
Admin.ENEMIES = { "Jackals", "Raider", "Gunman", "Rider", "Scorpion" }
Admin.BOTS = { max = 6 }
Admin.SPAWN_RANGE = { 14, 26 }
Admin.COOLDOWN = 0.15
Admin.GROUP_RANK = 255
Admin.STRIKES = 3 -- a non-admin who fires the admin remote this often is kicked (the panel never shows for them)

-- creatorId is the owning user's id, or 0 when a group owns the game (then groupAdmin decides)
function Admin.isAdmin(userId: number, creatorId: number, studio: boolean): boolean
	if studio then
		return true
	end
	if type(userId) ~= "number" or userId <= 0 then
		return false
	end
	return creatorId > 0 and userId == creatorId
end

-- a member's rank and role name in the owning group
function Admin.groupAdmin(rank: any, role: any): boolean
	if type(rank) == "number" and rank >= Admin.GROUP_RANK then
		return true
	end
	return type(role) == "string" and Admin.ROLES[role] == true and type(rank) == "number" and rank > 0
end

-- a Roblox user name as typed in the panel: 3-20 letters, digits or one underscore inside; nil when it cannot be one
function Admin.cleanName(v: any): string?
	if type(v) ~= "string" then
		return nil
	end
	local name = string.gsub(string.gsub(v, "^%s+", ""), "%s+$", "")
	name = string.gsub(name, "^@", "")
	if #name < 3 or #name > 20 or not string.match(name, "^[%w_]+$") then
		return nil
	end
	return name
end

local function has(list: { any }, v: any): boolean
	return table.find(list, v) ~= nil
end

-- the command a client sent, made safe: returns the cleaned arguments or nil when the command is not allowed
function Admin.check(cmd: any, arg: any): (string?, any)
	if type(cmd) ~= "string" then
		return nil, nil
	end
	if cmd == "weather" then
		return if type(arg) == "string" and has(Admin.WEATHER, arg) then cmd else nil, arg
	elseif cmd == "hour" then
		return if type(arg) == "number" and arg >= 0 and arg < 24 then cmd else nil, arg
	elseif cmd == "timeSpeed" then
		return if has(Admin.TIME_SPEED, arg) then cmd else nil, arg
	elseif cmd == "temp" then
		if type(arg) ~= "number" or arg ~= arg then
			return nil, nil
		end
		return cmd, math.clamp(math.floor(arg + 0.5), Admin.TEMP.min, Admin.TEMP.max)
	elseif cmd == "speed" or cmd == "camelSpeed" then
		return if has(if cmd == "speed" then Admin.SPEED else Admin.CAMEL_SPEED, arg) then cmd else nil, arg
	elseif cmd == "enemy" then
		return if type(arg) == "string" and has(Admin.ENEMIES, arg) then cmd else nil, arg
	elseif cmd == "item" then
		return if type(arg) == "string" and #arg <= 40 then cmd else nil, arg
	elseif cmd == "join" then
		local name = Admin.cleanName(arg)
		return if name then cmd else nil, name
	elseif cmd == "clearEnemies" or cmd == "heal" or cmd == "addBot" or cmd == "clearBots" or cmd == "state" or cmd == "wanderer" or cmd == "clearWanderer" or cmd == "yelp" or cmd == "mound" then
		return cmd, nil
	elseif cmd == "botMode" then
		return if arg == "Auto" or arg == "Walk" or arg == "Ride" or arg == "Stay" then cmd else nil, arg
	end
	return nil, nil
end

-- the road clock (RoadService) for a wanted hour: the day runs 6 -> 18 in day seconds, the night 18 -> 6 in night
-- seconds and the clock starts at startHour. The answer is the first such clock at or after `now`, so the clock
-- only moves forward.
function Admin.clockFor(hour: number, day: number, night: number, startHour: number, now: number): number
	local cycle = day + night
	local start = (startHour - 6) / 12 * day
	local x
	if hour >= 6 and hour < 18 then
		x = (hour - 6) / 12 * day
	else
		x = day + ((hour - 18) % 24) / 12 * night
	end
	local base = x - start
	local k = math.ceil((now - base) / cycle)
	return base + k * cycle
end

return Admin
