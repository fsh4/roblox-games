--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sane = require(script.Parent.Sane)

local net = ReplicatedStorage:WaitForChild("Net")
local Act = net:WaitForChild("Act") :: RemoteEvent
local Out = net:WaitForChild("Tell") :: RemoteEvent
local State = net:WaitForChild("State") :: UnreliableRemoteEvent

local Tell = {}
local handlers: { [string]: (Player, ...any) -> () } = {}
local budget: { [Player]: { T: number, N: number } } = {}
local heard: { [Player]: number } = {}
local stateFn: ((Player, any) -> ())?

type Pace = { Most: number, Every: number }
type Jar = { Left: number, At: number }
local USUAL: Pace = { Most = 12, Every = 0.1 }
local PACE: { [string]: Pace } = {
	JarGive = { Most = 2, Every = 1 }, TugIn = { Most = 3, Every = 1 }, TugPull = { Most = 4, Every = 0.4 }, TugOut = { Most = 4, Every = 0.5 },
	RaceIn = { Most = 5, Every = 0.5 }, RaceOut = { Most = 3, Every = 1 }, RaceTurn = { Most = 14, Every = 0.08 }, HeistGrab = { Most = 3, Every = 0.5 },
	Start = { Most = 5, Every = 5 }, Follow = { Most = 4, Every = 4 }, Hello = { Most = 3, Every = 6 }, Boards = { Most = 3, Every = 5 }, Pens = { Most = 3, Every = 5 }, Nap = { Most = 3, Every = 5 },
	Reset = { Most = 3, Every = 3 }, Home = { Most = 5, Every = 1 }, Over = { Most = 4, Every = 1 }, Spare = { Most = 5, Every = 1 }, Step = { Most = 10, Every = 1 },
	Buy = { Most = 5, Every = 0.4 }, Bar = { Most = 4, Every = 0.5 }, Wear = { Most = 6, Every = 0.25 }, WearBest = { Most = 3, Every = 1 }, Gift = { Most = 3, Every = 2 }, Rebirth = { Most = 3, Every = 2 },
	Quest = { Most = 5, Every = 0.5 }, Album = { Most = 8, Every = 0.3 }, Learn = { Most = 8, Every = 1 }, Scene = { Most = 6, Every = 2 }, Fault = { Most = 8, Every = 10 }, Cube = { Most = 5, Every = 0.4 },
	Train = { Most = 6, Every = 0.5 }, TradeAsk = { Most = 3, Every = 2 }, TradeYes = { Most = 3, Every = 1 }, TradePut = { Most = 10, Every = 0.2 }, TradeReady = { Most = 5, Every = 0.4 }, TradeStop = { Most = 3, Every = 1 },
	Potion = { Most = 3, Every = 0.8 }, TradeBottle = { Most = 10, Every = 0.2 }, Brew = { Most = 3, Every = 0.8 }, Sip = { Most = 4, Every = 0.5 }, Exist = { Most = 8, Every = 0.4 },
}
local jars: { [Player]: { [string]: Jar } } = {}

local function spend(player: Player, name: string, now: number): boolean
	local mine = jars[player]
	if not mine then
		mine = {}
		jars[player] = mine
	end
	local pace = PACE[name] or USUAL
	local jar = mine[name]
	if not jar then
		jar = { Left = pace.Most, At = now }
		mine[name] = jar
	end
	jar.Left = math.min(pace.Most, jar.Left + (now - jar.At) / pace.Every)
	jar.At = now
	if jar.Left < 1 then
		return false
	end
	jar.Left -= 1
	return true
end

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
		if fn and spend(player, name, now) and Sane.sound(...) then
			fn(player, ...)
		end
	end)
	State.OnServerEvent:Connect(function(player, data)
		local now = os.clock()
		if stateFn and now - (heard[player] or 0) > 0.04 and type(data) == "table" and Sane.sound(data) then
			heard[player] = now
			stateFn(player, data)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		budget[player], jars[player] = nil, nil
		heard[player] = nil
	end)
end

return Tell
