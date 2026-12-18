-- v34 cloud test: UI scale follows the screen (phones keep the touch boost, tablets and big screens do not
-- blow up), and a revived body stands on the ground where it fell instead of at the far start of the road.
-- Run: python3 tools/cloud.py run tests/step26_fit.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Scale = require(ReplicatedStorage.Shared.Ui.Scale)

local phone = Scale.of(844, 390, true)
local tablet = Scale.of(1024, 768, true)
local pc = Scale.of(1920, 1080, false)
local big = Scale.of(2560, 1440, false)
check("phone keeps a touch boost", phone > 390 / 720 * 1.3, phone)
check("tablet is not boosted", math.abs(tablet - 0.8) < 0.01, tablet)
check("pc 1080p fits", pc > 1 and pc <= Scale.PC_MAX, pc)
check("big screen capped", big == Scale.PC_MAX, big)
check("tablet shop panel under 55% width", 600 * tablet / 1024 < 0.55, 600 * tablet / 1024)
local panelPhone = Scale.panel(844, 390, true, 486, 600)
check("phone panel fits height", 486 * panelPhone <= 390 - 16 + 0.01, panelPhone)
local panelTab = Scale.panel(1024, 768, true, 486, 600)
check("tablet panel not boosted", panelTab <= 0.81, panelTab)

local Life = require(ServerScriptService.Server.Services.LifeService)
local floor = Instance.new("Part")
floor.Anchored = true
floor.Size = Vector3.new(40, 2, 40)
floor.Position = Vector3.new(500, 4, 500)
floor.Parent = Workspace
local g = Life.groundAt(Vector3.new(500, 7, 500))
check("ground found on a floor", math.abs(g.Y - 5) < 0.05, g)
local lying = CFrame.new(500, 5.6, 500) * CFrame.Angles(math.rad(90), 0, 0)
local stand = Life.standAt(lying)
check("stand spot on the floor", math.abs(stand.Position.Y - 5) < 0.05, stand.Position)
check("stand spot upright", stand.UpVector.Y > 0.99, stand.UpVector)
floor:Destroy()
local open = Life.groundAt(Vector3.new(9000, 30, 9000))
check("open sand falls back to the plane", open.Y == 0 and open.X == 9000, open)

print(table.concat(results, "\n"))
print(#results .. " checks, " .. failed .. " failed")
