local Controllers = script.Parent:WaitForChild("Controllers")

for _, name in { "SoundController", "HudController", "InputController", "SettingsController", "PromptController", "LobbyController", "ShopController", "CamelController", "CamelGuide", "CargoController" } do
	local ok, err = pcall(function()
		require(Controllers:WaitForChild(name)).start()
	end)
	if not ok then
		warn("[Kervan] " .. name .. " failed: " .. tostring(err))
	end
end

game:GetService("Players").LocalPlayer:SetAttribute("KervanClientReady", true)
