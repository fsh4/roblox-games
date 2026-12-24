--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.Data.World) :: any
local Gloves = require(Shared.Gloves)
local Layout = require(Shared.Pens)
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Mover = require(script.Parent.Mover)
local Nest = require(script.Parent.Nest)
local Pen = require(script.Parent.Pen)
local Store = require(script.Parent.Store)
local Eggs = require(script.Parent.UI.Eggs)
local Kit = require(script.Parent.UI.Kit)
local Menu = require(script.Parent.UI.Menu)
local Theme = require(script.Parent.UI.Theme)
local Toast = require(script.Parent.UI.Toast)

local Guide = { Step = "" }

type Row = { Text: string, Near: string?, Goal: Vector3?, Tab: string? }
local ROAD = Vector3.new(0, 0, 32)
local ROWS: { [string]: Row } = {
	Grab = { Text = "Walk to the <p>sleeping animal</p>!", Near = "Grab its <y>tail</y>!", Goal = ROAD },
	Pet = { Text = "Your new pet earns <y>coins</y> all the time!" },
	Egg = { Text = "Something moves in your <y>nest</y>!", Near = "Your first <y>egg</y> is about to <p>hatch</p>!" },
	Glove = { Text = "Buy stronger <y>gloves</y> in the <p>Shop</p>!", Goal = Vector3.new(Data.Hub.spots.Gloves.x, 0, Data.Hub.spots.Gloves.z), Tab = "SHOP" },
	Ride = { Text = "Go farther to catch <g>rarer pets</g>!", Near = "", Goal = ROAD, Tab = "ROAD" },
}
local RIDES, LAST, TELL, SOON = 3, 8, 6, 16
local COUNT, GAP, SPEED, FROM, SHORT, CLOSE = 9, 6, 8, 4, 6, 11
local GOLD = Util.hex("ffe03a")
local away = CFrame.new(0, -4000, 0)

local box = Kit.group("Guide", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.205, 0), 1500, 84)
local label = Kit.text(box, { Text = "", Size = 62, Rich = true })
box.Visible = false

local marks: { { Part: Part, Look: Decal } } = {}
for index = 1, COUNT do
	local part = Instance.new("Part")
	part.Name = "Way"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(4.6, 0.1, 4.6)
	part.CFrame = away
	local look = Instance.new("Decal")
	look.Face = Enum.NormalId.Top
	look.Texture = Assets.Images.Way or ""
	look.Color3 = GOLD
	look.ZIndex = 3
	look.Parent = part
	part.Parent = Workspace
	marks[index] = { Part = part, Look = look }
end

local clock, told, laid = 0, 0, false

local function pick(profile: any): string
	if profile.Runs == 0 then
		return "Grab"
	elseif profile.Runs > LAST then
		return ""
	elseif profile.Runs == 1 and told < TELL then
		return "Pet"
	end
	local left = Eggs.left()
	if left and left < SOON and not profile.Egg.First then
		return "Egg"
	end
	local cheap = math.huge
	local owned = 0
	for _, glove in Gloves.List do
		if profile.Gloves[glove.Id] then
			owned += 1
		else
			cheap = math.min(cheap, glove.Price)
		end
	end
	if owned < 2 and Store.coins() >= cheap then
		return "Glove"
	end
	return if profile.Runs < RIDES then "Ride" else ""
end

local function door(at: Vector3): Vector3?
	local mine = Pen.mine()
	if mine and Layout.inside(mine, Pen.slots(mine), at) then
		return Layout.at(mine) * Vector3.new(0, 0, -4)
	end
	return nil
end

local function clear()
	if laid then
		laid = false
		for _, mark in marks do
			Mover.put(mark.Part, away)
		end
	end
end

local function lay(from: Vector3, goal: Vector3)
	local feet = Vector3.new(from.X, from.Y - 2.8, from.Z)
	local mid = door(from)
	local route: { Vector3 } = if mid then { feet, mid, goal } else { feet, goal }
	local total = 0
	for index = 2, #route do
		total += (route[index] - route[index - 1]).Magnitude
	end
	laid = true
	for index, mark in marks do
		local along = FROM + (index - 1) * GAP + clock * SPEED % GAP
		if along > total - SHORT then
			Mover.put(mark.Part, away)
			continue
		end
		local left = along
		for corner = 2, #route do
			local a, b = route[corner - 1], route[corner]
			local long = (b - a).Magnitude
			if left <= long or corner == #route then
				local flat = (b - a) * Vector3.new(1, 0, 1)
				local at = a:Lerp(b, math.min(left / math.max(long, 0.01), 1))
				Mover.put(mark.Part, CFrame.lookAlong(at + Vector3.new(0, 0.25, 0), if flat.Magnitude > 0.01 then -flat.Unit else Vector3.zAxis))
				break
			end
			left -= long
		end
		local fade = math.min((along - FROM) / GAP, (FROM + COUNT * GAP - along) / GAP, (total - SHORT - along) / GAP, 1)
		mark.Look.Transparency = 1 - math.clamp(fade, 0, 1) * 0.9
	end
end

local function say(text: string)
	if text == "" then
		box.Visible = false
	elseif label:GetAttribute("Raw") ~= text or not box.Visible then
		label.Text = Theme.tint(text)
		box.Visible = true
		Kit.pop(box, 0.7)
	end
	label:SetAttribute("Raw", text)
end

function Guide.hide()
	say("")
	clear()
	Menu.point(nil)
	Guide.Step = ""
end

function Guide.step(at: Vector3?, dt: number)
	local profile = Store.Profile
	if not at or not profile or not Menu.free() then
		Guide.hide()
		return
	end
	clock += dt
	local step = pick(profile)
	Guide.Step = step
	if step == "Pet" then
		told += dt
	end
	local row = ROWS[step]
	if not row then
		Guide.hide()
		return
	end
	local goal = if step == "Egg" then Nest.goal() else row.Goal
	local close = goal ~= nil and ((at - goal) * Vector3.new(1, 0, 1)).Magnitude < CLOSE
	say(if Toast.up() then "" elseif close and row.Near then row.Near else row.Text)
	Menu.point(if close then nil else row.Tab)
	if goal and not close then
		lay(at, goal)
	else
		clear()
	end
end

return Guide
