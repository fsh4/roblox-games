--!strict
local Lighting = game:GetService("Lighting")

local Low = { On = false }
local acts: { (on: boolean) -> () } = {}

function Low.watch(act: (on: boolean) -> ())
	table.insert(acts, act)
	if Low.On then
		act(true)
	end
end

function Low.set(on: boolean)
	if on == Low.On then
		return
	end
	Low.On = on
	for _, act in acts do
		act(on)
	end
end

Low.watch(function(on)
	(Lighting:WaitForChild("Bloom") :: BloomEffect).Enabled = not on
end)

return Low
