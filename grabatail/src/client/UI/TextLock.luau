--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

type Words = TextLabel | TextButton | TextBox
type Row = { Cap: UITextSizeConstraint, Links: { RBXScriptConnection } }

local TextLock = {}
local rows: { [Instance]: Row } = {}
local scales: { [Instance]: RBXScriptConnection } = {}
local dirty: { [Instance]: boolean } = {}
local loose: { Words } = {}
local links: { RBXScriptConnection } = {}
local on = false

local function words(item: Instance): boolean
	return item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox")
end

local function scaleOf(item: Instance): number
	local k = 1
	local at: Instance? = item
	while at and not at:IsA("LayerCollector") do
		local own = at:FindFirstChildOfClass("UIScale")
		if own then
			k *= own.Scale
		end
		at = at.Parent
	end
	return k
end

local function cap(item: Instance)
	local row = rows[item]
	if row then
		row.Cap.MaxTextSize = math.max(1, math.floor((item :: any).TextSize * scaleOf(item) + 0.5))
	end
end

local function drop(item: Instance)
	local row = rows[item]
	if row then
		rows[item] = nil
		for _, link in row.Links do
			link:Disconnect()
		end
		row.Cap:Destroy()
	end
	local link = scales[item]
	if link then
		scales[item] = nil
		link:Disconnect()
	end
end

local function add(item: Instance)
	if item:IsA("UIScale") and not scales[item] then
		local function changed()
			if item.Parent then
				dirty[item.Parent] = true
			end
		end
		scales[item] = item:GetPropertyChangedSignal("Scale"):Connect(changed)
		changed()
	elseif words(item) and not rows[item] and not (item :: TextLabel).TextScaled then
		local limit = Instance.new("UITextSizeConstraint")
		limit.Name = "Lock"
		rows[item] = {
			Cap = limit,
			Links = {
				(item :: any):GetPropertyChangedSignal("TextSize"):Connect(function()
					dirty[item] = true
				end),
			},
		}
		cap(item)
		limit.Parent = item
	end
end

local function flush()
	if next(dirty) == nil then
		return
	end
	local now = dirty
	dirty = {}
	for root in now do
		cap(root)
		for _, item in root:GetDescendants() do
			cap(item)
		end
	end
end

local function start()
	local home = Players.LocalPlayer:WaitForChild("PlayerGui")
	on = true
	table.insert(links, home.DescendantAdded:Connect(function(item)
		add(item)
		if words(item) then
			dirty[item] = true
		end
	end))
	table.insert(links, home.DescendantRemoving:Connect(drop))
	table.insert(links, RunService.PreRender:Connect(flush))
	for _, item in home:GetDescendants() do
		add(item)
	end
	for _, item in loose do
		add(item)
	end
end

local function stop()
	on = false
	for _, link in links do
		link:Disconnect()
	end
	table.clear(links)
	for item in table.clone(rows) do
		drop(item)
	end
	for item in table.clone(scales) do
		drop(item)
	end
	table.clear(dirty)
end

local function check()
	local want = GuiService.PreferredTextSize ~= Enum.PreferredTextSize.Medium
	if want ~= on then
		if want then
			start()
		else
			stop()
		end
	end
end

function TextLock.keep(item: Words)
	table.insert(loose, item)
	if on then
		add(item)
	end
end

GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(check)
check()

return TextLock
