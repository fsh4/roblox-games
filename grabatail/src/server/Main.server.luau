--!strict
local folder = script.Parent
local order = { "Data", "Tell", "Faults", "Money", "Pens", "News", "Runs", "Train", "Shop", "Hub", "Boards", "Characters" }
for _, name in order do
	local module = require(folder:FindFirstChild(name) :: ModuleScript) :: any
	local start = module.start :: () -> ()
	if start then
		start()
	end
end
