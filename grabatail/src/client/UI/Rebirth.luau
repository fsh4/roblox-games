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
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Shine = require(script.Parent.Shine)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Rebirth = { Ready = false }
Rebirth.Changed = nil :: ((boolean) -> ())?
local panel = Modal.new("Rebirth", "Rebirth", "Crown", 1120, 790)

local function side(name: string, look: string, x: number): (TextLabel, TextLabel)
	local paint = Theme.Paint[look]
	local card = Kit.card(panel.Body, Theme.White, 20, 5, { Name = name, Size = UDim2.fromOffset(450, 216), Position = UDim2.fromOffset(x, 6) })
	Kit.fade(card, paint.Top, paint.Face)
	Kit.round(Kit.studs(card, 40, 0.8, 1), 20)
	if name == "Next" then
		Shine.spin(Kit.art(card, "Rays", 360, UDim2.fromScale(0.5, 0.5), Theme.White, 0.6, 2), 1)
		card.ClipsDescendants = true
	end
	Kit.text(card, { Text = name, Size = 44, At = UDim2.fromOffset(0, 8), Box = UDim2.new(1, 0, 0, 48) })
	Kit.icon(card, "Coin", 72, UDim2.fromOffset(76, 100), nil, 4)
	Kit.icon(card, "Grip", 80, UDim2.fromOffset(76, 168), nil, 4)
	local function line(y: number): TextLabel
		return Kit.text(card, { Text = "", Size = 50, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(130, y), Box = UDim2.new(1, -136, 0, 60), Z = 4 })
	end
	return line(68), line(138)
end
local nowCoins, nowTrain = side("Now", "Blue", 4)
local nextCoins, nextTrain = side("Next", "Yellow", 606)
local arrow = Kit.art(panel.Body, "Point", 112, UDim2.fromOffset(530, 114), Theme.Cash, 0, 5)
arrow.Rotation = -90

local function need(icon: string, y: number): (Kit.Bar, TextLabel)
	local bar = Kit.bar(panel.Body, 940, 66, UDim2.fromOffset(108, y), Theme.Gold)
	Kit.icon(panel.Body, icon, 104, UDim2.fromOffset(64, y + 33), nil, 6)
	return bar, Kit.text(bar.Root, { Text = "", Size = 46, Z = 6 })
end
local coinBar, coinText = need("Coin", 258)
local farBar, farText = need("Flag", 348)
Kit.text(panel.Body, { Text = "Coins and trained Grip start again", Size = 44, Color = Theme.Bad, At = UDim2.fromOffset(0, 432), Box = UDim2.new(1, 0, 0, 50) })
Kit.text(panel.Body, { Text = "You keep pets, gloves, bars and distance", Size = 44, Color = Theme.Cash, At = UDim2.fromOffset(0, 484), Box = UDim2.new(1, 0, 0, 50) })

local sure = 0
local go: Kit.Button
go = Kit.button(panel.Body, { W = 560, H = 122, Paint = "Lime", Text = "Rebirth!", TextSize = 70, At = UDim2.new(0.5, 0, 1, -2), Anchor = Vector2.new(0.5, 1), Name = "Go", Shine = 3 }, function()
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

local function rates(count: number): (string, string)
	return Rules.coins(count) .. "x coins", Rules.train(count) .. "x training"
end

local function fill()
	local profile = Store.Profile
	local count = profile.Rebirths or 0
	local step = Rules.step(count)
	panel.Title(if count > 0 then "Rebirth " .. count else "Rebirth")
	nowCoins.Text, nowTrain.Text = rates(count)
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
	coinBar.Set(math.max(coins / step.Coins, 0.03))
	farText.Text = "Reach " .. world.Show .. "  " .. Util.comma(math.floor(math.min(profile.Best, world.From))) .. " / " .. Util.comma(world.From) .. " m"
	farBar.Set(math.max(profile.Best / world.From, 0.03))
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
			Toast.say("Rebirth " .. count .. "! " .. Rules.coins(count) .. "x coins")
		else
			Toast.say(player.DisplayName .. " did rebirth " .. count .. "!")
		end
		if character then
			local at = character:GetPivot()
			Flair.wave(at * CFrame.new(0, -2, 0), "ffd21f", 34)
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
