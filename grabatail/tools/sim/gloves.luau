local Play = require("./play")
local shared = Play.shared
local fs = require("@lune/fs")
local Gloves = shared("Gloves")
local list = Gloves.List
local shop = fs.readFile("src/client/UI/Shop.luau")
local icons = fs.readFile("src/client/UI/Icons.luau")
local bad = 0
local function check(name, ok, more)
	print(if ok then "ok  " else "FAIL", name, more or "")
	bad += if ok then 0 else 1
end
local seen = {}
local least, most, soft, hard = math.huge, 0, math.huge, 0
for index, glove in list do
	check(glove.Id .. " is known once", not seen[glove.Id] and Gloves.Index[glove.Id] == index)
	seen[glove.Id] = true
	check(glove.Id .. " has a card colour and an icon", string.find(shop, glove.Id .. " = \"", 1, true) ~= nil and string.find(icons, "Glove" .. glove.Id, 1, true) ~= nil)
	local before = Gloves.before(glove.Id)
	if before then
		local hold = (1 - before.Save) / (1 - glove.Save)
		least, most = math.min(least, hold), math.max(most, hold)
		if index > 2 then
			local step = glove.Price / before.Price
			soft, hard = math.min(soft, step), math.max(hard, step)
			check(glove.Id .. " costs 4 to 13 times the one before", step >= 4 and step <= 13, string.format("%.1f", step))
		end
		check(glove.Id .. " holds 3 to 16 percent longer", hold >= 1.03 and hold <= 1.16, string.format("%.3f", hold))
		check(glove.Id .. " is never worse", glove.Luck > before.Luck and glove.Coins >= before.Coins and glove.Reach >= before.Reach)
	end
end
check("grip never becomes free", list[#list].Save <= 0.8, list[#list].Save)
local owned = { Bare = true }
for index = 2, #list do
	local pick = Gloves.next(owned)
	check("next is " .. list[index].Id, pick == list[index] and Gloves.open(owned, list[index].Id) and (index == #list or not Gloves.open(owned, list[index + 1].Id)))
	owned[list[index].Id] = true
end
check("after the last there is none", Gloves.next(owned) == nil)
check("an unknown glove is shut", not Gloves.open(owned, "Nope"))
print(string.format("price steps %.1f to %.1f, hold steps %.3f to %.3f", soft, hard, least, most))
print("failed", bad)
