local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

local EVENTS = { "RunIntent", "SetSetting", "Settings", "Whistle", "Caravan", "Shop", "Katar", "Cargo", "Notify", "Tutorial", "Weather", "Trade", "Camp", "Progress", "Life", "Fight", "Admin", "Group", "Daily" }

function Net.server()
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	local out = {}
	for _, name in EVENTS do
		local ev = folder:FindFirstChild(name)
		if not ev then
			ev = Instance.new("RemoteEvent")
			ev.Name = name
			ev.Parent = folder
		end
		out[name] = ev
	end
	return out
end

function Net.client()
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	local out = {}
	for _, name in EVENTS do
		out[name] = folder:WaitForChild(name)
	end
	return out
end

return Net
