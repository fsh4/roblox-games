--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local net = ReplicatedStorage:WaitForChild("Net")
local Act = net:WaitForChild("Act") :: RemoteEvent
local Out = net:WaitForChild("Tell") :: RemoteEvent
local State = net:WaitForChild("State") :: UnreliableRemoteEvent

local Tell = {}
local handlers: { [string]: (Player, ...any) -> () } = {}
local budget: { [Player]: { T: number, N: number } } = {}
local heard: { [Player]: number } = {}
local stateFn: ((Player, any) -> ())?

function Tell.on(name: string, fn: (Player, ...any) -> ())
	handlers[name] = fn
end

function Tell.onState(fn: (Player, any) -> ())
	stateFn = fn
end

function Tell.to(player: Player, name: string, ...: any)
	Out:FireClient(player, name, ...)
end

function Tell.all(name: string, ...: any)
	Out:FireAllClients(name, ...)
end

function Tell.others(player: Player, name: string, ...: any)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			Out:FireClient(other, name, ...)
		end
	end
end

function Tell.state(player: Player, from: Player, data: any)
	State:FireClient(player, from.UserId, data)
end

function Tell.start()
	Act.OnServerEvent:Connect(function(player, name, ...)
		local now = os.clock()
		local b = budget[player]
		if not b then
			b = { T = now, N = 0 }
			budget[player] = b
		end
		if now - b.T > 1 then
			b.T, b.N = now, 0
		end
		b.N += 1
		if b.N > 30 or type(name) ~= "string" then
			return
		end
		local fn = handlers[name]
		if fn then
			fn(player, ...)
		end
	end)
	State.OnServerEvent:Connect(function(player, data)
		local now = os.clock()
		if stateFn and now - (heard[player] or 0) > 0.04 then
			heard[player] = now
			stateFn(player, data)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		budget[player] = nil
		heard[player] = nil
	end)
end

return Tell
