local out = {}
local list = {}
local scripts = game:GetService("StarterPlayer").StarterPlayerScripts
local assets, takes = require(scripts:FindFirstChild("Assets", true)), require(scripts:FindFirstChild("Recordings", true))
for name, id in assets.Sounds do
	list[name] = { Id = id, To = 0 }
end
for name, take in takes.Effects do
	list[name] = { Id = "rbxassetid://" .. take.Id, To = take.To }
end
for name, songs in takes.Songs do
	for index, song in songs do
		list["Song " .. name .. index] = { Id = "rbxassetid://" .. song.Id, To = 30 }
	end
end
local all, sounds = 0, {}
for name, row in list do
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = row.Id
	sound.Parent = game:GetService("SoundService")
	sounds[name] = sound
	all += 1
end
local fails = {}
local batch = {}
for _, sound in sounds do
	table.insert(batch, sound)
end
local states = {}
task.spawn(function()
	game:GetService("ContentProvider"):PreloadAsync(batch, function(id, status)
		states[id] = status.Name
	end)
end)
local limit = os.clock() + 60
local ready = 0
repeat
	task.wait(0.5)
	ready = 0
	for _, sound in sounds do
		if sound.IsLoaded and sound.TimeLength > 0 then
			ready += 1
		end
	end
until ready == all or os.clock() > limit
for name, sound in sounds do
	if not sound.IsLoaded or sound.TimeLength <= 0 then
		table.insert(fails, name .. " " .. tostring(states[sound.SoundId]))
	elseif list[name].To > sound.TimeLength + 0.05 then
		table.insert(fails, string.format("%s window %.2f past the end %.2f", name, list[name].To, sound.TimeLength))
	end
end
table.insert(out, ready .. " of " .. all .. " sounds loaded")
table.insert(out, "problems: " .. table.concat(fails, ", "))
return table.concat(out, "\n")
