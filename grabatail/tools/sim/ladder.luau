local Play = require("./play")
local Rebirth, Worlds = Play.shared("Rebirth"), Play.shared("Worlds")
local failed = 0
local function check(name: string, ok: boolean)
	if not ok then
		failed += 1
		print("FAIL " .. name)
	end
end
for count = 0, 7 do
	local step = Rebirth.step(count)
	local best = Worlds.List[step.World].From
	local world, need = Rebirth.opens(count, best)
	check("step " .. count .. " is reachable", Rebirth.lock(step.World, count, 0) == nil)
	check("rebirth " .. count + 1 .. " opens the next zone", world ~= nil and need == count + 1 and Worlds.Index[world.Name] == step.World + 1)
	check("the road stops at that zone", Rebirth.gate(0, count, best) == (world and world.From))
	check("cost grows " .. count, step.Coins > (if count > 0 then Rebirth.step(count - 1).Coins else 0))
end
for index, world in Worlds.List do
	if not world.Own then
		check("old saves keep " .. world.Name, Rebirth.lock(index, 0, world.From) == nil)
	end
end
local rift = Worlds.Index.Rift
check("rift stays open for old saves with 6", Rebirth.lock(rift, 6, Worlds.List[rift].From) == nil)
check("rift is shut for 6 without the distance", Rebirth.lock(rift, 6, 60000) == 7)
check("no rebirth after the last", Rebirth.step(Rebirth.Most) == nil)
print("failed", failed)
