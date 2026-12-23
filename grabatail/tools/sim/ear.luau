local fs = require("@lune/fs")
local serde = require("@lune/serde")
local World = require("./world")
local Bot = require("./bot")
local Engine = World.Engine
World.load("build/game.rbxl", nil, false)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
World.run(0.6)
local c1 = World.client(p1)
World.run(1)
Engine.Ear = {}
local begin = Engine.Time
local bot = Bot.new(c1, 0.75, false)
bot.after = "Home"
local SoundService = World.module(c1, "Sound")
local marks, loops, songs = {}, {}, {}
local Run = World.module(c1, "Run")
local last = ""
local tick = 0
World.run(70, 30, function()
	Bot.step(bot, 1 / 30)
	local sim = Run.now()
	local now = Run.State .. ":" .. (if sim and Run.State == "Run" then sim.Phase else "")
	if now ~= last then
		last = now
		table.insert(marks, { t = Engine.Time - begin, name = now })
	end
	tick += 1
	if tick % 3 == 0 then
		for _, sound in SoundService.now() do
			table.insert(loops, { t = Engine.Time - begin, name = sound.Name, volume = sound.Volume, speed = sound.PlaybackSpeed, id = tostring(sound.SoundId) })
		end
	end
end)
for _, row in Engine.Ear do
	row.t -= begin
end
fs.writeFile("build/ear.json", serde.encode("json", { plays = Engine.Ear, loops = loops, marks = marks }))
print(#Engine.Ear, "plays", #loops, "loop samples", "problems", World.problems())
