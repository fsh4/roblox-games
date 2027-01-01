--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Config = require(Shared.Config)
local Grip = require(Shared.Grip)
local Intro = require(Shared.Intro)
local Layout = require(Shared.Pens)
local Util = require(Shared.Util)
local Worth = require(Shared.Worth)
local Audio = require(script.Parent.Parent.Sound)
local Net = require(script.Parent.Parent.Net)
local Store = require(script.Parent.Parent.Store)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Pets = require(script.Parent.Pets)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)

local Full = {}
local due = false
local weak: { Catch.Pet } = {}
local panel = Modal.new("Full", "Barn full", "Barn", 760, 480, false, true)
local body = panel.Body
local count = Kit.text(body, { Text = "", Size = 84, Color = Theme.Bad, Box = UDim2.new(1, 0, 0, 84), Name = "Count" })
local note = Kit.text(body, { Text = "", Size = 36, Font = Theme.Body, Wrap = true, At = UDim2.fromOffset(20, 84), Box = UDim2.new(1, -40, 0, 60), Name = "Note" })

local function ready(text: string)
	panel.Close()
	Audio.play("Quest")
	Toast.say(text)
end

local sell = Kit.button(body, { W = 680, H = 108, Paint = "Lime", Text = "", TextSize = 52, At = UDim2.new(0.5, 0, 0, 176), Anchor = Vector2.new(0.5, 0), Name = "SellWeak", Shine = 3 }, function()
	if #weak == 0 then
		return
	end
	local ids = {}
	for _, pet in weak do
		table.insert(ids, pet.Id)
	end
	Net.send("Sell", ids)
	Audio.play("Coins")
	ready("Sold " .. #ids .. " animals for " .. Util.short(Worth.sum(weak)))
	table.clear(weak)
end)
local pick = Kit.button(body, { W = 330, H = 100, Paint = "Blue", Text = "Choose", TextSize = 48, At = UDim2.new(0.5, -340, 0, 304), Name = "Choose" }, function()
	panel.Close(true)
	Pets.sell()
end)
local grow = Kit.button(body, { W = 330, H = 100, Paint = "Purple", Text = "", TextSize = 40, At = UDim2.new(0.5, 10, 0, 304), Name = "Bigger" }, function()
	local profile = Store.Profile
	local price = Layout.price(profile.Slots)
	if price and Store.coins() >= price then
		Pets.build()
		ready("Bigger pen, more room!")
	else
		Pets.build()
	end
end)

function Full.now(): boolean
	local profile = Store.Profile
	return profile ~= nil and Layout.stored(profile.Pets) >= Layout.hold(profile.Slots)
end

function Full.open()
	local profile = Store.Profile
	due = false
	if not Full.now() then
		return
	end
	local power = Grip.max(profile.Trained, profile.Tails, Players.LocalPlayer:GetAttribute("Grip") == true, Intro.worn(profile))
	weak = Worth.weak(profile.Pets, power)
	table.sort(weak, function(a, b)
		local x, y = Catch.income(a), Catch.income(b)
		return if x == y then a.Id < b.Id else x < y
	end)
	count.Text = Layout.stored(profile.Pets) .. "/" .. Layout.hold(profile.Slots)
	note.Text = "Make some room, then ride!"
	sell.Root.Visible = #weak > 0
	sell.Say("Sell " .. #weak .. " weak  +" .. Util.short(Worth.sum(weak)))
	local y = if #weak > 0 then 304 else 200
	pick.Root.Position = UDim2.new(0.5, -340, 0, y)
	grow.Root.Position = UDim2.new(0.5, 10, 0, y)
	local price = Layout.price(profile.Slots)
	grow.Root.Visible = price ~= nil
	if price then
		grow.Say("+" .. Config.Pen.More .. " room  " .. Util.short(price))
		grow.Paint(if Store.coins() >= price then "Purple" else "Grey")
	end
	panel.First = if #weak > 0 then sell.Root else pick.Root
	panel.Open()
	Audio.play("No")
end

function Full.stop(hub: boolean): boolean
	if not Full.now() then
		return false
	end
	due = true
	if hub then
		Full.open()
	end
	return true
end

function Full.home()
	if due then
		task.delay(0.35, Full.open)
	end
end

return Full
