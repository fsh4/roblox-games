--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Rebirth)
local Util = require(Shared.Util)
local Worlds = require(Shared.Worlds)
local Flair = require(script.Parent.Parent.Flair)
local Fx = require(script.Parent.Parent.Fx)
local Net = require(script.Parent.Parent.Net)
local Audio = require(script.Parent.Parent.Sound)
local Store = require(script.Parent.Parent.Store)
local Faces = require(script.Parent.Faces)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Raise = require(script.Parent.Raise)
local Shine = require(script.Parent.Shine)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Rebirth = { Ready = false }
Rebirth.Changed = nil :: ((boolean) -> ())?
local panel = Modal.new("Rebirth", "Rebirth", "Crown", 960, 778)

local function side(name: string, look: string, x: number): (TextLabel, TextLabel)
	local paint = Theme.Paint[look]
	local card = Kit.card(panel.Body, Theme.White, 20, 5, { Name = name, Size = UDim2.fromOffset(386, 178), Position = UDim2.fromOffset(x, 6) })
	Kit.fade(card, paint.Top, paint.Face)
	Kit.round(Kit.studs(card, 40, 0.8, 1), 20)
	if name == "Next" then
		Shine.spin(Kit.art(card, "Rays", 320, UDim2.fromScale(0.5, 0.5), Theme.White, 0.6, 2), 1)
		card.ClipsDescendants = true
	end
	Kit.text(card, { Text = name, Size = 42, At = UDim2.fromOffset(0, 4), Box = UDim2.new(1, 0, 0, 46) })
	Kit.icon(card, "Coin", 64, UDim2.fromOffset(54, 80), nil, 4)
	Kit.icon(card, "Grip", 70, UDim2.fromOffset(54, 138), nil, 4)
	local function line(y: number): TextLabel
		return Kit.text(card, { Text = "", Size = 42, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(98, y), Box = UDim2.new(1, -104, 0, 56), Z = 4 })
	end
	return line(50), line(108)
end
local nowCoins, nowTrain = side("Now", "Blue", 4)
local nextCoins, nextTrain = side("Next", "Yellow", 514)
local arrow = Kit.art(panel.Body, "Point", 100, UDim2.fromOffset(452, 96), Theme.Cash, 0, 5)
arrow.Rotation = -90

local function need(icon: string, y: number): (Kit.Bar, TextLabel)
	local bar = Kit.bar(panel.Body, 800, 56, UDim2.fromOffset(94, y), Theme.Gold)
	Kit.icon(panel.Body, icon, 88, UDim2.fromOffset(52, y + 28), nil, 6)
	return bar, Kit.text(bar.Root, { Text = "", Size = 42, Z = 6 })
end
local coinBar, coinText = need("Coin", 212)
local farBar, farText = need("Flag", 286)
local gate = Kit.card(panel.Body, Theme.White, 18, 5, { Name = "Gate", Size = UDim2.fromOffset(848, 76), Position = UDim2.fromOffset(28, 360) })
local gateFace = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(104, 104), Position = UDim2.fromOffset(8, -20), ZIndex = 4, Parent = gate })
local gateText = Kit.text(gate, { Text = "", Size = 42, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(122, 0), Box = UDim2.new(1, -140, 1, 0), Z = 5 })
local gateShown = ""
Shine.wag(gateFace, function()
	return gate:GetAttribute("Soon") == true
end, 0)

local function door(count: number, best: number)
	local world, need = Rules.opens(count, best)
	local soon = need == count + 1
	local key = if world then world.Name .. tostring(soon) else "Done"
	if key == gateShown then
		return
	end
	gateShown = key
	Kit.clear(gateFace)
	gate:SetAttribute("Soon", soon)
	if world then
		local tone = Util.hex(world.Color)
		gate.BackgroundColor3 = tone:Lerp(Theme.Ink, if soon then 0.1 else 0.45)
		Kit.icon(gateFace, Faces[world.Name].Pet .. ":N", 104, UDim2.fromScale(0.5, 0.5), nil, 6)
		gateText.Text = if soon then "This rebirth opens " .. world.Show .. "!" else world.Show .. " opens at Rebirth " .. need
	else
		gate.BackgroundColor3 = Theme.Cash:Lerp(Theme.Ink, 0.35)
		Kit.icon(gateFace, "Flag", 84, UDim2.fromScale(0.5, 0.5), nil, 6)
		gateText.Text = "Every zone is open"
	end
end
local lose = Kit.text(panel.Body, { Text = "", Size = 40, Color = Theme.Bad, At = UDim2.fromOffset(0, 442), Box = UDim2.new(1, 0, 0, 44) })
local keep = Kit.text(panel.Body, { Text = "You keep pets, gloves, bars and distance", Size = 40, Color = Theme.Cash, At = UDim2.fromOffset(0, 484), Box = UDim2.new(1, 0, 0, 44) })

local sure, grown = 0, 0
local go: Kit.Button
go = Kit.button(panel.Body, { W = 440, H = 104, Paint = "Lime", Text = "Rebirth!", TextSize = 62, At = UDim2.new(0.5, 0, 1, -2), Anchor = Vector2.new(0.5, 1), Name = "Go", Shine = 3 }, function()
	if not Rebirth.Ready then
		Audio.play("No")
		return
	end
	if os.clock() - sure > 3 then
		sure = os.clock()
		go.Say("Tap again!")
		go.Paint("Orange")
		return
	end
	sure = 0
	Net.send("Rebirth")
end)
panel.First = go.Root

local LIGHT = 9
local raised = 0

local function rates(count: number): (string, string)
	return Rules.coins(count) .. "x coins", Rules.train(count) .. "x training"
end

local function fill()
	local profile = Store.Profile
	local count = profile.Rebirths or 0
	local step = Rules.step(count)
	lose.Text = "Coins start again, " .. (if count == 0 then "half" else "10%") .. " of your trained Grip stays"
	keep.Text = if count == 0 then "New: egg nest and tails to wear!" else "You keep pets, gloves, bars and distance"
	panel.Title("Rebirth " .. count + 1)
	nowCoins.Text, nowTrain.Text = rates(count)
	door(count, profile.Best)
	if not step then
		nextCoins.Text, nextTrain.Text = "Max!", "Max!"
		coinText.Text, farText.Text = "Done", "Done"
		coinBar.Set(1)
		farBar.Set(1)
		go.Say("Max rebirth")
		go.Paint("Grey")
		return
	end
	nextCoins.Text, nextTrain.Text = rates(count + 1)
	local world = Worlds.List[step.World]
	local coins = Store.coins()
	coinText.Text = Util.short(math.min(coins, step.Coins)) .. " / " .. Util.short(step.Coins)
	if os.clock() > grown then
		coinBar.Set(math.max(coins / step.Coins, 0.03))
		farBar.Set(math.max(profile.Best / world.From, 0.03))
	end
	farText.Text = "Reach " .. world.Show .. "  " .. Util.comma(math.floor(math.min(profile.Best, world.From))) .. " / " .. Util.comma(world.From) .. " m"
	farBar.Paint(Util.hex(world.Color))
	if os.clock() - sure > 3 then
		go.Say(if Rebirth.Ready then "Rebirth!" else "Not yet")
		go.Paint(if Rebirth.Ready then "Lime" else "Grey")
	end
end

local function check()
	local profile = Store.Profile
	if not profile then
		return
	end
	local ready = Rules.ready(profile.Rebirths or 0, Store.coins(), profile.Best)
	if ready ~= Rebirth.Ready then
		Rebirth.Ready = ready
		local fn = Rebirth.Changed
		if fn then
			fn(ready)
		end
	end
end

function Rebirth.open()
	check()
	sure = 0
	fill()
	panel.Open()
	coinBar.Grow(coinBar.Fill.Size.X.Scale)
	farBar.Grow(farBar.Fill.Size.X.Scale)
	Kit.pop(nextCoins, 0.3, 0.5)
	Kit.pop(nextTrain, 0.3, 0.6)
	Kit.pop(arrow, 0.2, 0.45)
	grown = os.clock() + 0.8
	task.spawn(function()
		while panel.Shown do
			task.wait(0.5)
			check()
			fill()
		end
	end)
end

function Rebirth.start()
	Store.watch(check)
	Net.on("Raised", function(id, count)
		local player = Players:GetPlayerByUserId(id)
		local character = player and player.Character
		if not player then
			return
		end
		if player == Players.LocalPlayer then
			panel.Close()
			Audio.play("Jackpot")
			Raise.show(count)
			Fx.shake(0.5)
		else
			Toast.say(player.DisplayName .. " did rebirth " .. count .. "!")
		end
		if character then
			local at = character:GetPivot()
			local foot = (at * CFrame.new(0, -2.6, 0)).Position
			for index = 0, 2 do
				task.delay(index * 0.22, Flair.wave, at * CFrame.new(0, -2.4, 0), if index == 1 then "ffffff" else "ffd21f", 22 + index * 9, 0.6)
			end
			Flair.pillar(LIGHT, foot, Color3.fromHex("ffd21f"), "Raise")
			raised += 1
			local mine = raised
			task.delay(2.4, function()
				if raised == mine then
					Flair.pillar(LIGHT)
				end
			end)
			local human = character:FindFirstChildOfClass("Humanoid")
			if human and player == Players.LocalPlayer then
				human:ChangeState(Enum.HumanoidStateType.Jumping)
			end
			Fx.burst("Confetti", at.Position + Vector3.new(0, 5, 0), 50)
			Fx.burst("Star", at.Position + Vector3.new(0, 2, 0), 24, "ffe36b")
		end
	end)
	task.spawn(function()
		while true do
			task.wait(2)
			check()
		end
	end)
end

return Rebirth
