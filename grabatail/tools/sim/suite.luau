local Engine = require("./engine")
local World = require("./world")

local Suite = { Pass = 0, Fail = 0 }
local net

function Suite.boot()
	Suite.Game = World.load("build/game.rbxl")
	net = Suite.Game:GetService("ReplicatedStorage").Net
	World.boot()
	World.run(0.5)
end

function Suite.check(name, ok, extra)
	if ok then
		Suite.Pass += 1
	else
		Suite.Fail += 1
		print("FAIL " .. name .. (if extra ~= nil then "  [" .. tostring(extra) .. "]" else ""))
	end
end

local function ctx(player)
	return { side = "client", key = "t" .. player.UserId, player = player }
end

function Suite.send(player, ...)
	Engine.Context = ctx(player)
	net.Act:FireServer(...)
end

function Suite.act(player, ...)
	Suite.send(player, ...)
	World.run(0.25)
end

function Suite.state(player, list)
	Engine.Context = ctx(player)
	net.State:FireServer(list)
end

function Suite.row(s, more)
	local list = { s, 0, 0, 2, 1, 1, s + 8, 0, 0, 0, 0, 0 }
	for key, value in more or {} do
		list[key] = value
	end
	return list
end

function Suite.listen(player)
	local log = { n = {} }
	Engine.Context = ctx(player)
	net.Tell.OnClientEvent:Connect(function(name, ...)
		log[name] = table.pack(...)
		log.n[name] = (log.n[name] or 0) + 1
		if name == "Patch" then
			for key, value in (...) do
				log["Patch_" .. key] = value
			end
		elseif name == "Pen" then
			log["Pen_" .. (...)[2]] = (...)
		end
	end)
	net.State.OnClientEvent:Connect(function(id, data)
		log.State = { id, data }
	end)
	Suite.send(player, "Hello")
	return log
end

function Suite.shared(name)
	return World.within(World.serverContext, function()
		return Engine.require(Suite.Game:GetService("ReplicatedStorage").Shared[name])
	end)
end

function Suite.arrive(id, name)
	local player = World.join(id, name)
	World.run(1.5)
	local log = Suite.listen(player)
	World.run(0.5)
	return player, log, World.server("Data").get(player)
end

function Suite.finish()
	print(Suite.Pass .. " passed, " .. Suite.Fail .. " failed, problems " .. World.problems())
end

return Suite
