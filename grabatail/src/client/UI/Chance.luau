--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Products = require(Shared.Products)
local Net = require(script.Parent.Parent.Net)
local Cards = require(script.Parent.Cards)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Shop = require(script.Parent.Shop)
local Spare = require(script.Parent.Parent.Spare)
local Theme = require(script.Parent.Theme)

local Chance = {}
local TIME = 7
local panel: any = Modal.new("Second", "You let go!", "Chance", 940, 520, true)
panel.Hold = true
local body = panel.Body
local plate = Kit.new("Frame", { Name = "Animal", Size = UDim2.fromOffset(250, 250), Position = UDim2.fromOffset(8, 6), ZIndex = 4, Parent = body })
local title = Kit.text(body, { Text = "", Size = 62, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(286, 6), Box = UDim2.new(1, -290, 0, 66) })
Kit.text(body, { Text = "Jump back in and save your whole trailer, or go home with only your best animal.", Size = 40, Font = Theme.Body, Wrap = true, X = Enum.TextXAlignment.Left, Y = Enum.TextYAlignment.Top, At = UDim2.fromOffset(286, 80), Box = UDim2.new(1, -290, 0, 130) })
local bar = Kit.bar(body, 590, 40, UDim2.fromOffset(286, 216), Theme.Bad)
local decide: ((boolean) -> ())?
local waiting = false
local item = Products.Items[1]

local function settle(yes: boolean)
	local fn = decide
	decide = nil
	panel.Close()
	if fn then
		fn(yes)
	end
end

local later = Kit.text(body, { Text = "", Size = 34, Color = Theme.Gold, At = UDim2.new(1, -560, 1, -166), Box = UDim2.fromOffset(560, 36), Name = "Later" })
local free = Kit.button(body, { W = 560, H = 124, Paint = "Lime", Text = "Jump back  FREE", TextSize = 56, TextAt = UDim2.fromOffset(112, -1), TextBox = UDim2.new(1, -124, 1, 0), Icon = "Chance", IconSize = 128, IconAt = UDim2.fromOffset(66, 54), Shine = 3, At = UDim2.fromScale(1, 1), Anchor = Vector2.new(1, 1), Name = "Free" }, function()
	settle(true)
	Net.send("Spare", true)
end)
local go = Kit.button(body, { W = 560, H = 124, Paint = "Lime", Text = "Jump back  " .. Shop.robux(item.Price), TextSize = 58, Shine = 3, At = UDim2.fromScale(1, 1), Anchor = Vector2.new(1, 1), Name = "Yes" }, function()
	waiting = true
	MarketplaceService:PromptProductPurchase(Players.LocalPlayer, item.Id)
end)
Kit.button(body, { W = 300, H = 124, Paint = "Purple", Text = "Go home", TextSize = 50, At = UDim2.fromScale(0, 1), Anchor = Vector2.new(0, 1), Name = "No" }, function()
	settle(false)
end)
MarketplaceService.PromptProductPurchaseFinished:Connect(function(_, id, bought)
	if id == item.Id and waiting then
		waiting = false
		if bought then
			settle(true)
		end
	end
end)

function Chance.ask(name: string, variant: number, answer: (boolean) -> ())
	decide = answer
	waiting = false
	Kit.clear(plate)
	local rank = Cards.rank(name)
	local card = Cards.plate(plate, rank, 32, { Size = UDim2.fromScale(1, 1), Line = 7 })
	Cards.animal(card, name, variant, 220, UDim2.fromScale(0.5, 0.5), true, 4)
	local pet: Catch.Pet = { Id = 0, Name = name, Variant = variant, Size = 1, Odds = 2 }
	title.Text = Catch.title(pet)
	title.TextSize = math.min(62, 1000 / #title.Text)
	Cards.dye(title, pet)
	local have = Spare.count()
	free.Root.Visible, go.Root.Visible = have > 0, have < 1
	panel.First = if have > 0 then free.Root else go.Root
	later.Text = if have > 0 then have .. (if have == 1 then " free jump left" else " free jumps left") else "Next free jump in " .. Spare.wait()
	panel.Open()
	task.spawn(function()
		local left, held = TIME, 0
		while left > 0 and decide == answer do
			local dt = task.wait()
			held += dt
			if not waiting or held > 60 then
				left -= dt
			end
			bar.Set(left / TIME)
		end
		if decide == answer then
			settle(false)
		end
	end)
end

return Chance
