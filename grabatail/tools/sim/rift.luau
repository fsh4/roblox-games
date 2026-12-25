local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local Engine = World.Engine
local what = process.args[1] or "zone"
local phone = process.args[2] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(0.8)
local function shared(name)
	return World.within(World.serverContext, function()
		local at = World.game:GetService("ReplicatedStorage").Shared
		for _, part in string.split(name, ".") do
			at = at[part]
		end
		return Engine.require(at)
	end)
end
local Data, Runs, Worlds, Rift = World.server("Data"), World.server("Runs"), shared("Worlds"), shared("Rift")
local space = World.game:GetService("Workspace")
local profile = Data.get(p)
profile.Runs, profile.Gift.Day = 9, Runs.day()
profile.Trained, profile.Glove, profile.Gloves.Rainbow = 9e10, "Rainbow", true
profile.Rebirths = if what == "gate" then 2 else 6
profile.Best = if what == "gate" then Worlds.List[9].From - 700 else 76000
if what == "hub" then
	profile.Rebirths, profile.Best = 2, 40000
end
local ctx = World.client(p)
local bot = Bot.new(ctx, 0.9)
local bad = 0
local function check(name, ok, note)
	if not ok then
		bad += 1
	end
	print(if ok then "ok" else "FAIL", name, note or "")
end
space:SetAttribute("WildKind", 0)
space:SetAttribute("WildTill", space:GetServerTimeNow() + 4000)
World.run(1)
local shots = 0
local function snap()
	shots += 1
	World.snapshot((if phone then "m_" else "") .. "rift_" .. what .. shots, p)
end
local function ride(time, stop)
	World.run(time, 30, function()
		local sim = bot.Run.now()
		if sim then
			sim.Grip = sim.Max
		end
		Bot.step(bot, 1 / 30)
		if stop and sim and stop(sim) then
			return false
		end
	end)
	return bot.Run.now()
end
local function begin(index)
	World.within(ctx, function()
		bot.Run.begin(index, true)
	end)
end

if what == "hub" then
	World.run(4)
	local V, C = Engine.Body and require("@lune/roblox").Vector3, require("@lune/roblox").CFrame
	local x = { 9, 11 }
	for _, index in x do
		local mouth = (function()
			local g = shared("Data.World")
			local gate = g.Hub.gates[Worlds.List[index].Name]
			return V.new(gate.x, 0, gate.z)
		end)()
		p.Character.HumanoidRootPart.CFrame = C.lookAt(mouth + V.new(0, 3, 30), mouth + V.new(0, 3, 0))
		World.run(1.5, 30, function()
			World.view(p).CFrame = C.lookAt(mouth + V.new(0, 11, 46), mouth + V.new(0, 5, 0))
		end)
		snap()
	end
elseif what == "gate" then
	begin(8)
	World.run(1)
	local sim = bot.Run.now()
	check("gate set", sim and sim.Gate == Worlds.List[9].From, sim and sim.Gate)
	sim = ride(12, function(s) return s.Phase == "Drag" end)
	local move = Worlds.List[9].From - 380 - sim.S
	for _, other in sim.Herd do
		other.S += move
	end
	if not table.find(sim.Herd, sim.Mount) then
		sim.Mount.S += move
	end
	sim.S += move
	sim.Top = sim.S
	sim = ride(20, function(s) return s.Gate - s.S < 90 end)
	snap()
	sim = ride(20, function(s) return s.Phase == "Over" end)
	check("shut", sim and sim.Shoved, sim and sim.Phase)
	World.run(0.25)
	snap()
	World.run(0.7)
	snap()
	check("not past", sim.Top < sim.Gate, sim.Top)
	World.run(4)
	check("best kept under", profile.Best < Worlds.List[9].From, profile.Best)
else
	begin(11)
	World.run(1)
	local sim = bot.Run.now()
	check("in the Rift", sim and Worlds.at(sim.S + 60) == Rift.Index)
	if what == "roar" then
		sim = ride(12, function(s) return s.Phase == "Drag" end)
		for index = #sim.Herd, 1, -1 do
			if sim.Herd[index] ~= sim.Mount and sim.Herd[index].S - sim.S < 130 then
				table.remove(sim.Herd, index)
			end
		end
		sim:call(790001, "AmberRaptor", 1)
		local raptor = sim.Herd[#sim.Herd]
		for _, other in sim.Herd do
			if other.Name == "AmberRaptor" then
				raptor = other
			end
		end
		raptor.S = sim.Mount.S + 40
		local seen, held = false, 0
		ride(20, function(s)
			if s.Mount and s.Mount ~= raptor and s.Phase == "Drag" then
				raptor.S, raptor.U, raptor.V = math.max(raptor.S, s.Mount.S + 28), s.U, s.Mount.V
				for index = #s.Herd, 1, -1 do
					local other = s.Herd[index]
					if other ~= raptor and other ~= s.Mount and other.S - s.S < 90 then
						table.remove(s.Herd, index)
					end
				end
			end
			held += 1
			if held >= 90 and s.Mount ~= raptor and s.Phase == "Drag" then
				s:grab(raptor, "Land", 0)
				held = -9999
			end
			if s.Roars and s.Roars > 0 then seen = true return true end end)
		World.run(0.35)
		snap()
		World.run(0.8)
		snap()
		local tiny = 0
		for _, other in sim.Herd do
			if other.Tiny then
				tiny += 1
			end
		end
		check("roared", seen, "tiny " .. tiny .. " " .. (sim.Mount and sim.Mount.Name or "none") .. " " .. raptor.S - sim.S)
	else
		local called
		ride(6)
		snap()
		local walls = 0
		for _ = 1, 3 do
			sim = ride(25, function(s)
				if s.Called and s.Called ~= called then
					called = s.Called
				end
				for _, item in s.Road:items(s.S // 200) do
					if item.Move == "Grow" and item.S - s.S > 30 and item.S - s.S < 80 then
						return true
					end
				end
			end)
			walls += 1
			snap()
			ride(1.5)
		end
		sim = ride(120, function(s)
			for _, other in s.Herd do
				if other.Called and other.S - s.S < 70 then
					called = other
					return true
				end
			end
		end)
		snap()
		check("called", called ~= nil, called and called.Name)
		check("server calls", profile.Calls >= 0, profile.Calls)
	end
end
World.write("build/" .. (if phone then "m" else "") .. "rift" .. what .. ".json")
print(what, bot.Run.State, shots, "bad", bad, "problems", World.problems())
