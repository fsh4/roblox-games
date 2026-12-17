--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Items = require(Shared.Items)
local Trade = require(Shared.Trade)
local Scale = require(Shared.Ui.Scale)
local TradePanel = require(Shared.Ui.TradePanel)
local SoundController = require(script.Parent.SoundController)
local CargoController = require(script.Parent.CargoController)

local TradeController = {}

local player = Players.LocalPlayer
local remotes: any = nil
local gui: ScreenGui? = nil
local refs: any = nil
local state: any = nil
local tab = "sell"
local shown: { any } = {}
local sel = 1

local function itemName(id: string): string
	local it = Items.BY_ID[id]
	return if it then it.name else id
end

local function goodsTotal(): number
	local t = 0
	for _, e in (state and state.sell or {}) do
		if Trade.isGoods(e.id) then
			t += e.price
		end
	end
	return t
end

local function redraw()
	if refs and state then
		shown, sel = TradePanel.fill(refs, state, tab, itemName, CargoController.icon, goodsTotal(), sel)
	end
end

local function close(tell: boolean)
	if gui then
		gui.Enabled = false
	end
	state = nil
	ContextActionService:UnbindAction("KervanTradeClose")
	if tell and remotes then
		remotes.Trade:FireServer("close")
	end
end

local function build()
	if gui then
		return
	end
	local g = Instance.new("ScreenGui")
	g.Name = "KervanTrade"
	g.ResetOnSpawn = false
	g.DisplayOrder = 10
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	g.Enabled = false
	g.Parent = player:WaitForChild("PlayerGui")
	gui = g
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Parent = g
	local ui = Instance.new("UIScale")
	ui.Parent = root
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local function fit()
		local size = g.AbsoluteSize
		local s = Scale.panel(math.max(size.X, 1), math.max(size.Y, 1), touch, TradePanel.H, TradePanel.W)
		ui.Scale = s
		root.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	fit()
	g:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	refs = TradePanel.build(root, touch)
	refs.close.Activated:Connect(function()
		SoundController.play("click", 0.5)
		close(true)
	end)
	refs.tabSell.Activated:Connect(function()
		tab = "sell"
		sel = 1
		SoundController.play("click", 0.4)
		redraw()
	end)
	refs.tabBuy.Activated:Connect(function()
		tab = "buy"
		sel = 1
		SoundController.play("click", 0.4)
		redraw()
	end)
	refs.all.Activated:Connect(function()
		if goodsTotal() > 0 then
			remotes.Trade:FireServer("sellGoods")
		else
			SoundController.play("no", 0.5)
		end
	end)
	local function act(i: number)
		local e = shown[i]
		if not e or not state then
			return
		end
		if e.kind == "sell" then
			remotes.Trade:FireServer("sell", e.from, e.index)
		elseif state.silver >= e.price then
			remotes.Trade:FireServer("buy", e.id)
		else
			SoundController.play("no", 0.5)
			TradePanel.receipt(refs, string.format("Need %d more silver", e.price - state.silver), false)
		end
	end
	for i, r in refs.rows do
		r.frame.Activated:Connect(function()
			if sel ~= i then
				sel = i
				SoundController.play("click", 0.3)
				redraw()
			end
		end)
		r.act.Activated:Connect(function()
			sel = i
			act(i)
			redraw()
		end)
	end
	refs.card.act.Activated:Connect(function()
		act(sel)
	end)
end

local function openWith(s: any)
	build()
	local first = state == nil
	state = s
	if first then
		tab = "sell"
		sel = 1
		if refs then
			TradePanel.receipt(refs, "", true)
		end
		SoundController.play("pop", 0.35)
		ContextActionService:BindAction("KervanTradeClose", function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				close(true)
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.KeyCode.Escape, Enum.KeyCode.ButtonB)
	end
	if gui then
		gui.Enabled = true
	end
	redraw()
end

function TradeController.start()
	if not Config.isJourney() then
		return
	end
	remotes = Net.client()
	remotes.Trade.OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any)
		if kind == "state" and type(a) == "table" then
			openWith(a)
		elseif kind == "closed" then
			close(false)
		elseif kind == "sold" and type(a) == "string" then
			SoundController.play("coins", 0.6, 1.05)
			TradePanel.receipt(refs, string.format("Sold %s  +%d silver", itemName(a), b or 0), true)
		elseif kind == "soldAll" then
			SoundController.play("buy", 0.6)
			TradePanel.receipt(refs, string.format("Sold %d goods  +%d silver", a or 0, b or 0), true)
		elseif kind == "bought" and type(a) == "string" then
			SoundController.play("coins", 0.55, 0.9)
			local where = if b == "Camel" then "on your camel" elseif b == "Rounds" then "to your rounds" elseif b == "Ground" then "at your feet" elseif b == "Carry" then "in your arms" else "in your bag"
			TradePanel.receipt(refs, string.format("Bought %s  ·  %s", itemName(a), where), true)
		elseif kind == "refused" then
			SoundController.play("no", 0.5)
			if b == "silver" then
				TradePanel.receipt(refs, "Not enough silver: sell something first", false)
			elseif type(b) == "string" then
				TradePanel.receipt(refs, "The trader shakes his head", false)
			end
		end
	end)
	-- walking away closes the window
	RunService.Heartbeat:Connect(function()
		if not state or not gui or not gui.Enabled then
			return
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local pos = state.pos
		local near = root ~= nil and typeof(pos) == "Vector3" and (pos - root.Position).Magnitude <= Trade.REACH + 4
		if not near then
			close(true)
		end
	end)
end

return TradeController
