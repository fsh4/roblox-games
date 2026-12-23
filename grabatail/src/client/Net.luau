--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local net = ReplicatedStorage:WaitForChild("Net")
local Act = net:WaitForChild("Act") :: RemoteEvent
local In = net:WaitForChild("Tell") :: RemoteEvent
local State = net:WaitForChild("State") :: UnreliableRemoteEvent

local Net = {}
local handlers: { [string]: { (...any) -> () } } = {}
local early: { { any } } = {}
local open = false

function Net.on(name: string, fn: (...any) -> ())
	handlers[name] = handlers[name] or {}
	table.insert(handlers[name], fn)
end

function Net.send(name: string, ...: any)
	Act:FireServer(name, ...)
end

function Net.state(data: { number })
	State:FireServer(data)
end

Net.Remote = nil :: ((number, { number }) -> ())?

local function route(name: string, ...: any)
	for _, fn in handlers[name] or {} do
		task.spawn(fn, ...)
	end
end

In.OnClientEvent:Connect(function(name, ...)
	if open then
		route(name, ...)
	else
		table.insert(early, { name, ... })
	end
end)

State.OnClientEvent:Connect(function(id, data)
	local fn = Net.Remote
	if fn then
		fn(id, data)
	end
end)

function Net.open()
	open = true
	for _, row in early do
		route(row[1], table.unpack(row, 2))
	end
	table.clear(early)
	Net.send("Hello")
	Net.send("Boards")
	Net.send("Pens")
end

return Net
