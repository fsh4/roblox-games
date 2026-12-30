--!strict
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Stampede = require(Shared.Stampede)

type Book = { Version: number, List: { Stampede.Call } }

local Calls = {}
Calls.Changed = {} :: { () -> () }
local TOPIC, MAP, KEY = "calls1", "Calls1", "book"
local POLL, MOST, LONGEST, LONG = 45, 10, 1800, 900
local here: { Stampede.Call } = {}
local shown = ""
local book: Book = { Version = 0, List = {} }

local function now(): number
	return workspace:GetServerTimeNow()
end

local function fresh(list: { Stampede.Call }): { Stampede.Call }
	local t, out = now(), {}
	for _, call in list do
		if call.Till > t then
			table.insert(out, call)
		end
	end
	return out
end

local function show()
	here, book.List = fresh(here), fresh(book.List)
	local all = table.clone(here)
	table.move(book.List, 1, #book.List, #all + 1, all)
	local line = Stampede.pack(all)
	if shown ~= line then
		shown = line
		workspace:SetAttribute(Stampede.Attribute, if line == "" then nil else line)
		for _, fn in Calls.Changed do
			task.spawn(fn)
		end
	end
end

local function read(value: any): Book?
	if type(value) ~= "string" or #value > 1000 then
		return nil
	end
	local ok, row = pcall(HttpService.JSONDecode, HttpService, value)
	if not ok or type(row) ~= "table" or type(row.V) ~= "number" or not (row.V <= (now() + 3600) * 10) or type(row.L) ~= "string" then
		return nil
	end
	local t, list = now(), {}
	for _, call in Stampede.unpack(row.L) do
		if #list < MOST and call.Till > t and call.Till - t <= LONGEST + 60 and call.From <= t + 60 then
			table.insert(list, call)
		end
	end
	return { Version = row.V, List = list }
end

local function write(from: Book): string
	return HttpService:JSONEncode({ V = from.Version, L = Stampede.pack(from.List) })
end

local function take(value: any)
	local got = read(value)
	if got and got.Version > book.Version then
		book = got
		show()
	end
end

local function map(): any
	return MemoryStoreService:GetHashMap(MAP)
end

local function pull()
	local ok, value = pcall(function()
		return map():GetAsync(KEY)
	end)
	if ok then
		take(value)
	end
end

local function change(list: { Stampede.Call }, kind: number, call: Stampede.Call?): { Stampede.Call }
	local out = {}
	for _, old in fresh(list) do
		if old.Kind ~= kind and not (kind == 0 and call ~= nil) then
			table.insert(out, old)
		end
	end
	if call then
		table.insert(out, call)
	end
	while #out > MOST do
		table.remove(out, 1)
	end
	return out
end

local function push(kind: number, call: Stampede.Call?): boolean
	local wish: Book?
	local ok = pcall(function()
		map():UpdateAsync(KEY, function(value)
			local old = read(value) or { Version = 0, List = {} }
			wish = { Version = math.max(old.Version, book.Version, math.floor(now() * 10)) + 1, List = change(old.List, kind, call) }
			return write(wish :: Book)
		end, LONGEST + 60)
	end)
	if not ok or not wish then
		return false
	end
	local line = write(wish)
	take(line)
	pcall(function()
		MessagingService:PublishAsync(TOPIC, line)
	end)
	return true
end

local function make(kind: number, span: number, mute: boolean): Stampede.Call
	local t = now()
	return { Kind = kind, From = math.floor(t), Till = math.floor(t) + span, Id = math.floor(t), Mute = mute }
end

local function set(kind: number, call: Stampede.Call?, all: boolean): boolean
	if all then
		here = change(here, kind, nil)
		return push(kind, call)
	end
	here = change(here, kind, call)
	show()
	return true
end

function Calls.start(): ()
	task.spawn(function()
		for try = 1, 5 do
			local ok = pcall(function()
				MessagingService:SubscribeAsync(TOPIC, function(message)
					take(message.Data)
				end)
			end)
			if ok then
				break
			end
			task.wait(try * 5)
		end
	end)
	task.spawn(function()
		pull()
		while true do
			task.wait(POLL + math.random() * 10)
			pull()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			show()
		end
	end)
end

function Calls.begin(kind: number, span: number, all: boolean): boolean
	return set(kind, make(kind, span, false), all)
end

function Calls.stop(kind: number, all: boolean): boolean
	local live = Stampede.find(now(), kind)
	if not live then
		return false
	end
	return set(kind, make(kind, math.clamp(math.ceil(live.Left) + 1, 1, LONGEST), true), all)
end

function Calls.quiet(all: boolean): boolean
	return set(0, make(0, LONG, true), all)
end

function Calls.normal(all: boolean): boolean
	here = {}
	show()
	if not all then
		return true
	end
	local wish: Book?
	local ok = pcall(function()
		map():UpdateAsync(KEY, function(value)
			local old = read(value)
			wish = { Version = math.max(if old then old.Version else 0, book.Version, math.floor(now() * 10)) + 1, List = {} }
			return write(wish :: Book)
		end, LONGEST + 60)
	end)
	if ok and wish then
		take(write(wish))
		pcall(function()
			MessagingService:PublishAsync(TOPIC, write(wish))
		end)
	end
	return ok
end

return Calls
