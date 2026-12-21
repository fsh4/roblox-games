-- Polish pass A cloud test: the owner sees their own class tag, the shorter day, the death and summary panels and
-- the fixed one-line notice pills, with the noisy notices gone.
-- Run: python3 tools/cloud.py run tests/step18_polish.luau <version>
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
local TopBar = require(Shared.Ui.TopBar)
local DeathPanel = require(Shared.Ui.DeathPanel)
local SummaryPanel = require(Shared.Ui.SummaryPanel)
local Services = ServerScriptService.Server.Services
local NT = require(ReplicatedStorage.Shared.Ui.ClassTag)
local RoadService = require(Services.RoadService)

local g = NT.build({})
check("the owner sees their own class tag", g.PlayerToHideFrom == nil and g.StudsOffset.Y >= 3)
check("the tag is big enough to read", g.Size.X.Offset >= 240 and g.Size.Y.Offset >= 36)

check("a day of 4 minutes and a night of 4", RoadService.DAY == 240 and RoadService.NIGHT == 240)

for _, touch in { false, true } do
	local root = Instance.new("Frame")
	root.Size = UDim2.fromOffset(1280, 720)
	local r = DeathPanel.build(root, touch)
	check("death panel builds (touch " .. tostring(touch) .. ")", r.title ~= nil and r.cause ~= nil and r.who ~= nil and r.getUp ~= nil and r.leave ~= nil and r.hint ~= nil)
	check("death title reads YOU DIED", r.title.Text == "YOU DIED")
	root:Destroy()
end
check("a known cause passes through", DeathPanel.causeText("Stung by a scorpion") == "Stung by a scorpion")
check("an unknown cause has a fallback", DeathPanel.causeText(nil) ~= "" and DeathPanel.causeText(nil) ~= nil)

for _, how in { "arrived", "lost", "fell" } do
	local root = Instance.new("Frame")
	root.Size = UDim2.fromOffset(1280, 720)
	local r = SummaryPanel.build(root, how == "arrived")
	local ok = pcall(SummaryPanel.fill, r, { how = how, party = 2, lost = 1, km = 12.4, time = 600, nights = 1, oases = 1, found = 5, sold = 2, silver = 40, revives = 0 })
	check("summary fills for " .. how, ok and string.find(r.km.Text, "12", 1, true) ~= nil)
	if how == "arrived" then
		check("an arrival offers only the way home", r.home.Visible and r.stay == nil and SummaryPanel.homeText(12.2) == "RETURN TO THE HAN (13)")
	else
		check("a lost run centres the home button", r.home.AnchorPoint.X == 0.5)
	end
	root:Destroy()
end
check("summary panel fits a phone after scaling", SummaryPanel.H <= 600)

local holder = TopBar.banner(Instance.new("Frame"), { title = "Thirsty", text = "drink water", kind = "warn" }, 1, true)
check("a notice pill has a fixed height", holder.AutomaticSize == Enum.AutomaticSize.None and holder.Size.Y.Offset == TopBar.NOTICE_H.touch)
check("a notice is one truncated line", holder:FindFirstChild("Line", true) ~= nil and holder:FindFirstChild("Line", true).TextTruncate == Enum.TextTruncate.AtEnd)
check("repeats count up", string.find(TopBar.noticeText("Thirsty", "drink", 4), "x4", 1, true) ~= nil)
check("no repeat count on the first notice", string.find(TopBar.noticeText("Thirsty", "drink", 1), "x1", 1, true) == nil)

for _, r in results do
	print(r)
end
print(string.format("STEP18 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
