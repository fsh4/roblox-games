--!strict
local Animals = require(script.Parent.Animals)
local Catch = require(script.Parent.Catch)
local Config = require(script.Parent.Config)

export type Cargo = { K: number, Name: string, Variant: number, World: number, Worth: number, Sure: boolean?, Size: number }

local Cart = {}

function Cart.hold(name: string, variant: number): number
	return Config.Cart.Hold[Animals.ByName[name].Rarity] + Config.Cart.Skin[variant]
end

function Cart.room(top: number, big: boolean?): number
	local room = if big then 1 else 0
	for _, from in Config.Cart.Slots do
		if top >= from - 1 then
			room += 1
		end
	end
	return math.max(1, room)
end

function Cart.worth(name: string, variant: number, size: number?): number
	return Animals.ByName[name].Income * Animals.Variants[variant].Pay * Catch.Sizes[size or 1].Pay
end

function Cart.cargo(k: number, name: string, variant: number, world: number, size: number?): Cargo
	return { K = k, Name = name, Variant = variant, World = world, Size = size or 1, Worth = Cart.worth(name, variant, size) }
end

function Cart.least(list: { Cargo }): number
	local at = 1
	for index, cargo in list do
		if (cargo.Worth < list[at].Worth and not cargo.Sure) or (list[at].Sure and not cargo.Sure) then
			at = index
		end
	end
	return at
end

function Cart.stow(cart: { Cargo }, pack: { Cargo }, room: number): Cargo?
	if #cart <= room then
		return nil
	end
	local out = table.remove(cart, Cart.least(cart)) :: Cargo
	table.insert(pack, out)
	if #cart + #pack > Config.Cart.Most then
		return table.remove(pack, Cart.least(pack))
	end
	return nil
end

function Cart.lift(cart: { Cargo }, pack: { Cargo }, room: number)
	while #cart < room and #pack > 0 do
		table.insert(cart, table.remove(pack, Cart.best(pack)) :: Cargo)
	end
end

function Cart.best(list: { Cargo }): number
	local at = 1
	for index, cargo in list do
		if cargo.Worth > list[at].Worth then
			at = index
		end
	end
	return at
end

return Cart
