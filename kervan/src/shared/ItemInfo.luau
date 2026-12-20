--!strict
-- What a thing is and what it does, in words for the trade panel (and anywhere else a player asks "what is this?"):
-- a short kind tag with its colour, one line of what it does for you, one for your camel, and its weight and room.
-- Everything is read from the rules themselves (Cargo.USE, Cargo.CAMEL_FOOD, Enemies.WEAPONS), so it never lies.
local Items = require(if script then script.Parent.Items else "./Items")
local Cargo = require(if script then script.Parent.Cargo else "./Cargo")
local Enemies = require(if script then script.Parent.Enemies else "./Enemies")
local rgb = (if script then Color3 else (require :: any)("@lune/roblox").Color3).fromRGB

local ItemInfo = {}

ItemInfo.TAGS = {
	Food = { text = "FOOD", color = rgb(240, 140, 52) },
	Water = { text = "WATER", color = rgb(52, 170, 240) },
	Camel = { text = "CAMEL", color = rgb(214, 176, 96) },
	Heal = { text = "HEAL", color = rgb(236, 64, 56) },
	Fire = { text = "FIRE", color = rgb(232, 92, 34) },
	Camp = { text = "CAMP", color = rgb(150, 108, 70) },
	Weapon = { text = "WEAPON", color = rgb(200, 204, 214) },
	Light = { text = "LIGHT", color = rgb(255, 204, 64) },
	Goods = { text = "GOODS", color = rgb(176, 120, 220) },
	Relic = { text = "RELIC", color = rgb(255, 204, 64) },
	Tool = { text = "TOOL", color = rgb(166, 156, 142) },
	Rare = { text = "RARE", color = rgb(40, 176, 160) },
}

-- the few things whose use lives outside the tables
local EXTRA: { [string]: { tag: string, you: string } } = {
	Map = { tag = "Tool", you = "Hold it and tap: the land around you, and a red X where a sand mound waits for a shovel" },
	Shovel = { tag = "Tool", you = "Hold it by a sand mound near the road and press DIG. Wears out after 3 digs" },
	Torch = { tag = "Light", you = "Hold it at night: light and a little warmth, jackals keep back" },
	Medicine = { tag = "Camel", you = "Hold it by your camel and press TREAT" },
	FirePot = { tag = "Fire", you = "Carry it on a cold night: keeps you warm" },
	Ammo = { tag = "Weapon", you = "6 rounds for the flintlock, added to your rounds (takes no slot)" },
	OilLamp = { tag = "Rare", you = "Hold it: a bright light that keeps jackals back, and it never burns out" },
	Hourglass = { tag = "Rare", you = "Keep it on you: shows how long until night falls or the sun comes up" },
	GoldSkin = { tag = "Rare", you = "Drink it: full water, then it fills again by itself after 90 s" },
	Goggles = { tag = "Rare", you = "Keep it on you: sandstorms no longer blind you or blur your eyes" },
	Whip = { tag = "Rare", you = "Tap to crack it: hits hard what is in front, scares jackals, spurs your camel" },
	Darbuka = { tag = "Rare", you = "Tap to play a beat for the caravan" },
	CactusTap = { tag = "Water", you = "Stand by a cactus and press TAP: water for you, your camel and a small waterskin. Once a cactus" },
	Binoculars = { tag = "Goods", you = "Hold it and press LOOK to see far down the road. A trader pays well for it" },
	Painting = { tag = "Goods", you = "A painting of the desert. A trader pays well for it" },
}

local function tagOf(id: string, group: string?): string
	if EXTRA[id] then
		return EXTRA[id].tag
	end
	local u = Cargo.USE[id]
	if Enemies.WEAPONS[id] then
		return "Weapon"
	elseif u and u.stat == "Thirst" then
		return "Water"
	elseif u and u.verb == "Eat" then
		return "Food"
	elseif u and u.verb == "Bandage" then
		return "Heal"
	elseif Cargo.CAMEL_FOOD[id] and Cargo.CAMEL_FOOD[id].stat ~= "Wound" then
		return "Camel"
	elseif u and u.stat == "Fire" then
		return "Fire"
	elseif u and u.stat == "Tent" then
		return "Camp"
	elseif Cargo.CAMEL_FOOD[id] then
		return "Camel"
	elseif group == "Trade" then
		return "Goods"
	elseif group == "Relic" then
		return "Relic"
	end
	return "Tool"
end

export type Info = { name: string, tag: string, tagText: string, tagColor: any, you: string?, camel: string?, weight: string }

function ItemInfo.get(id: string): Info
	local it: any = Items.BY_ID[id] or { name = id, kg = 0, slots = 1 }
	local tag = tagOf(id, it.group)
	local t = ItemInfo.TAGS[tag]
	local you: string? = nil
	local u = Cargo.USE[id]
	local w = Enemies.WEAPONS[id]
	if EXTRA[id] then
		you = EXTRA[id].you
	elseif w then
		you = if w.kind == "shot"
			then string.format("Shoots far: %d damage, reloads in %.1f s", w.damage, w.cooldown)
			else string.format("Swing it: %d damage a hit", w.damage)
	elseif u then
		if u.stat == "Fire" then
			you = "Burn it for a campfire (" .. u.text .. ")"
		elseif u.stat == "Tent" then
			you = "Pitch it at camp: shelter and a bed for the night"
		else
			you = u.verb .. " it: " .. u.text
		end
	elseif it.group == "Trade" then
		you = "Sell it: oases pay some, the city pays most"
	elseif it.group == "Relic" then
		you = "A rare find: worth a fortune in the city"
	elseif Cargo.CAMEL_FOOD[id] then
		you = "For your camel: hold it close and press " .. Cargo.CAMEL_FOOD[id].word
	else
		you = "No use on the road: worth a few silver to a trader"
	end
	local camel: string? = nil
	local f = Cargo.CAMEL_FOOD[id]
	if f then
		if f.stat == "Lock" then
			camel = string.format("Camel: raiders cannot rob its bags (holds %d tries)", f.amount)
		elseif f.stat == "Bell" then
			camel = string.format("Camel: hears your call %d%% farther", math.floor((f.amount - 1) * 100 + 0.5))
		elseif f.stat == "Wound" then
			camel = string.format("Camel: treats wounds (+%d)", f.amount)
		else
			camel = string.format("Camel: +%d %s", f.amount, if f.word == "WATER" then "water" else "feed")
		end
	end
	local where = if it.small then "fits your bag" elseif (it.slots or 1) > 1 then "2 camel slots" else "camel or arms"
	return { name = it.name, tag = tag, tagText = t.text, tagColor = t.color, you = you, camel = camel, weight = string.format("%d kg  ·  %s", it.kg or 0, where) }
end

return ItemInfo
