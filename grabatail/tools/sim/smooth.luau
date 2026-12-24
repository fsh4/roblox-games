local process = require("@lune/process")
local World = require("./world")
World.load("build/game.rbxl", { 1280, 720 }, false)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(2)
local ctx = World.client(p)
local Run, Crate, Films, Reveal, Fx = World.module(ctx, "Run"), World.module(ctx, "Crate"), World.module(ctx, "Scenes.Films"), World.module(ctx, "UI.Reveal"), World.module(ctx, "Fx")
local profile = World.server("Data").get(p)
profile.Runs, profile.Best, profile.Trained = 9, 42000, 9e8
World.run(1)
Fx.shake = function() end
local wash, veil = Reveal.wash, 0
Reveal.wash = function(color, amount)
	veil = math.max(amount, 0)
	return wash(color, amount)
end
local name = process.args[1] or "TRex"
local on = false
local start, stop = Films.start, Films.stop
Films.start = function(set)
	on = true
	return start(set)
end
Films.stop = function(state)
	on = false
	return stop(state)
end
World.within(ctx, function()
	Run.State = "Result"
	Crate.play({ { Pet = { Id = 1, Name = name, Variant = 1, Size = 1, Odds = 9000 }, How = "Pen", Sold = 0, New = true } }, function() end)
end)
for _ = 1, 600 do
	if on then
		break
	end
	World.run(1 / 60, 60)
end
local camera = World.Engine.camera(World.Clients[p])
local last, flow, turn
local film = Films.of(name)
local function planned(t)
	for _, cut in film and film.Cuts or {} do
		if math.abs(t - cut) < 0.05 then
			return true
		end
	end
	return false
end
local cuts, time, steep, jump = 0, 0, 0, 0
while on and time < 20 do
	World.run(1 / 60, 60)
	time += 1 / 60
	local now = camera.CFrame
	if last then
		local move = now.Position - last.Position
		local angle = math.deg(math.acos(math.clamp(now.LookVector:Dot(last.LookVector), -1, 1)))
		if veil < 0.97 and flow and not planned(time) then
			local change, twist = (move - flow).Magnitude, math.abs(angle - turn)
			steep, jump = math.max(steep, angle), math.max(jump, change)
			if angle > 7 or change > 5 or twist > 2 then
				cuts += 1
				print(string.format("  %s %.2f s: step %.1f studs, change %.1f, turn %.1f deg, twist %.1f, veil %.2f", name, time, move.Magnitude, change, angle, twist, veil))
			end
		end
		if veil < 0.97 then
			flow, turn = move, angle
		else
			flow = nil
		end
	end
	last = now
end
print(string.format("%s %s: %.1f s, visible cuts %d, most turn %.1f deg/frame, most change %.1f studs/frame, problems %d", if cuts == 0 and time > 3 then "ok  " else "FAIL", name, time, cuts, steep, jump, World.problems()))
