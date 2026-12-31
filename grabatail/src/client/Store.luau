--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Net = require(script.Parent.Net)

export type Offer = { Seed: number, World: number, Start: number, Name: string, Variant: number, Luck: any }

local Store = {
	Profile = nil :: any,
	Offers = nil :: { Offer }?,
	Running = false,
}
local since = os.clock()
local BEAT, STALE = Config.Beat, 12
local watchers: { (any, { [string]: boolean }) -> () } = {}

function Store.watch(fn: (any, { [string]: boolean }) -> ())
	table.insert(watchers, fn)
	if Store.Profile then
		task.spawn(fn, Store.Profile, {})
	end
end

local function changed(keys: { [string]: boolean })
	if not Store.Profile then
		return
	end
	for _, fn in watchers do
		task.spawn(fn, Store.Profile, keys)
	end
end

function Store.patch(data: { [string]: any })
	if not Store.Profile then
		return
	end
	local keys = {}
	for key, value in data do
		Store.Profile[key] = value
		keys[key] = true
	end
	if data.Coins then
		since = os.clock()
	end
	changed(keys)
end

function Store.coins(): number
	local profile = Store.Profile
	return if profile then profile.Coins + (profile.Income or 0) * (math.min(os.clock() - since, STALE) // BEAT * BEAT) else 0
end

function Store.start()
	Net.on("Profile", function(profile)
		Store.Profile = profile
		since = os.clock()
		changed({ All = true })
	end)
	Net.on("Patch", Store.patch)
	Net.on("Offer", function(list)
		Store.Offers = list
		changed({ Offer = true })
	end)
end

return Store
