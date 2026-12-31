--!strict
local folder = script.Parent
local order = { "Data", "Tell", "Faults", "Perks", "Money", "Pens", "News", "Runs", "Naps", "Crew", "Social", "Quests", "Train", "Rebirths", "Codes", "Eggs", "Fuse", "Potions", "Goals", "Album", "Learn", "Trade", "Census", "Shop", "Spares", "Hub", "Calls", "PetEscape", "PawJar", "TailTug", "PetRace", "Heist", "GymParty", "Boards", "Champ", "Notify", "Restart", "Admin", "Characters" }
for _, name in order do
	local module = require(folder:FindFirstChild(name) :: ModuleScript) :: any
	local start = module.start :: () -> ()
	if start then
		start()
	end
end
