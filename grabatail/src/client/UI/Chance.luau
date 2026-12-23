--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catch = require(Shared.Catch)
local Products = require(Shared.Products)
local Cards = require(script.Parent.Cards)
local Kit = require(script.Parent.Kit)
local Modal = require(script.Parent.Modal)
local Shop = require(script.Parent.Shop)
local Theme = require(script.Parent.Theme)

local Chance = {}
local TIME = 7
local panel: any = Modal.new("Second", "YOU LET GO!", "Chance", "Red", 900, 560, true);
(panel.Root:FindFirstChild("Close") :: TextButton).Visible = false
panel.Hold = true
local body = panel.Body
local plate = Kit.new("Frame", { Name = "Animal", Size = UDim2.fromOffset(250, 250), Position = UDim2.fromOffset(8, 6), ZIndex = 4, Parent = body })
local title = Kit.text(body, { Text = "", Size = 50, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(286, 8), Box = UDim2.new(1, -290, 0, 56) })
Kit.text(body, { Text = "Jump back in and keep your full luck, or go home with half of it.", Size = 34, Font = Theme.Body, Wrap = true, X = Enum.TextXAlignment.Left, Y = Enum.TextYAlignment.Top, At = UDim2.fromOffset(286, 74), Box = UDim2.new(1, -300, 0, 120) })
local bar = Kit.bar(body, 530, 36, UDim2.fromOffset(286, 212), Theme.Bad)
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

local go = Kit.button(body, { W = 520, H = 112, Paint = "Lime", Text = "JUMP BACK  " .. Shop.robux(item.Price), TextSize = 44, At = UDim2.fromScale(1, 1), Anchor = Vector2.new(1, 1), Name = "Yes" }, function()
	waiting = true
	MarketplaceService:PromptProductPurchase(Players.LocalPlayer, item.Id)
end)
panel.First = go.Root
Kit.button(body, { W = 280, H = 112, Paint = "Grey", Text = "GO HOME", TextSize = 42, At = UDim2.fromScale(0, 1), Anchor = Vector2.new(0, 1), Name = "No" }, function()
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
	title.TextSize = math.min(50, 960 / #title.Text)
	Cards.dye(title, pet)
	panel.Open()
	task.spawn(function()
		local left = TIME
		while left > 0 and decide == answer do
			local dt = task.wait()
			if not waiting then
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
