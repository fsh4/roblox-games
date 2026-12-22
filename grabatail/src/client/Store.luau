--!strict
local Net = require(script.Parent.Net)

export type Offer = { Seed: number, World: number, Start: number, Name: string, Variant: number, Luck: any }

local Store = {
	Profile = nil :: any,
	Offers = nil :: { Offer }?,
	Running = false,
}
local watchers: { (any, { [string]: boolean }) -> () } = {}

function Store.watch(fn: (any, { [string]: boolean }) -> ())
	table.insert(watchers, fn)
	if Store.Profile then
		task.spawn(fn, Store.Profile, {})
	end
end

local function changed(keys: { [string]: boolean })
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
	changed(keys)
end

function Store.start()
	Net.on("Profile", function(profile)
		Store.Profile = profile
		changed({ All = true })
	end)
	Net.on("Patch", Store.patch)
	Net.on("Offer", function(list)
		Store.Offers = list
		changed({ Offer = true })
	end)
end

return Store
