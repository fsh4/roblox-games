local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local fs = require("@lune/fs")

local Engine = {}
local Instance = roblox.Instance
local Vector3, CFrame, Color3, UDim2, Vector2 = roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.UDim2, roblox.Vector2

Engine.Time = 0
Engine.Epoch = 1000
Engine.Context = nil
Engine.Errors = {}
Engine.Log = {}
Engine.Counts = {}
Engine.Latency = 0.05

local sleeping, deferred = {}, {}
local contextOf = setmetatable({}, { __mode = "k" })

local function report(message, trace)
	local text = tostring(message) .. "\n" .. (trace or "")
	if not Engine.Errors[text] then
		Engine.Errors[text] = 0
		table.insert(Engine.Log, text)
	end
	Engine.Errors[text] += 1
end

local function resume(thread, ...)
	if coroutine.status(thread) ~= "suspended" then
		return
	end
	local before = Engine.Context
	Engine.Context = contextOf[thread] or before
	local ok, err = coroutine.resume(thread, ...)
	Engine.Context = before
	if not ok then
		report(err, debug.traceback(thread))
	end
end

local function launch(fn, context, ...)
	local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
	contextOf[thread] = contextOf[thread] or context or Engine.Context
	resume(thread, ...)
	return thread
end

local task = {}
function task.spawn(fn, ...)
	return launch(fn, nil, ...)
end
function task.defer(fn, ...)
	local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
	contextOf[thread] = contextOf[thread] or Engine.Context
	table.insert(deferred, { thread, table.pack(...) })
	return thread
end
function task.delay(time, fn, ...)
	local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
	contextOf[thread] = contextOf[thread] or Engine.Context
	table.insert(sleeping, { At = Engine.Time + math.max(time or 0, 1 / 240), Thread = thread, Args = table.pack(...) })
	return thread
end
function task.wait(time)
	local started = Engine.Time
	table.insert(sleeping, { At = Engine.Time + math.max(time or 0, 1 / 240), Thread = coroutine.running(), Args = table.pack() })
	coroutine.yield()
	return Engine.Time - started
end
function task.cancel(thread)
	pcall(coroutine.close, thread)
end
Engine.task = task

local Signal = {}
Signal.__index = Signal
function Signal.new()
	return setmetatable({ list = {} }, Signal)
end
function Signal:Connect(fn)
	assert(type(fn) == "function", "Connect expects a function")
	local item = { fn = fn, ctx = Engine.Context, Connected = true }
	function item.Disconnect()
		item.Connected = false
		local i = table.find(self.list, item)
		if i then
			table.remove(self.list, i)
		end
	end
	table.insert(self.list, item)
	return item
end
function Signal:Once(fn)
	local c
	c = self:Connect(function(...)
		c.Disconnect()
		fn(...)
	end)
	return c
end
function Signal:Wait()
	local thread = coroutine.running()
	self:Once(function(...)
		task.defer(thread, ...)
	end)
	return coroutine.yield()
end
function Signal:Fire(...)
	for _, item in table.clone(self.list) do
		if item.Connected then
			launch(item.fn, item.ctx, ...)
		end
	end
end
Engine.Signal = Signal


local tagged = {}
local function data(inst)
	local item = tagged[inst]
	if not item then
		item = {}
		tagged[inst] = item
	end
	return item
end
Engine.data = data

local function signal(inst, name)
	local item = data(inst)
	item.signals = item.signals or {}
	item.signals[name] = item.signals[name] or Signal.new()
	return item.signals[name]
end
Engine.signal = signal

local function event(class, name)
	roblox.implementProperty(class, name, function(inst)
		return signal(inst, name)
	end)
end

local events = {
	Players = { "PlayerAdded", "PlayerRemoving" },
	GuiService = { "MenuOpened", "MenuClosed" },
	Player = { "CharacterRemoving", "CharacterAdded" },
	Humanoid = { "Died", "HealthChanged" },
	RunService = { "Heartbeat", "PreSimulation", "PreRender", "RenderStepped", "Stepped" },
	RemoteEvent = { "OnServerEvent", "OnClientEvent" },
	UnreliableRemoteEvent = { "OnServerEvent", "OnClientEvent" },
	BindableEvent = { "Event" },
	UserInputService = { "InputBegan", "InputChanged", "InputEnded", "WindowFocusReleased", "LastInputTypeChanged", "JumpRequest" },
	Sound = { "Ended" },
	GuiObject = { "MouseEnter", "MouseLeave", "InputBegan", "InputChanged", "InputEnded" },
	GuiButton = { "Activated", "MouseButton1Down", "MouseButton1Up" },
	ClickDetector = { "MouseClick" },
	TextBox = { "FocusLost", "Focused" },
	ScriptContext = { "Error" },
	MarketplaceService = { "PromptGamePassPurchaseFinished", "PromptProductPurchaseFinished" },
	DataModel = { "Loaded" },
	BasePart = { "Touched" },
	TextChatCommand = { "Triggered" },
	ProximityPromptService = { "PromptShown", "PromptHidden", "PromptTriggered" },
	ProximityPrompt = { "Triggered", "TriggerEnded", "PromptButtonHoldBegan", "PromptButtonHoldEnded" },
	Instance = { "DescendantAdded", "AncestryChanged", "Destroying" },
}
for class, list in events do
	for _, name in list do
		event(class, name)
	end
end

local function stored(class, name, default)
	roblox.implementProperty(class, name, function(inst)
		local value = data(inst)[name]
		if value == nil then
			return default
		end
		return value
	end, function(inst, value)
		data(inst)[name] = value
	end)
end
roblox.implementProperty("Players", "LocalPlayer", function()
	return Engine.Context and Engine.Context.player
end)
function Engine.camera(context)
	local main = Engine.game:GetService("Workspace"):FindFirstChild("Camera")
	if not context or not context.player then
		return main
	end
	if not context.camera then
		local copy = main:Clone()
		copy.Name = "Camera" .. context.player.UserId
		copy.Parent = nil
		context.camera = copy
	end
	return context.camera
end

roblox.implementProperty("MarketplaceService", "ProcessReceipt", function(inst)
	return data(inst).receipt
end, function(inst, value)
	data(inst).receipt = value
end)
roblox.implementProperty("TextChatService", "OnIncomingMessage", function(inst)
	return data(inst).incoming
end, function(inst, value)
	data(inst).incoming = value
end)
local function method(class, name, fn)
	roblox.implementMethod(class, name, fn)
end

method("Camera", "WorldToScreenPoint", function(inst, at)
	local wide, high = Engine.Wide or 1280, Engine.High or 720
	local spot = inst.CFrame:PointToObjectSpace(at)
	local tall = math.tan(math.rad(inst.FieldOfView) / 2)
	local x, y = spot.X / -spot.Z / tall / (wide / high), spot.Y / -spot.Z / tall
	return Vector3.new((x + 1) / 2 * wide, (1 - y) / 2 * high, -spot.Z), spot.Z < 0 and math.abs(x) < 1 and math.abs(y) < 1
end)

method("Camera", "ScreenPointToRay", function(inst, x, y)
	local wide, high = Engine.Wide or 1280, Engine.High or 720
	local tall = math.tan(math.rad(inst.FieldOfView) / 2)
	local way = Vector3.new((x / wide * 2 - 1) * tall * wide / high, (1 - y / high * 2) * tall, -1)
	return { Origin = inst.CFrame.Position, Direction = inst.CFrame:VectorToWorldSpace(way).Unit }
end)

local function rect(item)
	if item and item.Name == "TailsBar" then
		return 116, 12, (Engine.Wide or 1280) - 116, 46, 1
	elseif not item or not item:IsA("GuiObject") then
		return 0, 0, Engine.Wide or 1280, Engine.High or 720, 1
	end
	local x, y, w, h, k = rect(item.Parent)
	local own = item:FindFirstChildOfClass("UIScale")
	local size, at, anchor = item.Size, item.Position, item.AnchorPoint
	local scale = k * (if own then own.Scale else 1)
	local wide, high = w * size.X.Scale + size.X.Offset * scale, h * size.Y.Scale + size.Y.Offset * scale
	local grid = item.Parent and item.Parent:FindFirstChildOfClass("UIGridLayout")
	if grid then
		local pad = item.Parent:FindFirstChildOfClass("UIPadding")
		local left, top, right = 0, 0, 0
		if pad then
			left, top, right = pad.PaddingLeft.Offset * k, pad.PaddingTop.Offset * k, pad.PaddingRight.Offset * k
		end
		local cell, gap = grid.CellSize, grid.CellPadding
		local cw, ch, gx, gy = cell.X.Offset * k, cell.Y.Offset * k, gap.X.Offset * k, gap.Y.Offset * k
		local count = math.max(1, math.floor((w - left - right + gx) / (cw + gx) + 1e-6))
		local before = 0
		for _, other in item.Parent:GetChildren() do
			if other:IsA("GuiObject") and other ~= item and other.LayoutOrder < item.LayoutOrder then
				before += 1
			end
		end
		return x + left + (before % count) * (cw + gx), y + top + before // count * (ch + gy), cw, ch, k
	end
	return x + w * at.X.Scale + at.X.Offset * k - wide * anchor.X, y + h * at.Y.Scale + at.Y.Offset * k - high * anchor.Y, wide, high, scale
end
method("Instance", "SimSpot", function(inst)
	local x, y = rect(inst)
	return Vector2.new(x, y)
end)
method("Instance", "SimSpan", function(inst)
	local _, _, w, h = rect(inst)
	return Vector2.new(w, h)
end)
method("Instance", "WaitForChild", function(inst, name, limit)
	local started = Engine.Time
	while true do
		local found = inst:FindFirstChild(name)
		if found then
			return found
		end
		if limit and Engine.Time - started > limit then
			return nil
		end
		if not limit and Engine.Time - started > 10 then
			error("Infinite yield on " .. inst.Name .. ":WaitForChild(" .. name .. ")")
		end
		task.wait()
	end
end)
local gone = setmetatable({}, { __mode = "k" })
local function own(inst)
	if gone[data(inst)] then
		error("The Parent property of " .. inst.Name .. " is locked", 2)
	end
	return inst
end
method("Instance", "SoftDestroy", function(inst)
	gone[data(inst)] = true
	for _, item in inst:GetDescendants() do
		gone[data(item)] = true
		signal(item, "Destroying"):Fire()
		item.Parent = nil
	end
	signal(inst, "Destroying"):Fire()
	inst.Parent = nil
end)
Engine.Preloads = {}
local logoFails = require("@lune/process").env.LOGO_FAIL ~= nil
method("ContentProvider", "PreloadAsync", function(_, list, told)
	for _, item in list do
		assert(typeof(item) == "Instance" or (type(item) == "string" and item ~= ""), "PreloadAsync needs instances or ids")
		table.insert(Engine.Preloads, item)
	end
	task.wait(Engine.Slow or 0.1)
	if told then
		for _, item in list do
			local id = if type(item) == "string" then item elseif item:IsA("ImageLabel") then item.Image else ""
			told(id, if logoFails then Enum.AssetFetchStatus.Failure else Enum.AssetFetchStatus.Success)
		end
	end
end)
method("ReplicatedFirst", "RemoveDefaultLoadingScreen", function() end)
method("Instance", "GetPropertyChangedSignal", function(inst, name)
	return signal(inst, "Changed_" .. name)
end)
method("Instance", "GetAttributeChangedSignal", function(inst, name)
	return signal(inst, "Attr_" .. name)
end)
method("DataModel", "IsLoaded", function()
	return true
end)
method("DataModel", "BindToClose", function(inst, fn)
	local before = Engine.CloseHandler
	Engine.CloseHandler = function()
		if before then
			Engine.task.spawn(before)
		end
		fn()
	end
end)
stored("GuiService", "TouchControlsEnabled", true)
stored("GuiService", "SelectedObject", nil)
stored("Attachment", "WorldPosition", Vector3.zero)
method("Humanoid", "GetState", function()
	return roblox.Enum.HumanoidStateType.Running
end)
method("Humanoid", "SetStateEnabled", function() end)
method("Animator", "LoadAnimation", function()
	local on = false
	return {
		GetAttribute = function()
			return on
		end,
		Play = function()
			on = true
		end,
		Stop = function()
			on = false
		end,
		AdjustSpeed = function() end,
	}
end)
method("Trail", "Clear", function() end)
Engine.Bursts = {}
method("ParticleEmitter", "Emit", function(inst, count)
	local spot = inst.Parent
	table.insert(Engine.Bursts, { t = Engine.Time, n = count, at = if spot:IsA("Attachment") then spot.WorldPosition else spot.CFrame.Position, cf = spot.CFrame, item = inst })
end)
Engine.Actions = {}
for _, name in { "BindAction", "BindActionAtPriority" } do
	method("ContextActionService", name, function(_, id, fn, _touch, ...)
		local keys = { ... }
		if name == "BindActionAtPriority" then
			table.remove(keys, 1)
		end
		Engine.Actions[Engine.Context.key .. id] = { fn = fn, keys = keys, ctx = Engine.Context, id = id }
	end)
end
method("ContextActionService", "UnbindAction", function(_, id)
	Engine.Actions[Engine.Context.key .. id] = nil
end)
method("StarterGui", "SetCoreGuiEnabled", function() end)
method("Player", "Kick", function(inst, why)
	Engine.Kicked = why
end)
method("Players", "GetHumanoidDescriptionFromUserIdAsync", function()
	return Instance.new("HumanoidDescription")
end)
method("Players", "CreateHumanoidModelFromDescriptionAsync", function()
	return Engine.Body()
end)
method("RunService", "IsServer", function()
	return Engine.Context.side == "server"
end)
method("RunService", "IsClient", function()
	return Engine.Context.side == "client"
end)
method("RunService", "IsStudio", function()
	return Engine.Studio == true
end)
Engine.RenderSteps = {}
method("RunService", "BindToRenderStep", function(_, name, priority, fn)
	table.insert(Engine.RenderSteps, { name = name, priority = priority, fn = fn, ctx = Engine.Context })
end)
method("Workspace", "GetServerTimeNow", function()
	return Engine.Epoch + Engine.Time
end)
local function bulk(_, parts, frames)
	assert(#parts == #frames, "BulkMoveTo list lengths differ: " .. #parts .. " vs " .. #frames)
	for index, part in parts do
		part.CFrame = frames[index]
	end
	Engine.Counts.Bulk = (Engine.Counts.Bulk or 0) + #parts
end
method("Workspace", "BulkMoveTo", bulk)
method("Workspace", "Raycast", function(_, from, along)
	local high = if Engine.Floor then Engine.Floor(from) else 0
	return if from.Y >= high and from.Y + along.Y <= high then { Position = Vector3.new(from.X, high, from.Z) } else nil
end)
method("WorldModel", "BulkMoveTo", bulk)
method("PVInstance", "GetPivot", function(inst)
	if inst:IsA("Model") then
		local primary = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
		return if primary then primary.CFrame else CFrame.new()
	end
	return inst.CFrame
end)
method("PVInstance", "PivotTo", function(inst, target)
	if inst:IsA("Model") then
		local from = inst:GetPivot():Inverse()
		for _, part in inst:GetDescendants() do
			if part:IsA("BasePart") then
				part.CFrame = target * (from * part.CFrame)
			end
		end
	else
		inst.CFrame = target
	end
end)
method("BasePart", "CanSetNetworkOwnership", function()
	return true
end)
method("BasePart", "SetNetworkOwner", function() end)
method("Humanoid", "MoveTo", function(inst, point)
	data(inst).goal = point
end)
method("Humanoid", "ChangeState", function() end)
method("Players", "GetPlayers", function(inst)
	local list = {}
	for _, child in inst:GetChildren() do
		if child.ClassName == "Player" then
			table.insert(list, child)
		end
	end
	return list
end)
method("Players", "GetPlayerByUserId", function(inst, id)
	for _, child in inst:GetPlayers() do
		if child.UserId == id then
			return child
		end
	end
	return nil
end)
method("Players", "GetNameFromUserIdAsync", function(_, id)
	return "Player" .. id
end)
method("Sound", "Play", function(inst)
	inst:SetAttribute("Playing", true)
	Engine.Sounds = Engine.Sounds or {}
	Engine.Sounds[inst.Name] = (Engine.Sounds[inst.Name] or 0) + 1
	if Engine.Ear then
		local region = if inst.PlaybackRegionsEnabled then inst.PlaybackRegion else nil
		table.insert(Engine.Ear, { t = Engine.Time, name = inst.Name, id = tostring(inst.SoundId), volume = inst.Volume, speed = inst.PlaybackSpeed, from = if region then region.Min else 0, to = if region then region.Max else 0, loop = inst.Looped, far = inst.Parent ~= nil and inst.Parent.ClassName == "Part" })
	end
end)
method("Sound", "Stop", function(inst)
	inst:SetAttribute("Playing", false)
end)
method("Sound", "Pause", function(inst)
	inst:SetAttribute("Playing", false)
end)
method("Sound", "Resume", function(inst)
	inst:Play()
end)
method("GuiService", "IsTenFootInterface", function()
	return false
end)
method("UserInputService", "GetLastInputType", function(inst)
	return if inst.TouchEnabled then roblox.Enum.UserInputType.Touch else roblox.Enum.UserInputType.Keyboard
end)
method("UserInputService", "GetFocusedTextBox", function()
	return nil
end)
method("StarterGui", "SetCore", function() end)
Engine.Owned = {}
Engine.Flaky = 0
method("MarketplaceService", "UserOwnsGamePassAsync", function(_, id, pass)
	if Engine.Flaky > 0 then
		Engine.Flaky -= 1
		error("HTTP 429")
	end
	return (Engine.Owned[id] or {})[pass] == true
end)
method("MarketplaceService", "PromptGamePassPurchase", function() end)
method("MarketplaceService", "PromptProductPurchase", function() end)
method("SocialService", "CanSendGameInviteAsync", function()
	return true
end)
method("SocialService", "PromptGameInvite", function() end)
method("PhysicsService", "RegisterCollisionGroup", function() end)
method("PhysicsService", "CollisionGroupSetCollidable", function() end)
for _, name in { "LogOnboardingFunnelStepEvent", "LogCustomEvent", "LogEconomyEvent" } do
	method("AnalyticsService", name, function(_, player, a, b)
		table.insert(Engine.Analytics, { name, a, b })
	end)
end
Engine.Analytics = {}
Engine.Badges = {}
Engine.Messages = {}
Engine.Topics = {}
method("MessagingService", "PublishAsync", function(_, topic, data)
	table.insert(Engine.Messages, { topic, data })
end)
method("MessagingService", "SubscribeAsync", function(_, topic, fn)
	Engine.Topics[topic] = { fn, Engine.Context }
	return { Disconnect = function()
		Engine.Topics[topic] = nil
	end }
end)
Engine.Shelf = {}
method("MemoryStoreService", "GetHashMap", function(_, name)
	Engine.Shelf[name] = Engine.Shelf[name] or {}
	local rows = Engine.Shelf[name]
	return {
		GetAsync = function(_, key)
			return rows[key]
		end,
		UpdateAsync = function(_, key, fn)
			rows[key] = fn(rows[key])
			return rows[key]
		end,
	}
end)
local guids = 0
method("HttpService", "GenerateGUID", function()
	guids += 1
	return string.format("%08x-1111-4111-8111-%012x", guids * 7919, guids)
end)
method("HttpService", "JSONEncode", function(_, value)
	return require("@lune/serde").encode("json", value)
end)
method("HttpService", "JSONDecode", function(_, text)
	return require("@lune/serde").decode("json", text)
end)
Engine.Gated = false
method("PolicyService", "GetPolicyInfoForPlayerAsync", function()
	return { ArePaidRandomItemsRestricted = Engine.Gated, IsPaidItemTradingAllowed = Engine.Trading ~= false }
end)
Engine.Ranks = {}
Engine.Joined = {}
method("GroupService", "GetGroupsAsync", function(_, id)
	if Engine.Ranks[id] == "down" then
		error("HTTP 500")
	end
	return if Engine.Ranks[id] then { { Id = 5, Rank = 255, Name = "Other" }, { Id = 273225384, Rank = Engine.Ranks[id], Name = "Saz Games" } } else {}
end)
method("Player", "GetJoinData", function(inst)
	return Engine.Joined[inst.UserId] or {}
end)
method("TextService", "FilterStringAsync", function(_, text)
	return { GetNonChatStringForBroadcastAsync = function()
		return (string.gsub(text, "badword", "#######"))
	end }
end)
method("BadgeService", "UserHasBadgeAsync", function(_, user, id)
	return Engine.Badges[user .. ":" .. id] == true
end)
method("BadgeService", "AwardBadgeAsync", function(_, user, id)
	Engine.Badges[user .. ":" .. id] = true
	return true
end)
method("BindableEvent", "Fire", function(inst, ...)
	signal(inst, "Event"):Fire(...)
end)

Engine.Traffic = { up = 0, down = 0, events = {} }
local function check(value, depth)
	local kind = typeof(value)
	if kind == "table" then
		assert(depth < 8, "remote table too deep")
		local count, numeric = 0, 0
		local out = {}
		for key, item in value do
			count += 1
			if type(key) == "number" then
				numeric += 1
			else
				assert(type(key) == "string", "remote table key " .. typeof(key))
			end
			out[key] = check(item, depth + 1)
		end
		assert(numeric == 0 or numeric == count, "remote table mixes array and keys")
		assert(numeric == #value, "remote array has holes")
		return out
	end
	assert(kind ~= "function" and kind ~= "thread", "cannot send " .. kind)
	return value
end
local function pack(...)
	local args = table.pack(...)
	for index = 1, args.n do
		args[index] = check(args[index], 0)
	end
	return args
end
Engine.Queue = {}
local function send(at, fn)
	table.insert(Engine.Queue, { At = at, Fn = fn })
end
for _, class in { "RemoteEvent", "UnreliableRemoteEvent" } do
	method(class, "FireServer", function(inst, ...)
		assert(Engine.Context.side == "client", "FireServer on server")
		local player, args = Engine.Context.player, pack(...)
		Engine.Traffic.up += 1
		Engine.Traffic.events[inst.Name] = (Engine.Traffic.events[inst.Name] or 0) + 1
		send(Engine.Time + Engine.Latency, function()
			if player.Parent then
				signal(inst, "OnServerEvent"):Fire(player, table.unpack(args, 1, args.n))
			end
		end)
	end)
	local function toClient(inst, player, args)
		send(Engine.Time + Engine.Latency, function()
			for _, item in table.clone(signal(inst, "OnClientEvent").list) do
				if item.ctx.player == player then
					launch(item.fn, item.ctx, table.unpack(args, 1, args.n))
				end
			end
		end)
	end
	method(class, "FireClient", function(inst, player, ...)
		assert(Engine.Context.side == "server", "FireClient on client")
		assert(typeof(player) == "Instance", "FireClient needs a player")
		Engine.Traffic.down += 1
		Engine.Traffic.events[inst.Name] = (Engine.Traffic.events[inst.Name] or 0) + 1
		toClient(inst, player, pack(...))
	end)
	method(class, "FireAllClients", function(inst, ...)
		local args = pack(...)
		Engine.Traffic.events[inst.Name] = (Engine.Traffic.events[inst.Name] or 0) + 1
		for _, player in Engine.game:GetService("Players"):GetPlayers() do
			Engine.Traffic.down += 1
			toClient(inst, player, args)
		end
	end)
end

Engine.Stores = {}
local function storeObject(name)
	local values = setmetatable({}, {
		__index = function(_, key)
			return Engine.Stores[name] and Engine.Stores[name][key]
		end,
		__newindex = function(_, key, value)
			Engine.Stores[name] = Engine.Stores[name] or {}
			Engine.Stores[name][key] = value
		end,
	})
	Engine.Stores[name] = Engine.Stores[name] or {}
	local object = {}
	function object:UpdateAsync(key, fn)
		if Engine.StoreDown or (Engine.StoreFault and Engine.StoreFault(name, key, "before")) then
			error("DataStore down")
		end
		task.wait(0.1)
		local old = values[key]
		local result = fn(old and check(old, 0))
		if result ~= nil then
			values[key] = check(result, 0)
			if Engine.StoreFault and Engine.StoreFault(name, key, "after") then
				error("DataStore answer lost")
			end
			return check(result, 0), {}
		end
		return nil
	end
	function object:GetAsync(key)
		if Engine.StoreDown then
			error("DataStore down")
		end
		task.wait(0.05)
		return values[key] and check(values[key], 0)
	end
	function object:SetAsync(key, value)
		if Engine.StoreDown then
			error("DataStore down")
		end
		values[key] = value
	end
	function object:RemoveAsync(key)
		if Engine.StoreDown then
			error("DataStore down")
		end
		values[key] = nil
	end
	function object:GetSortedAsync(_, count)
		if Engine.StoreDown then
			error("DataStore down")
		end
		local list = {}
		for key, value in Engine.Stores[name] or {} do
			table.insert(list, { key = key, value = value })
		end
		table.sort(list, function(a, b)
			return a.value > b.value
		end)
		return {
			GetCurrentPage = function()
				return list
			end,
		}
	end
	return object
end
method("DataStoreOptions", "SetExperimentalFeatures", function() end)
method("DataStoreService", "GetDataStore", function(_, name)
	return storeObject(name)
end)
method("DataStoreService", "GetOrderedDataStore", function(_, name)
	return storeObject(name)
end)

local tweens = {}
local function curve(style, direction, x)
	local function base(t)
		if style == "Quad" then
			return t * t
		elseif style == "Cubic" then
			return t * t * t
		elseif style == "Back" then
			return t * t * (2.70158 * t - 1.70158)
		elseif style == "Linear" then
			return t
		end
		return 1 - math.cos(t * math.pi / 2)
	end
	if direction == "Out" then
		return 1 - base(1 - x)
	end
	return base(x)
end
local function mix(a, b, t)
	if type(a) == "number" then
		return a + (b - a) * t
	end
	return a:Lerp(b, t)
end
method("TweenService", "Create", function(_, inst, info, goals)
	for key, value in goals do
		assert(typeof(inst[key]) == typeof(value), "tween type " .. key)
	end
	local tween = { Completed = Signal.new() }
	function tween:Play()
		local from = {}
		for key in goals do
			from[key] = inst[key]
		end
		for index = #tweens, 1, -1 do
			if tweens[index].inst == inst then
				for key in goals do
					tweens[index].goals[key] = nil
				end
			end
		end
		table.insert(tweens, { inst = inst, info = info, goals = table.clone(goals), from = from, at = Engine.Time, tween = tween })
	end
	function tween:Cancel() end
	return tween
end)

local function stepTweens()
	for index = #tweens, 1, -1 do
		local item = tweens[index]
		local x = math.clamp((Engine.Time - item.at) / math.max(item.info.Time, 1e-3), 0, 1)
		local eased = curve(item.info.Style, item.info.Direction, x)
		local alive = pcall(function()
			for key, value in item.goals do
				item.inst[key] = mix(item.from[key], value, eased)
			end
		end)
		if x >= 1 or not alive then
			table.remove(tweens, index)
			item.tween.Completed:Fire()
		end
	end
end

local TweenInfoShim = {
	new = function(time, style, direction)
		return { Time = time or 1, Style = style and style.Name or "Quad", Direction = direction and direction.Name or "Out" }
	end,
}

local RandomShim = {}
RandomShim.__index = RandomShim
function RandomShim.new(seed)
	return setmetatable({ s = ((seed or Engine.Seed or 7) * 7919 + 13) % 2147483647 }, RandomShim)
end
function RandomShim:roll()
	self.s = self.s * 48271 % 2147483647
	return self.s / 2147483647
end
function RandomShim:NextNumber(a, b)
	return if a then a + (b - a) * self:roll() else self:roll()
end
function RandomShim:NextInteger(a, b)
	return a + math.floor(self:roll() * (b - a + 1))
end
function RandomShim:NextUnitVector()
	return Vector3.new(self:roll() - 0.5, self:roll() - 0.5, self:roll() - 0.5 + 1e-3).Unit
end

local V0 = Vector3.zero
local defaults = {
	Part = { AssemblyLinearVelocity = V0, AssemblyAngularVelocity = V0 },
	Sound = { TimePosition = 0 },
	Motor6D = { Transform = CFrame.new() },
}
function Engine.fresh(class)
	local item = Instance.new(class)
	for key, value in defaults[class] or {} do
		item[key] = value
	end
	return item
end
local InstanceShim = {
	new = function(class, parent)
		local item = Engine.fresh(class)
		if Engine.Context and Engine.Context.player then
			data(item).owner = Engine.Context.player
		end
		if parent then
			item.Parent = parent
		end
		return item
	end,
}
Engine.Instance = InstanceShim
Engine.Random = RandomShim

local names = { "root" }
local function adapt(source)
	for _, name in names do
		source = string.gsub(source, "(%f[%w_]" .. name .. ")%.Position%f[^%w_]", "%1.CFrame.Position")
	end
	source = string.gsub(source, ":Destroy%(%)", ":SoftDestroy()")
	source = string.gsub(source, "([%w_][%w_%.]*)%.Parent = ", "OWN(%1).Parent = ")
	source = string.gsub(source, "Players%.LocalPlayer", "LOCAL_PLAYER")
	source = string.gsub(source, "Workspace%.CurrentCamera", "CURRENT_CAMERA()")
	source = string.gsub(source, "GuiService%.PreferredTextSize", if require("@lune/process").env.LARGE_TEXT then "4" else "1")
	source = string.gsub(source, "Enum%.PreferredTextSize%.Medium", "1")
	source = string.gsub(source, 'GuiService:GetPropertyChangedSignal%("PreferredTextSize"%)', 'GuiService:GetPropertyChangedSignal("Name")')
	source = string.gsub(source, "home%.DescendantRemoving", "home:GetPropertyChangedSignal('Name')")
	source = string.gsub(source, "%.AbsolutePosition", ":SimSpot()")
	source = string.gsub(source, "%.AbsoluteSize", ":SimSpan()")
	source = string.gsub(source, "logo%.IsLoaded", if logoFails then "false" else "true")
	source = string.gsub(source, "%.IsPlaying", ":GetAttribute('Playing')")
	return source
end

Engine.Guards = {}
local modules = {}
function Engine.require(module)
	local side = Engine.Context.key
	modules[side] = modules[side] or {}
	local cached = modules[side]
	local id = data(module)
	if cached[id] then
		return cached[id].value
	end
	cached[id] = { value = Engine.run(module)}
	if module.Name == "Guard" then
		table.insert(Engine.Guards, cached[id].value)
	end
	return cached[id].value
end

local bytecode = {}
function Engine.run(module)
	local source = adapt(module.Source)
	bytecode[source] = bytecode[source] or luau.compile(source, { optimizationLevel = 2, debugLevel = 1 })
	local env = {
		game = Engine.game,
		workspace = Engine.game:GetService("Workspace"),
		script = module,
		require = Engine.require,
		task = task,
		TweenInfo = TweenInfoShim,
		Random = RandomShim,
		Instance = InstanceShim,
		RaycastParams = { new = function()
			return {}
		end },
		typeof = roblox and typeof,
	}
	for key, value in roblox do
		if env[key] == nil and type(key) == "string" and string.match(key, "^%u") then
			env[key] = value
		end
	end
	local clock = table.clone(os)
	clock.clock = function()
		return Engine.Time
	end
	clock.time = function()
		return 1766448000 + (Engine.DayShift or 0) * 86400 + math.floor(Engine.Time)
	end
	env.os = clock
	env.OWN = own
	env.LOCAL_PLAYER = Engine.Context.player
	env.CURRENT_CAMERA = function()
		return Engine.camera(Engine.Context)
	end
	env._CONTROLS = function(on)
		Engine.Controls = on
	end
	local chunk = luau.load(bytecode[source], { debugName = module:GetFullName(), environment = env, injectGlobals = true })
	return chunk()
end

local attributes = setmetatable({}, { __mode = "k" })
function Engine.attributes()
	for _, player in Engine.game:GetService("Players"):GetPlayers() do
		local now = player:GetAttributes()
		local before = attributes[player] or {}
		for key, value in now do
			if before[key] ~= value then
				signal(player, "Attr_" .. key):Fire()
			end
		end
		for key in before do
			if now[key] == nil then
				signal(player, "Attr_" .. key):Fire()
			end
		end
		attributes[player] = now
	end
end

local seen = setmetatable({}, { __mode = "k" })
function Engine.characters()
	for _, player in Engine.game:GetService("Players"):GetPlayers() do
		if player.Character ~= seen[player] then
			seen[player] = player.Character
			if player.Character then
				signal(player, "CharacterAdded"):Fire(player.Character)
			end
		end
	end
end

function Engine.step(dt)
	Engine.Time += dt
	local queue = Engine.Queue
	Engine.Queue = {}
	for _, item in queue do
		if item.At <= Engine.Time then
			local before = Engine.Context
			local ok, err = pcall(item.Fn)
			Engine.Context = before
			if not ok then
				report(err)
			end
		else
			table.insert(Engine.Queue, item)
		end
	end
	local due = {}
	for index = #sleeping, 1, -1 do
		if sleeping[index].At <= Engine.Time then
			table.insert(due, table.remove(sleeping, index))
		end
	end
	table.sort(due, function(a, b)
		return a.At < b.At
	end)
	for _, item in due do
		resume(item.Thread, table.unpack(item.Args, 1, item.Args.n))
	end
	Engine.attributes()
	table.sort(Engine.RenderSteps, function(a, b)
		return a.priority < b.priority
	end)
	for _, item in Engine.RenderSteps do
		launch(item.fn, item.ctx, dt)
	end
	local run = Engine.game:GetService("RunService")
	signal(run, "PreSimulation"):Fire(dt)
	if Engine.Physics then
		Engine.Physics(dt)
	end
	signal(run, "Heartbeat"):Fire(dt)
	stepTweens()
	Engine.characters()
	signal(run, "PreRender"):Fire(dt)
	local list = deferred
	deferred = {}
	for _, item in list do
		resume(item[1], table.unpack(item[2], 1, item[2].n))
	end
end

function Engine.in_(context, fn, ...)
	return launch(fn, context, ...)
end

return Engine
