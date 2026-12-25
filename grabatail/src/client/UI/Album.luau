--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Album)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Kit = require(script.Parent.Kit)
local Shine = require(script.Parent.Shine)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

export type Strip = { Root: Frame, Fill: (any, string) -> () }

local Album = {}
Album.Ready = false
Album.Changed = nil :: ((boolean) -> ())?

local function percent(share: number): string
	return "+" .. math.floor(share * 100 + 0.5) .. "%"
end

local function prize(key: string, step: number): (string, Color3)
	if key == Rules.All then
		return percent(Rules.Luck) .. " luck forever", Theme.Clover
	elseif step == 1 then
		return "2x luck " .. Rules.Minutes .. " min", Theme.Clover
	end
	return percent(Rules.Coins) .. " coins forever", Theme.Gold
end

function Album.strip(parent: Instance, name: string, at: UDim2, wide: number): Strip
	local root = Kit.new("Frame", { Name = name, Position = at, Size = UDim2.fromOffset(wide + 330, 64), ZIndex = 4, Parent = parent })
	local bar = Kit.bar(root, wide, 48, UDim2.fromOffset(2, 8), Theme.Cash)
	local text = Kit.text(bar.Root, { Text = "", Size = 38, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(16, 0), Box = UDim2.new(0.5, -40, 1, 0), Z = 7 })
	local marks: { ImageLabel } = {}
	for index = 1, 2 do
		marks[index] = Kit.icon(bar.Root, "Gifts", 78, UDim2.new(index / 2, if index == 2 then 10 else 0, 0.5, 0), nil, 6)
		Shine.wag(marks[index], function()
			return marks[index]:GetAttribute("Ripe") == true
		end, index)
	end
	local line = Kit.text(root, { Text = "", Size = 34, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(wide + 58, 8), Box = UDim2.fromOffset(272, 48), Name = "Prize" })
	local now = ""
	local claim: Kit.Button
	claim = Kit.button(root, { W = 200, H = 62, Paint = "Lime", Text = "Claim!", TextSize = 42, At = UDim2.fromOffset(wide + 62, 0), Name = "Claim", Shine = 1 }, function()
		Net.send("Album", now)
		Audio.play("Quest")
		Kit.pop(claim.Root, 0.8, 0.3)
	end)
	return {
		Root = root,
		Fill = function(profile: any, key: string)
			now = key
			local taken: number = profile.Album[key] or 0
			local have = Rules.have(profile.Tails, key)
			local ripe = Rules.ripe(profile.Tails, profile.Album, key)
			root.Visible = Rules.need(key, 1) ~= nil
			if not root.Visible then
				return
			end
			local whole = key == Rules.All
			local due = Rules.need(key, taken + 1)
			local most = if whole then due or Rules.Totals[#Rules.Totals] else Rules.need(key, 2) :: number
			bar.Set(have / most)
			bar.Paint(if whole then Theme.Clover else Util.hex(Worlds.List[Worlds.Index[key]].Color))
			text.Text = math.min(have, most) .. " / " .. most .. (if whole then " tails" else "")
			marks[1].Visible = not whole
			for index, mark in marks do
				local step = if whole then taken + 1 else index
				local need = Rules.need(key, step)
				local done = step <= taken or need == nil
				mark:SetAttribute("Ripe", not done and have >= (need :: number))
				mark.ImageTransparency = if done then 0.6 else 0
			end
			claim.Root.Visible = ripe
			line.Visible = not ripe
			if due then
				line.Text, line.TextColor3 = prize(key, taken + 1)
			else
				line.Text, line.TextColor3 = "All done!", Theme.Cash
			end
		end,
	}
end

function Album.watch(profile: any, keys: any)
	if keys.AlbumWon and not keys.All then
		local won = profile.AlbumWon
		local said = {}
		for step = won.From + 1, won.To do
			if won.Key ~= Rules.All then
				table.insert(said, (prize(won.Key, step)))
			end
		end
		if won.Key == Rules.All then
			said[1] = percent(Rules.Luck * (won.To - won.From)) .. " luck forever"
		end
		Toast.say(table.concat(said, " and ") .. "!")
		Audio.play("Room")
	end
	if keys.All or keys.Tails or keys.Album then
		local ready = Rules.any(profile.Tails, profile.Album)
		if ready ~= Album.Ready then
			Album.Ready = ready
			local fn = Album.Changed
			if fn then
				fn(ready)
			end
		end
	end
end

return Album
