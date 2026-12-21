-- What each class wears in Yusuf's showroom: real avatar-shop accessories (loaded on the server through a
-- HumanoidDescription, so any public catalog item works) and an optional Roblox gear held in the right hand.
-- Hat and hair of the player's own avatar come off when the class puts something on the head.
local ClassLook = {}

ClassLook.CLASSES = {
	Traveler = {
		HatAccessory = { 12399506969 }, -- white turban
		BackAccessory = { 88997979338781 }, -- gourd canteen
		pose = "wave",
	},
	Cameleer = {
		HatAccessory = { 12268509034 }, -- red Yemeni keffiyeh with agal
		pose = "point",
	},
	Scout = {
		HatAccessory = { 16219963028 }, -- dark head scarf
		FaceAccessory = { 11713225815 }, -- tan desert goggles
		BackAccessory = { 96643864959572 }, -- brass telescope
		pose = "point",
	},
	Guard = {
		HatAccessory = { 63649478 }, -- Arabian Knight helmet (Roblox)
		BackAccessory = { 17659835453 }, -- iron round shield
		gear = 12187431, -- Sand Tempest Scimitar (Roblox)
		pose = "cheer",
	},
	Healer = {
		HatAccessory = { 12106912827 }, -- white turban
		FrontAccessory = { 12652369926 }, -- medic bag
		pose = "cheer",
	},
	Merchant = {
		HatAccessory = { 9548228915 }, -- cream turban with a jewel
		BackAccessory = { 9545593282 }, -- travelling merchant's pack
		pose = "wave",
	},
	Marksman = {
		HatAccessory = { 7540806865 }, -- black keffiyeh turban
		NeckAccessory = { 8087425127 }, -- desert shemagh
		FrontAccessory = { 9666940675 }, -- cartridge bandolier
		gear = 17237675, -- the Flintlock
		pose = "point",
	},
}

ClassLook.SLOTS = { "HatAccessory", "FaceAccessory", "BackAccessory", "FrontAccessory", "WaistAccessory", "NeckAccessory" }

-- the description string for one slot ("id,id")
function ClassLook.slot(look, slot: string): string
	local ids = look[slot]
	if not ids then
		return ""
	end
	local out = {}
	for _, id in ids do
		table.insert(out, tostring(id))
	end
	return table.concat(out, ",")
end

return ClassLook
