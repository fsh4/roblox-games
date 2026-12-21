-- Final pass cloud test: the overhead class tag, the lobby's camels, the sand footstep set, the invite button and
-- the hardened Self Revive request (one purchase window per fall, no endless wipe hold).
-- Run: python3 tools/cloud.py run tests/step17_final.luau <version>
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
local Progress = require(Shared.Progress)
local Sounds = require(Shared.Sounds)
local CaravanPanel = require(Shared.Ui.CaravanPanel)
local Services = ServerScriptService.Server.Services
local NT = require(ReplicatedStorage.Shared.Ui.ClassTag)

-- class tag -----------------------------------------------------------------------------------------------------------
for _, c in Progress.CLASSES do
	local text, color = NT.label(c.id)
	check("tag for " .. c.id, text == string.upper(c.name) and typeof(color) == "Color3" and NT.COLORS[c.id] ~= nil, text)
end
check("an unknown class reads as the first class", (NT.label("Nobody")) == string.upper(Progress.CLASSES[1].name) and (NT.label(nil)) == string.upper(Progress.CLASSES[1].name))
local g = NT.build({})
local label = g:FindFirstChild("Class")
check("the tag is a billboard over the head", g:IsA("BillboardGui") and g.StudsOffset.Y > 2.5 and g.MaxDistance > 0 and g.MaxDistance <= 100)
check("the tag uses the calligraphic font", label ~= nil and label.FontFace.Family == "rbxasset://fonts/families/Fondamento.json" and label:FindFirstChildOfClass("UIStroke") ~= nil)
NT.paint(g, "Guard", false)
check("painted with the class", g.Enabled and label.Text == "GUARD" and label.TextColor3 == NT.COLORS.Guard)
NT.paint(g, "Guard", true)
check("hidden while the body lies dead", not g.Enabled)
check("the plates are made on the client, off the head", game:GetService("StarterPlayer"):FindFirstChild("ClassTagController", true) ~= nil)

-- lobby camels --------------------------------------------------------------------------------------------------------
local lobby = Workspace:FindFirstChild("Lobby")
local rest, wander = 0, 0
if lobby then
	for _, d in lobby:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "LobbyCamel" then
			if d:GetAttribute("Mode") == "Wander" then
				wander += 1
			else
				rest += 1
			end
		end
	end
end
check("the lobby keeps two resting camels", rest == 2, rest)
check("only one standing camel wanders the courtyard", wander == 1, wander)

-- sand footsteps ------------------------------------------------------------------------------------------------------
local steps = Sounds.SFX.sandstep
check("a set of sand footsteps", type(steps) == "table" and #steps >= 4)
local seen, fine = {}, true
for _, id in steps or {} do
	if type(id) ~= "number" or seen[id] then
		fine = false
	end
	seen[id] = true
end
check("footstep ids are distinct numbers", fine)

-- invite --------------------------------------------------------------------------------------------------------------
local sg = Instance.new("ScreenGui")
local root = Instance.new("Frame")
root.Size = UDim2.fromScale(1, 1)
root.Parent = sg
for _, touch in { false, true } do
	local p = CaravanPanel.build(root, touch)
	check("the caravan plate has an invite button (" .. (if touch then "phone" else "pc") .. ")", p.invite ~= nil and p.invite:IsA("GuiButton") and p.invite:IsDescendantOf(p.plate))
	check("the invite sits in the button row beside READY and LEAVE", p.invite.Parent == p.buttons and p.ready.Parent == p.buttons and p.leave.Parent == p.buttons)
	local h = if touch then 46 else 38
	check("the invite is big enough to tap", p.invite.Size.Y.Offset >= (if touch then 44 else 36), h)
	p.plate:Destroy()
end
sg:Destroy()

-- Self Revive request: one purchase window per fall ------------------------------------------------------------------
Workspace:SetAttribute("Mode", "Journey")
local LS = require(Services.LifeService)
local DS = require(Services.DataService)
pcall(DS.start)
pcall(LS.start)
local attrs = {}
local fake = {
	Name = "Asker",
	DisplayName = "Asker",
	UserId = 17,
	Store = true,
	SetAttribute = function(_, k, v)
		attrs[k] = v
	end,
	GetAttribute = function(_, k)
		return attrs[k]
	end,
}
DS.attach(fake)
local roster = LS.roster
LS.roster = function()
	return { fake }
end
local prompts, holds = 0, 0
local prompt, hold = LS.prompt, LS.hold
LS.prompt = function()
	prompts += 1
end
LS.hold = function(s)
	holds += 1
	return hold(s)
end
LS.down(fake, "Thirst")
check("down and alone: may get up", LS.canSelf(fake))
check("first ask opens the purchase", LS.requestSelf(fake) == true and prompts == 1 and holds >= 1)
local holdsAfter = holds
check("asking again at once is ignored", LS.requestSelf(fake) == false and prompts == 1)
LS.state.asked[fake] = os.clock() - 5
check("asking again later reopens the purchase", LS.requestSelf(fake) == true and prompts == 2)
check("but the wipe is not held again (no endless wait)", holds == holdsAfter, holds - holdsAfter)
check("a new fall clears the window", (function()
	LS.dead[fake] = nil
	attrs.Dead = false
	LS.down(fake, "Cold")
	return LS.state.asked[fake] == nil
end)())
LS.prompt, LS.hold, LS.roster = prompt, hold, roster
LS.dead[fake] = nil
LS.state.ended = false

for _, r in results do
	print(r)
end
print(string.format("STEP17 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
