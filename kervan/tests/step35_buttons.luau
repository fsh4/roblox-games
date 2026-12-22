-- v62 cloud test: fewer buttons. The phone's camel button (CALL only within earshot, RIDE beside a camel), Lead only
-- when there is a line to join, the seat for a friend, GIVE / LOAD, the fist in the main button's place.
-- Run: python3 tools/cloud.py run tests/step35_buttons.luau <version>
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

local Shared = ReplicatedStorage.Shared
local C = require(Shared.Config).CAMEL
local Camel = require(Shared.Creatures.Camel)
local CamelUse = require(Shared.Creatures.CamelUse)
local Hud = require(Shared.Ui.Hud)

local ME, FRIEND = 11, 22
local folder = Instance.new("Folder")
local function camel(name, owner, x)
	local m = Camel.build("Ride", name)
	m:SetAttribute("OwnerId", owner)
	m:PivotTo(CFrame.new(x, 50, 0))
	m.Parent = folder
	return m
end
local mine = camel("Mine", ME, 0)
local function mode(x)
	return (CamelUse.button(folder, "Mine", ME, Vector3.new(x, 50, 0)))
end
check("beside your camel: RIDE", mode(6) == "ride")
check("a few steps off: no button", mode(13) == nil, mode(13))
check("farther: CALL", mode(40) == "call")
check("out of earshot: no button", mode(C.WHISTLE_RANGE + 20) == nil)
mine:SetAttribute("CallMul", 1.5)
check("a bell camel hears from farther", mode(C.WHISTLE_RANGE + 20) == "call")
mine:SetAttribute("RiderId", ME)
check("a taken saddle offers no RIDE", mode(6) == nil)
mine:SetAttribute("RiderId", 0)
mine:SetAttribute("Down", true)
check("a camel lying down: neither", mode(6) == nil and mode(40) == nil)
mine:SetAttribute("Down", nil)

check("alone: no LEAD", not CamelUse.leadFits(mine, ME, nil))
local theirs = camel("Theirs", FRIEND, 30)
local near = Vector3.new(30, 50, 4)
check("another camel near: LEAD on yours", CamelUse.leadFits(mine, ME, nil))
check("no LEAD on a friend's camel while they are there", not CamelUse.leadFits(theirs, ME, near))
check("LEAD on a friend's camel when they are gone", CamelUse.leadFits(theirs, ME, nil))
mine:SetAttribute("TiedTo", 5)
check("a tied camel shows no LEAD", not CamelUse.leadFits(mine, ME, nil))
mine:SetAttribute("TiedTo", 0)
mine:SetAttribute("LeaderId", ME)
check("the camel you hold can be let go", CamelUse.leadFits(mine, ME, nil))
mine:SetAttribute("LeaderId", 0)

theirs:SetAttribute("RiderId", FRIEND)
local m2, which = CamelUse.button(folder, "Mine", ME, Vector3.new(34, 50, 0))
check("a friend's ridden camel: RIDE behind them", m2 == "ride" and which == theirs)
theirs:SetAttribute("GuestId", 33)
check("the back seat taken: CALL instead", (CamelUse.button(folder, "Mine", ME, Vector3.new(34, 50, 0))) == "call")
theirs:SetAttribute("GuestId", 0)
theirs:PivotTo(CFrame.new(8, 50, 0))
local _, pick = CamelUse.button(folder, "Mine", ME, Vector3.new(5, 50, 0))
check("between two camels yours wins", pick == mine)

local seat, back = mine:FindFirstChild("Saddle"), mine:FindFirstChild("Pillion")
check("two seats, the friend behind", seat ~= nil and back ~= nil and back.Position.Z - seat.Position.Z > 1.8)
check("the back seat is no touch seat", back ~= nil and back.CanTouch == false and back:GetAttribute("CamelSeat") == true)
folder:Destroy()

-- the server's side: who may climb on
local Services = ServerScriptService.Server.Services
local CamelService = require(Services.CamelService)
Workspace:SetAttribute("Mode", "Journey")
if not Workspace:FindFirstChild("Camels") then
	pcall(CamelService.start)
end
local was = CamelService.manual
CamelService.manual = true
local function traveller(name, x)
	local ch = Instance.new("Model")
	ch.Name = name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Anchored = true
	root.Position = Vector3.new(x, 60, 900)
	root.Parent = ch
	local hum = Instance.new("Humanoid")
	hum.Parent = ch
	ch.PrimaryPart = root
	ch.Parent = Workspace
	return { DisplayName = name, UserId = x, Character = ch }
end
local owner, friend, far = traveller("Owner", 905), traveller("Friend", 896), traveller("Far", 990)
local st = CamelService.spawn("Ride", CFrame.new(900, 60, 900), owner, { name = "Step35 camel" })
st.model.Root.Anchored = true
st.model:PivotTo(CFrame.new(900, 60, 900))
check("a friend far off cannot climb on", CamelService.mountGuest(st, far) == false)
check("the owner never takes the back seat", CamelService.mountGuest(st, owner) == false)
st.model:SetAttribute("Down", true)
check("nobody climbs on a camel lying down", CamelService.mountGuest(st, friend) == false)
st.model:SetAttribute("Down", nil)
check("a friend close by may climb on", CamelService.board(friend, st.model) == true)
check("one at a time", CamelService.mountGuest(st, friend) == false)
task.wait(C.KNEEL_TIME + C.RISE_TIME + 1)
check("someone who is no player is put off again", st.model.Pillion.Occupant == nil and st.model:GetAttribute("GuestId") == 0)
check("a board on something that is no camel", CamelService.board(friend, Workspace) == false)
local lead, ride = st.leadPrompt, st.ridePrompt
check("rope key H, ride key E", lead.KeyboardKeyCode == Enum.KeyCode.H and ride.KeyboardKeyCode == Enum.KeyCode.E)
check("no shared pad button", lead.GamepadKeyCode ~= ride.GamepadKeyCode)
CamelService.lead(st, owner)
check("holding the rope says LET GO", lead:GetAttribute("Short") == "LET GO", lead:GetAttribute("Short"))
CamelService.release(st)
CamelService.despawn(st.model)
for _, t in { owner, friend, far } do
	t.Character:Destroy()
end
CamelService.manual = was

-- the phone HUD
local gui = Instance.new("Frame")
local refs = Hud.build(gui, { touch = true, journey = true })
Hud.placeTouch(refs, -100, -100, 120)
check("camel button starts hidden", refs.call.Visible == false)
Hud.camelButton(refs, "ride")
check("shows RIDE", refs.call.Visible and refs.callLabel.Text == "RIDE")
Hud.camelButton(refs, "call")
check("shows CALL", refs.call.Visible and refs.callLabel.Text == "CALL")
Hud.camelButton(refs, nil)
check("hides again", refs.call.Visible == false)
check("one GIVE / LOAD button", refs.loadAlt == nil and gui:FindFirstChild("LoadAltButton", true) == nil)
refs.use.button.Visible = false
Hud.placePunch(refs)
check("empty hands: the fist is the main button", refs.punch.button.Position == refs.use.button.Position)
refs.use.button.Visible = true
Hud.placePunch(refs)
check("something to use: the fist steps aside", refs.punch.button.Position == refs.punchAway)
gui:Destroy()

print(table.concat(results, "\n"))
print(#results .. " checks, " .. failed .. " failed")
