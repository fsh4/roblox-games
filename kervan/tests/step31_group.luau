-- v50 cloud test: the group gift (rules, remote, profile fields, popup, round lobby button) and the class
-- nameplate (class logo and title over the display name).
-- Run: python3 tools/cloud.py run tests/step31_group.luau <version>
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Shared = ReplicatedStorage.Shared
local Group = require(Shared.Group)
local Net = require(Shared.Net)
local Progress = require(Shared.Progress)
local Panel = require(Shared.Ui.GroupPanel)
local TopBar = require(Shared.Ui.TopBar)
local Services = ServerScriptService.Server.Services
local DataService = require(Services.DataService)
local NT = require(ReplicatedStorage.Shared.Ui.ClassTag)

-- rules -----------------------------------------------------------------------------------------------------------
check("the gift is 250 Silver for the Saz Games group", Group.REWARD == 250 and Group.ID == 273225384)
check("a member who never claimed is paid", Group.verdict(false, true, false) == "ok")
check("a second claim is never paid", Group.verdict(true, true, false) == "done" and Group.verdict(true, false, false) == "done")
check("a non-member is told to join", Group.verdict(false, false, false) == "need")
check("a fresh join that is not visible yet waits", Group.verdict(false, false, true) == "wait")
check("the group's picture is a rbxthumb link", string.find(Group.icon(150), "rbxthumb://type=GroupIcon&id=273225384", 1, true) ~= nil)
check("the offer text names the reward", string.find(Group.OFFER, "+250", 1, true) ~= nil)

-- profile and remote ----------------------------------------------------------------------------------------------
local base = DataService.defaultProfile()
check("a new profile has not claimed the gift", base.GroupReward == false and base.GroupSeen == false)
local old = DataService.reconcile({ Silver = 40 })
check("an old profile gets the gift fields", old.GroupReward == false and old.Silver == 40)
local kept = DataService.reconcile({ GroupReward = true })
check("a claimed gift stays claimed", kept.GroupReward == true)
local remotes = Net.server()
check("the Group remote exists", remotes.Group ~= nil and remotes.Group:IsA("RemoteEvent"))
check("the group service is started at boot", Services:FindFirstChild("GroupService") ~= nil)

check("a new profile has not had the welcome gift", base.WelcomeGift == false)
check("the welcome gift is 250 Silver after a few seconds", Group.WELCOME == 250 and Group.WELCOME_DELAY >= 10 and Group.WELCOME_DELAY <= 15)
local Welcome = require(Shared.Ui.WelcomeCard)
for _, touch in { false, true } do
	local sg = Instance.new("Frame")
	local card = Welcome.build(sg, 250, touch)
	local amount = card:FindFirstChild("Amount", true)
	check("the welcome card is small and reads +250 Silver (touch " .. tostring(touch) .. ")", card:IsA("CanvasGroup") and card.Size.X.Offset <= 300 and amount ~= nil and amount.Text == "+250 Silver")
	sg:Destroy()
end

-- popup and button ------------------------------------------------------------------------------------------------
local root = Instance.new("Frame")
root.Size = UDim2.fromOffset(1280, 720)
local refs = Panel.build(root)
check("the popup has a picture, an offer, a claim button and a close button", refs.icon ~= nil and refs.offer ~= nil and refs.claim ~= nil and refs.close ~= nil and refs.status ~= nil)
check("the picture is the group's", refs.icon.Image == Group.icon(150))
check("the offer reads Join our group for +250 Silver", string.find(refs.offer.Text, "Join our group for", 1, true) ~= nil and string.find(refs.offer.Text, "+250 Silver", 1, true) ~= nil)
check("the claim button is a button", refs.claim:IsA("TextButton") and refs.claimLabel.Text == "CLAIM")
Panel.setState(refs, "done")
check("claimed reads CLAIMED", refs.claimLabel.Text == "CLAIMED")
Panel.setState(refs, "busy")
check("busy shows dots", refs.claimLabel.Text == "...")
check("the popup fits a phone after scaling", Panel.H <= 420 and Panel.W <= 420)
root:Destroy()

local bar = Instance.new("Frame")
local f = TopBar.frame(600, 44, false)
local gear = TopBar.gear(bar, f)
local btn, dot = TopBar.groupButton(bar, f, Group.icon(150))
check("the group button is round, as big as the gear and left of it", btn.Size == gear.Size and btn.Position.X.Offset < gear.Position.X.Offset and btn:FindFirstChildOfClass("UICorner") ~= nil)
check("the group button wears the group's picture", btn:FindFirstChild("Icon").Image == Group.icon(150))
check("a gold dot marks the waiting gift", dot ~= nil and dot.Name == "Badge")
bar:Destroy()

-- nameplate -------------------------------------------------------------------------------------------------------
for _, c in Progress.CLASSES do
	check("class logo for " .. c.id, NT.icon(c.id) ~= "" and string.find(NT.icon(c.id), "rbxassetid://", 1, true) == 1, NT.icon(c.id))
end
local g = NT.build({ DisplayName = "Farx" })
local label = g:FindFirstChild("Class")
local name = g:FindFirstChild("Name")
check("the plate has a class title with a logo and the player's name under it", label ~= nil and label:FindFirstChild("Logo") ~= nil and name ~= nil and name.Text == "Farx" and name.Position.Y.Offset > label.Position.Y.Offset)
NT.paint(g, "Scout", false)
check("painted with the class logo and colour", label:FindFirstChild("Logo").Image == NT.icon("Scout") and label.Text == "SCOUT" and label.TextColor3 == NT.COLORS.Scout)
check("the plate is big enough to read from a few steps", g.Size.X.Offset >= 280 and g.Size.Y.Offset >= 64 and label.TextSize >= 22 and name.TextSize >= 20)
NT.paint(g, "Scout", true)
check("hidden while the body lies dead", not g.Enabled)

for _, r in results do
	print(r)
end
print(string.format("STEP31 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
