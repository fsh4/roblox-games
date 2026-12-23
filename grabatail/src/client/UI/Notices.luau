--!strict
local ExperienceNotificationService = game:GetService("ExperienceNotificationService")
local Workspace = game:GetService("Workspace")

local Store = require(script.Parent.Parent.Store)

local Notices = {}
local open = false
local asked = false

local function ask()
	pcall(function()
		if ExperienceNotificationService:CanPromptOptInAsync() then
			ExperienceNotificationService:PromptOptIn()
		end
	end)
end

function Notices.start()
	Store.watch(function(profile, keys)
		if not keys.Gift then
			return
		end
		if open and not profile.Gift.Open and not asked and Workspace:GetAttribute("Notices") == true then
			asked = true
			task.delay(4, ask)
		end
		open = profile.Gift.Open
	end)
end

return Notices
