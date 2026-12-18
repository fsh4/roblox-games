-- The katar button. One round button beside the jump button (H on a keyboard, d-pad right on a pad) does the
-- one thing that fits where you stand: TIE ON when your camel's head is close behind another camel (you lead
-- it, ride it or stand by it), UNTIE when your camel is in a line, CUT ROPE by your camel when someone is tied
-- on behind it. The server checks every press (KatarService).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Camel = require(Shared.Creatures.Camel)
local ActionButton = require(Shared.Ui.ActionButton)
local HudController = require(script.Parent.HudController)
local SoundController = require(script.Parent.SoundController)

local C = Config.CAMEL
local player = Players.LocalPlayer
local LineController = {}

local remotes
local current = nil -- { mode = "tie" | "untie" | "cut", target = Model? }
local hinted = false

local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function behind(folder, model)
	local id = model:GetAttribute("CamelId")
	if not id then
		return nil
	end
	for _, c in folder:GetChildren() do
		if c:GetAttribute("TiedTo") == id then
			return c
		end
	end
	return nil
end

local function frontOf(folder, model)
	local id = model:GetAttribute("TiedTo") or 0
	if id == 0 then
		return nil
	end
	for _, c in folder:GetChildren() do
		if c:GetAttribute("CamelId") == id then
			return c
		end
	end
	return nil
end

-- the line a camel is in, first camel first
function LineController.lineOf(folder, model): { Model }
	local head, guard = model, 0
	while guard < 16 do
		local f = frontOf(folder, head)
		if not f then
			break
		end
		head = f
		guard += 1
	end
	local out = {}
	local cur = head
	guard = 0
	while cur and guard < 16 do
		table.insert(out, cur)
		cur = behind(folder, cur)
		guard += 1
	end
	return out
end

local function chainFrom(folder, model): number
	local n, cur, guard = 0, model, 0
	while cur and guard < 16 do
		n += 1
		cur = behind(folder, cur)
		guard += 1
	end
	return n
end

-- the camel a press of TIE ON would follow, from where your camel's root stands
function LineController.tieTarget(folder, mine): Model?
	local root = mine:FindFirstChild("Root")
	if not root or mine:GetAttribute("Down") then
		return nil
	end
	local own = chainFrom(folder, mine)
	local best, bd = nil, C.LINE_REACH
	for _, c in folder:GetChildren() do
		local owner = c:GetAttribute("OwnerId") or 0
		if c ~= mine and owner ~= 0 and c:FindFirstChild("Saddle") and not c:GetAttribute("Ambient") and not c:GetAttribute("Down") then
			local line = LineController.lineOf(folder, c)
			if not table.find(line, mine) and #line + own <= C.LINE_MAX and line[1] == c then
				local last = line[#line]
				local lr = last:FindFirstChild("Root")
				if lr then
					local d = flatDist(Camel.lineSlot(lr.CFrame), root.Position)
					if d < bd then
						best, bd = last, d
					end
				end
			end
		end
	end
	return best
end

local function decide()
	local folder = Workspace:FindFirstChild("Camels")
	local name = player:GetAttribute("CamelName")
	local mine = folder and name and folder:FindFirstChild(name)
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local mr = mine and mine:FindFirstChild("Root")
	if not folder or not mine or not mr or not hrp then
		return nil
	end
	local riding = mine:GetAttribute("RiderId") == player.UserId
	local by = riding or flatDist(hrp.Position, mr.Position) <= 14 or mine:GetAttribute("LeaderId") == player.UserId
	if not by then
		return nil
	end
	if (mine:GetAttribute("TiedTo") or 0) ~= 0 then
		return { mode = "untie" }
	end
	local target = LineController.tieTarget(folder, mine)
	if target then
		return { mode = "tie", target = target }
	end
	if not riding and behind(folder, mine) then
		return { mode = "cut" }
	end
	return nil
end

local function press()
	if not current then
		return
	end
	remotes.Katar:FireServer(current.mode, current.target)
	SoundController.play("click", 0.5, if current.mode == "tie" then 1.1 else 0.9)
end

local function refresh()
	local r = HudController.refs and HudController.refs.line
	if not r then
		return
	end
	if not r.button:GetAttribute("Bound") then
		r.button:SetAttribute("Bound", true)
		r.button.Activated:Connect(press)
	end
	local ok, res = pcall(decide)
	current = if ok then res else nil
	r.button.Visible = current ~= nil
	if current then
		ActionButton.lineMode(r, current.mode)
		if current.mode == "tie" and not hinted then
			hinted = true
			HudController.showHint("Tie your camel on - the line follows the first camel, and its camels share their feed", 5)
		end
	end
end

function LineController.start()
	if not Config.isJourney() then
		return
	end
	remotes = Net.client()
	ContextActionService:BindAction("KervanLine", function(_, state)
		if state == Enum.UserInputState.Begin and current then
			press()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.H, Enum.KeyCode.DPadRight)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.15 then
			acc = 0
			refresh()
		end
	end)
end

return LineController
