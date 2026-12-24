local process = require("@lune/process")
local World = require("./world")
local Bot = require("./bot")
local Engine = World.Engine
local seed, rounds = tonumber(process.args[1] or 1), tonumber(process.args[2] or 12)
local lose = process.args[3] == "lose"
local rng = Engine.Random.new(seed)
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(1.2)
local Data = World.server("Data")
local profile = Data.get(p)
profile.Runs, profile.Best, profile.Trained, profile.Coins = 60, 9400, 60000, 2e8
local ctx = World.client(p)
World.run(2)
local bot = Bot.new(ctx, 0.7, true)
local Run, Crate, Modal, Menu, Store = bot.Run, World.module(ctx, "Crate"), World.module(ctx, "UI.Modal"), World.module(ctx, "UI.Menu"), World.module(ctx, "Store")
local gui = p.PlayerGui
local result = gui:FindFirstChild("Result", true)
local gear = gui:FindFirstChild("Options", true)
local leap = gui:FindFirstChild("Leap", true)
local cover = gui:FindFirstChild("SkipArea", true)
local film = gui:FindFirstChild("FilmSkip", true)
local worst, blank, faults, shows, rides, trail = 0, 0, 0, 0, 0, {}
local Guard = World.module(ctx, "Guard")
local note = Guard.note
Guard.note = function(name, why)
	if name == "Rescue" or name == "Tidy" then
		faults += 1
		print(string.format("%s %s t=%.1f lat=%.2f wipe=%s", name, why, Engine.Time, Engine.Latency, tostring(World.module(ctx, "UI.Wipe").Busy)))
		print("   " .. table.concat(trail, " | ", math.max(1, #trail - 7)))
	end
	return note(name, why)
end
local camera = World.game:GetService("Workspace").CurrentCamera

local function seen(item)
	local at = item
	while at and at.ClassName ~= "ScreenGui" do
		if at:IsA("GuiObject") and not at.Visible then
			return false
		end
		at = at.Parent
	end
	return at ~= nil
end

local function mash()
	local list = {}
	for _, item in gui:GetDescendants() do
		if (item.ClassName == "TextButton" or item.ClassName == "ImageButton") and seen(item) then
			table.insert(list, item)
		end
	end
	if #list == 0 then
		return
	end
	local item = list[rng:NextInteger(1, #list)]
	table.insert(trail, string.format("%.1f %s", Engine.Time, item:GetFullName()))
	for _, row in table.clone(Engine.signal(item, "Activated").list) do
		if row.ctx == ctx then
			Engine.in_(ctx, row.fn)
		end
	end
end

local function wrong(cf)
	local v, l = cf.Position, cf.LookVector
	return v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z or l.X ~= l.X or l.Y ~= l.Y
end

local told = 0
local function look(dt)
	local sim = Run.now()
	local riding = Run.State == "Run" and sim ~= nil and sim.Phase ~= "Over"
	local ok = riding or Run.State == "Follow" or (Crate.On and (cover.Visible or film.Visible)) or result.Visible or gear.Visible or (Modal.Current ~= nil and Modal.Current.Root.Visible)
	blank = if ok then 0 else blank + dt
	worst = math.max(worst, blank)
	if blank > 3.6 + Engine.Latency * 2 and told < 6 then
		told += 1
		blank = -6
		faults += 1
		print(string.format("BLANK lat=%.2f t=%.1f T=%.1f state=%s crate=%s sim=%s phase=%s modal=%s loaded=%s", Engine.Latency, Engine.Time, if sim then sim.T else 0, Run.State, tostring(Crate.On), tostring(sim ~= nil), if sim then sim.Phase else "-", if Modal.Current then Modal.Current.Root.Name else "-", tostring(p:GetAttribute("Loaded"))))
		print("   " .. table.concat(trail, " | ", math.max(1, #trail - 7)))
	end
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if wrong(camera.CFrame) or (root and wrong(root.CFrame)) then
		faults += 1
		if told < 6 then
			told += 1
			print("NAN", Run.State, sim and sim.Phase, root and tostring(root.CFrame.Position), tostring(camera.CFrame.Position))
		end
	end
end

local function tick(dt)
	Engine.step(dt)
	look(math.min(dt, 0.5))
end

for round = 1, rounds do
	Engine.Latency = ({ 0.04, 0.12, 0.4, 1.4 })[rng:NextInteger(1, 4)]
	local world = rng:NextInteger(1, 3)
	local go = 0
	while go < 14 and not (Run.State == "Run" and Run.now()) do
		go += 1 / 30
		if Run.State == "Hub" and Store.Offers and rng:NextNumber() < 0.05 then
			World.within(ctx, function()
				Run.begin(world)
			end)
		end
		tick(1 / 30)
	end
	rides += 1
	local time = if rng:NextNumber() < 0.4 then rng:NextNumber(1, 6) else rng:NextNumber(6, 34)
	local home = rng:NextNumber() < 0.5
	local stop = Engine.Time + time
	while Engine.Time < stop do
		Bot.step(bot, 1 / 30)
		if rng:NextNumber() < 0.004 then
			mash()
		end
		tick(if rng:NextNumber() < 0.002 then rng:NextNumber(0.5, 4) else 1 / 30)
	end
	local sim = Run.now()
	if sim and Run.State == "Run" then
		if home and sim:home() then
			home = true
		else
			sim.Grip = 0
		end
	end
	local before = Run.State
	local rate = rng:NextNumber() * 0.25
	stop = Engine.Time + 26
	while Engine.Time < stop do
		sim = Run.now()
		if sim and Run.State == "Run" and sim.Phase ~= "Over" and not sim.Safe and not home then
			sim.Grip = 0
		end
		if Run.State ~= before then
			before = Run.State
			table.insert(trail, string.format("%.1f =%s", Engine.Time, before))
		end
		if Crate.On then
			shows += 1 / 30
		end
		if rng:NextNumber() < rate then
			mash()
		end
		if lose and rng:NextNumber() < 0.002 and p.Character then
			table.insert(trail, string.format("%.1f lost", Engine.Time))
			p.Character:Destroy()
		end
		if rng:NextNumber() < 0.02 then
			World.key(ctx, ({ "E", "Space", "H", "Q" })[rng:NextInteger(1, 4)], true)
		end
		tick(if rng:NextNumber() < 0.004 then rng:NextNumber(0.5, 6) else 1 / 30)
	end
	if Modal.Current then
		World.within(ctx, Modal.shut)
	end
	if Run.State == "Result" and result.Visible then
		World.button(ctx, "Tails.Result.Home")
	end
	for _ = 1, 40 do
		tick(1 / 30)
	end
end
print(string.format("seed %d rides %d show %.0fs worst blank %.1fs faults %d problems %d", seed, rides, shows, worst, faults, World.problems()))
