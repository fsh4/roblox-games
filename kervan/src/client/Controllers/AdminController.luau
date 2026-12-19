-- v30: the admin panel, for admins only (the server marks them with the player attribute Admin and checks every
-- command again). A small ADMIN button on the left edge and F8 open it; it works with mouse and touch.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Admin = require(Shared.Admin)
local Items = require(Shared.Items)
local Net = require(Shared.Net)
local Panel = require(Shared.Ui.AdminPanel)
local Scale = require(Shared.Ui.Scale)
local T = require(Shared.Ui.Theme)
local W = require(Shared.Ui.Widgets)

local AdminController = {}

local player = Players.LocalPlayer
local remotes
local gui: ScreenGui?
local root: Frame?
local refs
local state = { temp = 0 } :: { [string]: any }
local started = false

local function x(n: number): string
	return (string.format("%gx", n))
end

local function sections()
	local weather = {}
	for _, w in Admin.WEATHER do
		table.insert(weather, { w, "weather", w })
	end
	local hours = {}
	for _, h in Admin.HOURS do
		table.insert(hours, { string.format("%02d:00", h), "hour", h })
	end
	local timeSpeed = {}
	for _, s in Admin.TIME_SPEED do
		table.insert(timeSpeed, { if s == 0 then "Stop" else x(s), "timeSpeed", s })
	end
	local speed, camel = {}, {}
	for _, s in Admin.SPEED do
		table.insert(speed, { x(s), "speed", s })
	end
	for _, s in Admin.CAMEL_SPEED do
		table.insert(camel, { x(s), "camelSpeed", s })
	end
	local items = { { "Ammo", "item", "Ammo" } }
	for _, it in Items.LIST do
		table.insert(items, { it.name, "item", it.id, color = T.GROUP[it.group] })
	end
	local enemies = {}
	for _, e in Admin.ENEMIES do
		table.insert(enemies, { e, "enemy", e, color = T.madderDark })
	end
	table.insert(enemies, { "Clear all", "clearEnemies" })
	local rare = {}
	for _, id in { "Darbuka", "Whip", "OilLamp", "Hourglass", "GoldSkin", "Goggles" } do
		local it = Items.get(id)
		if it then
			table.insert(rare, { it.name, "item", id, color = T.GROUP[it.group] })
		end
	end
	return {
		{
			title = "Join a player",
			rows = {
				{ name = "Type a user name: you go to their server, Han or caravan", group = "join", input = { cmd = "join", placeholder = "user name", button = "JOIN" } },
			},
		},
		{
			title = "New: wandering merchant",
			rows = {
				{ name = "Zahir drives toward you from down the road", cols = 2, items = { { "Call the merchant", "wanderer", color = T.GROUP.Rare }, { "Send him away", "clearWanderer", color = T.madderDark } } },
				{ name = "Rare things", cols = 3, items = rare },
			},
		},
		{
			title = "New: supplies",
			rows = {
				{ name = "A sand mound in front of you and a shovel: hold it, press DIG", cols = 1, items = { { "Sand mound + shovel", "mound", color = T.GROUP.Tool } } },
				{ name = "A map: hold it and press MAP to see the land around you", cols = 1, items = { { "Map", "item", "Map", color = T.GROUP.Tool } } },
				{ name = "Hold one by your camel and press LOCK / HANG", cols = 2, items = { { "Padlock", "item", "Padlock", color = T.GROUP.Tool }, { "Camel Bell", "item", "Bell", color = T.GROUP.Tool } } },
			},
		},
		{
			title = "New: whip a friend",
			rows = {
				{ name = "The lash makes a friend yelp, leap and glare at you (no damage)", cols = 1, items = { { "Try the yelp on me", "yelp", color = T.GROUP.Rare } } },
			},
		},
		{
			title = "World",
			rows = {
				{ name = "Weather", group = "weather", cols = 5, items = weather },
				{ name = "Time of day", group = "hour", cols = 4, items = hours },
				{ name = "Time speed", group = "timeSpeed", cols = 4, items = timeSpeed },
				{ name = "Temperature: +0\u{00B0}C", group = "temp", cols = 3, items = { { "-5\u{00B0}C", "tempStep", -Admin.TEMP.step }, { "Reset", "tempStep", 0 }, { "+5\u{00B0}C", "tempStep", Admin.TEMP.step } } },
			},
		},
		{
			title = "Player",
			rows = {
				{ name = "Walk speed", group = "speed", cols = 4, items = speed },
				{ name = "Camel speed", group = "camelSpeed", cols = 4, items = camel },
				{ cols = 1, items = { { "Heal me and my camel", "heal", color = T.green } } },
			},
		},
		{
			title = "Enemies",
			rows = { { cols = 3, items = enemies } },
		},
		{
			title = "Bots",
			rows = {
				{ name = "Bots: 0", group = "bots", cols = 2, items = { { "Add bot + camel", "addBot", color = T.indigo }, { "Remove bots", "clearBots", color = T.madderDark } } },
				{ name = "Bots do (Auto: ride when you ride, fight what comes)", group = "botMode", cols = 4, items = { { "Auto", "botMode", "Auto" }, { "Walk", "botMode", "Walk" }, { "Ride", "botMode", "Ride" }, { "Stay", "botMode", "Stay" } } },
			},
		},
		{
			title = "Spawn item",
			rows = { { cols = 3, items = items } },
		},
	}
end

local function paint()
	if not refs then
		return
	end
	Panel.light(refs, "weather", state.weather)
	local h = state.hour and math.floor(state.hour + 0.5) % 24
	Panel.light(refs, "hour", h)
	Panel.say(refs, "hour", string.format("Time of day: %02d:%02d", math.floor(state.hour or 12), math.floor(((state.hour or 12) % 1) * 60)))
	Panel.light(refs, "timeSpeed", state.timeSpeed)
	Panel.light(refs, "speed", state.speed)
	Panel.light(refs, "camelSpeed", state.camelSpeed)
	Panel.light(refs, "botMode", state.botMode)
	Panel.say(refs, "temp", string.format("Temperature: %+d\u{00B0}C (now %s\u{00B0}C)", state.temp or 0, tostring(player:GetAttribute("Temp") or "-")))
	Panel.say(refs, "bots", string.format("Bots: %d / %d", state.bots or 0, Admin.BOTS.max))
	Panel.say(refs, "weather", "Weather" .. (if state.journey == false then "  (journey only)" else ""))
end

local function send(cmd: string, arg: any)
	if not remotes then
		return
	end
	if cmd == "tempStep" then
		local v = if arg == 0 then 0 else (state.temp or 0) + arg
		v = math.clamp(v, Admin.TEMP.min, Admin.TEMP.max)
		state.temp = v
		remotes.Admin:FireServer("temp", v)
		paint()
		return
	end
	remotes.Admin:FireServer(cmd, arg)
end

local function close()
	if root then
		root.Visible = false
	end
end

local function build()
	if not gui then
		return
	end
	if root then
		root:Destroy()
	end
	local frame = Instance.new("Frame")
	frame.Name = "Root"
	frame.BackgroundTransparency = 1
	frame.Parent = gui
	root = frame
	local uiScale = Instance.new("UIScale")
	uiScale.Parent = frame
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local size = gui.AbsoluteSize
	local s = Scale.panel(size.X, size.Y, touch, Panel.H, Panel.W)
	uiScale.Scale = s
	frame.Size = UDim2.fromScale(1 / s, 1 / s)
	refs = Panel.build(frame, sections())
	refs.close.Activated:Connect(close)
	for _, b in refs.buttons do
		b.Activated:Connect(function()
			local cmd = b:GetAttribute("Cmd")
			if b:GetAttribute("FromInput") then
				local box = refs.inputs[cmd]
				local name = box and Admin.cleanName(box.Text)
				if not name then
					Panel.say(refs, cmd, "That is not a user name (3-20 letters, digits, _)")
					return
				end
				Panel.say(refs, cmd, "Looking for " .. name .. "...")
				send(cmd, name)
				return
			end
			send(cmd, b:GetAttribute("Arg"))
		end)
	end
	paint()
end

local function toggle()
	if not gui then
		return
	end
	if not root then
		build()
	elseif root.Visible then
		close()
		return
	else
		root.Visible = true
	end
	send("state")
end

local function setup()
	if started or player:GetAttribute("Admin") ~= true then
		return
	end
	started = true
	remotes = Net.client()
	local g = Instance.new("ScreenGui")
	g.Name = "KervanAdmin"
	g.ResetOnSpawn = false
	g.DisplayOrder = 12
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	g.Parent = player:WaitForChild("PlayerGui")
	gui = g
	local open = W.button(g, "AdminButton", UDim2.new(0, 8, 0.36, 0), UDim2.new(0, 76, 0, 34), T.madderDark, { corner = 10, z = 5, outline = 2.5 })
	W.text(open, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "ADMIN", { font = T.title, size = 16, alignX = Enum.TextXAlignment.Center, z = 8 })
	open.Activated:Connect(toggle)
	remotes.Admin.OnClientEvent:Connect(function(kind, data)
		if kind == "state" and type(data) == "table" then
			state = data
			paint()
		elseif kind == "say" and type(data) == "table" and refs and type(data.group) == "string" and type(data.text) == "string" then
			Panel.say(refs, data.group, data.text)
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.F8 then
			toggle()
		end
	end)
	player:GetAttributeChangedSignal("Temp"):Connect(paint)
	g:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if root and root.Visible then
			build()
		end
	end)
end

function AdminController.start()
	setup()
	player:GetAttributeChangedSignal("Admin"):Connect(setup)
end

return AdminController
