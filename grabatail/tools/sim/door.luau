local process = require("@lune/process")
local roblox = require("@lune/roblox")
local World = require("./world")
local phone = process.args[1] == "phone"
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
World.load("build/game.rbxl", if phone then { 844, 390 } else { 1280, 720 }, phone)
World.boot()
World.run(0.3)
local p = World.join(1, "Farx")
World.run(6)
local ctx = World.client(p)
local profile = World.server("Data").get(p)
profile.Runs, profile.Trained = 9, 3000
World.run(1)
local bad = 0
local function check(name, ok, info)
	if not ok then
		bad += 1
	end
	print(if ok then "ok  " else "FAIL", name, info or "")
end
local function find(name)
	for _, item in p.PlayerGui:GetDescendants() do
		if item.Name == name then
			return item
		end
	end
	return nil
end
local workspace = World.game:GetService("Workspace")
local shared = World.game:GetService("ReplicatedStorage").Shared
local Data = World.within(ctx, function()
	return World.Engine.require(shared.Data.World)
end)
local Worlds = World.within(ctx, function()
	return World.Engine.require(shared.Worlds)
end)
local Layout = World.within(ctx, function()
	return World.Engine.require(shared.Pens)
end)
workspace:SetAttribute("WildKind", 0)
workspace:SetAttribute("WildTill", workspace:GetServerTimeNow() + 240)
World.run(1)
check("no icon before the event", find("Stampede") and not find("Stampede").Visible)
for index, world in Worlds.List do
	profile.Best = world.From + 10
	World.server("Runs").offer(p)
	World.server("Money").tell(p, { Best = profile.Best })
	World.run(1.2)
	local tab = find("ROAD")
	local press = if tab:IsA("GuiButton") then tab else tab:FindFirstChildWhichIsA("GuiButton", true)
	press.Activated:Fire()
	World.run(0.6)
	local at = p.Character.HumanoidRootPart.CFrame
	if index == 1 then
		check("a new player goes to the start", math.abs(at.X) < 4 and math.abs(at.Z - 47) < 6, tostring(at.Position))
	else
		local gate = Data.Hub.gates[world.Name]
		local gap = (Vector3.new(gate.x, at.Y, gate.z) - at.Position)
		check(world.Name .. " portal", gap.Magnitude < 28 and at.LookVector:Dot(gap.Unit) > 0.98, math.floor(gap.Magnitude))
		if index % 3 == 2 then
			World.snapshot("door" .. index, p, { cf = CFrame.lookAt(at.Position - at.LookVector * 15 + Vector3.new(0, 7, 0), at.Position + at.LookVector * 6) })
		end
	end
end
local home = Layout.at(p:GetAttribute("Pen"))
profile.Coins = 100
World.server("Pens").changed(p)
World.run(1)
local eye = CFrame.lookAt((home * CFrame.new(-11, 6, -13)).Position, (home * CFrame.new(-12, 4, 0)).Position)
World.snapshot("poor", p, { cf = eye })
profile.Coins = 9e9
World.server("Money").tell(p, { Coins = 9e9 })
World.run(1.5)
World.snapshot("rich", p, { cf = CFrame.lookAt((home * CFrame.new(0, 11, -24)).Position, (home * CFrame.new(0, 4, 0)).Position) })
local slots = profile.Slots
p.PlayerGui.PenButton.Raise.Activated:Fire()
World.run(1.5)
check("the sign buys the next level", profile.Slots > slots, slots .. " > " .. profile.Slots)
World.snapshot("next", p, { cf = eye })
World.within(ctx, function()
	World.module(ctx, "UI.Cue").buck(1, 1, 0, 1.5)
end)
World.snapshot("cue", p)
World.write("build/" .. (if phone then "m" else "") .. "door.json")
print("failed", bad, "problems", World.problems())
