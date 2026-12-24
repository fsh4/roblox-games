--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Net = require(script.Parent.Net)
local Store = require(script.Parent.Store)

local Spare = {}
local asked = 0

local function row(): { Count: number, Next: number }
	return if Store.Profile and Store.Profile.Spare then Store.Profile.Spare else { Count = 0, Next = 0 }
end

function Spare.count(): number
	return row().Count
end

function Spare.left(): number
	local mine = row()
	local left = if mine.Next > 0 then mine.Next - Workspace:GetServerTimeNow() else 0
	if mine.Next > 0 and left <= 0 and os.clock() - asked > 5 then
		asked = os.clock()
		Net.send("Spare")
	end
	return math.max(0, left)
end

function Spare.full(): boolean
	return row().Count >= Config.Spare.Most
end

function Spare.wait(): string
	local left = Spare.left()
	local days, hours, minutes = left // 86400, left % 86400 // 3600, left % 3600 // 60
	return if days > 0 then string.format("%dd %dh", days, hours) elseif hours > 0 then string.format("%dh %dm", hours, minutes) else string.format("%dm", math.max(1, minutes))
end

return Spare
