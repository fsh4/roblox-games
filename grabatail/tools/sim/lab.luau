local process = require("@lune/process")
local World = require("./world")
local Engine = require("./engine")
local roblox = require("@lune/roblox")
local phone = process.args[1] == "phone"
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p1 = World.join(1, "Farx")
local p2 = World.join(2, "Mina")
World.run(0.6)
local Data = World.server("Data")
local mark = if phone then "m" else ""
local function fill(player, births)
	local profile = Data.get(player)
	profile.Coins, profile.Runs, profile.Best, profile.Rebirths, profile.Open, profile.Slots, profile.Trained = 48250, 400, 9000, births, true, 9, 4000
	profile.Pets = {}
	for index, row in { { "Zebra", 1, 2 }, { "Pig", 2, 1 }, { "Cow", 1, 3 }, { "Lion", 1, 1 }, { "Chicken", 4, 1 }, { "Giraffe", 1, 1 }, { "Sheep", 1, 2 }, { "Goat", 1, 1, true }, { "Unicorn", 3, 1, true } } do
		table.insert(profile.Pets, { Id = 100 + index, Name = row[1], Variant = row[2], Size = row[3], Odds = 12 * index ^ 3, Barn = row[4] })
	end
	profile.NextId, profile.Potions = 200, { Mutation = 4, Lucky = 2, Cosmic = 1 }
	World.server("Pens").changed(player, { Potions = profile.Potions })
	World.server("Runs").stats(player)
	return profile
end
fill(p1, 10)
fill(p2, 10)
local c1 = World.client(p1)
World.run(2)
local function shot(name, wait)
	World.run(wait or 0.7)
	World.snapshot(mark .. name, p1)
end
local function call(path, fn, ...)
	local args = { ... }
	local item = World.module(c1, path)
	World.within(c1, function()
		item[fn](table.unpack(args))
	end)
end
local Rules = World.within(World.serverContext, function()
	return Engine.require(game and nil or World.game.ReplicatedStorage.Shared.Potions)
end)
local root = p1.Character.HumanoidRootPart
root.CFrame = Rules.Site * roblox.CFrame.new(0, 3, -11)
shot("labspot", 1.2)
call("UI.Lab", "open")
shot("lab")
local net = World.game.ReplicatedStorage.Net
local function send(player, ...)
	Engine.Context = { side = "client", key = "t" .. player.UserId, player = player }
	net.Act:FireServer(...)
	World.run(0.3)
end
Data.get(p1).Potions = { Mutation = 4, Lucky = 2, Cosmic = 1 }
send(p1, "Potion", "Cosmic", 101)
shot("labroll", 0.6)
shot("labwin", 2.2)
call("UI.Lab", "open")
World.within(c1, function()
	World.module(c1, "UI.Modal").Current.Close()
end)
World.run(1)
call("UI.Pets", "open")
World.run(0.6)
local screen = p1.PlayerGui
local hit
for _, item in screen:GetDescendants() do
	if item:IsA("TextButton") and string.find(item.Name, "^Pet%d+") and item:FindFirstAncestor("Pets") and not hit then
		hit = item
	end
end
print("hold on", hit and hit:GetFullName())
if hit then
	call("UI.PetInfo", "show", Data.get(p1).Pets[2], hit)
end
shot("hold")
World.within(c1, function()
	World.module(c1, "UI.PetInfo").hide()
	World.module(c1, "UI.Modal").Current.Close()
end)
for _, player in { p1, p2 } do
	player:SetAttribute("CanTrade", true)
end
World.run(4)
send(p1, "TradeAsk", 2)
send(p2, "TradeYes", 1)
send(p1, "TradePut", 102)
send(p1, "TradeBottle", "Mutation", 3)
send(p2, "TradePut", 103)
send(p2, "TradeBottle", "Lucky", 1)
shot("labtrade")
send(p1, "TradeStop")
World.run(1)
call("Gym", "begin")
shot("gymoffer", 1.5)
call("UI.Phone", "show", true)
shot("phone")
World.button(c1, "Window.Hop")
World.run(0.4)
local function brain(seconds, act)
	for _ = 1, math.floor(seconds * 60) do
		World.run(1 / 60)
		World.within(c1, act)
	end
end
local Phone = World.module(c1, "UI.Phone")
local function window()
	return p1.PlayerGui.Tails.Phone.Case.Window
end
local function text(where)
	local out = {}
	for _, item in where:GetDescendants() do
		if item:IsA("TextLabel") and item.Text ~= "" then
			table.insert(out, item.Text)
		end
	end
	return table.concat(out, "|")
end
brain(4.2, function()
	for _, item in window():GetChildren() do
		if item.Name == "Block" and item.Position.X.Offset > 150 and item.Position.X.Offset < 215 then
			Phone.tap()
		end
	end
end)
shot("hop", 0)
World.run(4)
shot("hopover", 0.4)
print("hop", text(window()))
World.button(c1, "Case.Home")
World.run(0.3)
World.button(c1, "Window.Stack")
World.run(0.2)
local last = 0
brain(9, function()
	local world = window():FindFirstChild("World")
	local move, tower
	for _, item in world:GetChildren() do
		if item.Name == "Pet" then
			if not move or item.Position.Y.Offset < move.Position.Y.Offset then
				move = item
			end
		end
	end
	for _, item in world:GetChildren() do
		if item.Name == "Pet" and item ~= move and (not tower or item.Position.Y.Offset < tower.Position.Y.Offset) then
			tower = item
		end
	end
	local goal = if tower then tower.Position.X.Offset else 250
	if move and math.abs(move.Position.X.Offset - goal) < 20 and Engine.Time - last > 0.7 then
		last = Engine.Time
		Phone.tap()
	end
end)
shot("stack", 0)
print("stack", text(window()))
World.run(0.4)
Phone.show(false)
shot("gymback", 0.5)
World.write("build/" .. mark .. "lab.json")
print("problems", World.problems())
