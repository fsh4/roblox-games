--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Data = require(script.Parent.Data)
local Runs = require(script.Parent.Runs)
local Tell = require(script.Parent.Tell)

local Spares = {}
local rule = Config.Spare

local function every(player: Player): number
	return if player:GetAttribute("Vip") then rule.Vip else rule.Every
end

local function count(player: Player, profile: Data.Profile): number
	local now, long = os.time(), every(player)
	if profile.SpareAt > now then
		profile.SpareAt = now
	end
	local due = (now - profile.SpareAt) // long
	if profile.Spare >= rule.Most then
		profile.SpareAt = now
	elseif due > 0 then
		profile.Spare = math.min(rule.Most, profile.Spare + due)
		profile.SpareAt = if profile.Spare >= rule.Most then now else profile.SpareAt + due * long
	end
	return profile.Spare
end

function Spares.read(player: Player, profile: Data.Profile): { Count: number, Next: number }
	local have = count(player, profile)
	return { Count = have, Next = if have >= rule.Most then 0 else profile.SpareAt + every(player) }
end

function Spares.tell(player: Player)
	local profile = Data.get(player)
	if profile then
		Tell.to(player, "Patch", { Spare = Spares.read(player, profile) })
	end
end

function Spares.use(player: Player): boolean
	local profile = Data.get(player)
	if not profile or not Data.live(player) or count(player, profile) < 1 or not Runs.revive(player) then
		return false
	end
	if profile.Spare >= rule.Most then
		profile.SpareAt = os.time()
	end
	profile.Spare -= 1
	return true
end

function Spares.start()
	Tell.on("Spare", function(player, use: any)
		if use == true and not Spares.use(player) then
			Tell.to(player, "NoSpare")
		end
		Spares.tell(player)
	end)
end

return Spares
