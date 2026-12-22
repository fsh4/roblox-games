local Controllers = script.Parent:WaitForChild("Controllers")

for _, name in { "SoundController", "HudController", "InputController", "SettingsController", "GroupController", "DailyController", "ClassTagController", "NotifyController", "PromptController", "LobbyController", "ShopController", "CamelController", "CamelGuide", "LineController", "CargoController", "TradeController", "CampController", "PoseController", "YelpController", "LobbyPoseController", "HeldController", "PlayController", "FlameController", "BirdController", "WaterController", "FountainController", "WeatherController", "TutorialController", "TipsController", "NightGuideController", "LifeController", "CityController", "WrongWayController", "MapController", "BinocularsController", "ProgressController", "EnemyController", "DreadController", "CritterController", "FootstepController", "AdminController" } do
	local ok, err = pcall(function()
		require(Controllers:WaitForChild(name)).start()
	end)
	if not ok then
		warn("[Kervan] " .. name .. " failed: " .. tostring(err))
	end
end

game:GetService("Players").LocalPlayer:SetAttribute("KervanClientReady", true)
