--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Pens)
local Util = require(Shared.Util)
local Assets = require(script.Parent.Assets)
local Gym = require(script.Parent.Gym)
local Lessons = require(script.Parent.Lessons)
local Mover = require(script.Parent.Mover)
local Net = require(script.Parent.Net)
local Pen = require(script.Parent.Pen)
local Audio = require(script.Parent.Sound)
local Store = require(script.Parent.Store)
local Banner = require(script.Parent.UI.Banner)
local Kit = require(script.Parent.UI.Kit)
local Menu = require(script.Parent.UI.Menu)
local Modal = require(script.Parent.UI.Modal)
local Pointer = require(script.Parent.UI.Pointer)
local Raise = require(script.Parent.UI.Raise)
local Theme = require(script.Parent.UI.Theme)
local Toast = require(script.Parent.UI.Toast)

local Guide = { Step = "" }

local PRAISE, REST, ANEW = 1.3, 0.35, 9
local WORDS: { [string]: string } = { Glove = "Strong gloves!", Train = "You got stronger! Walk away to stop", Bar = "Double pulls!", Pen = "More room!", Sell = "Nice trade!", Album = "Gift claimed!" }
local COUNT, GAP, SPEED, FROM, SHORT = 9, 6, 8, 4, 6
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

local clock, laid = 0, false
local spent: { [string]: number } = {}
local runs = -1
local now: Lessons.Lesson? = nil
local cheer, calm, shutting = 0, 0, 0
local asked: { [string]: number } = {}
local taught = false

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

local function height(): UDim2
	if Gym.On then
		return UDim2.new(0.5, 0, 1, -50 - 222 * Kit.size("Hud"))
	end
	local low = if Banner.Under then 156 elseif Kit.Phone and Pointer.high() then 84 else 0
	return UDim2.new(0.5, 0, 0.205, low * Kit.size("Hud"))
end

local function say(text: string)
	box.Position = height()
	if text == "" then
		box.Visible = false
	elseif label:GetAttribute("Raw") ~= text or not box.Visible then
		label.Text = Theme.tint(text)
		if not box.Visible then
			Kit.pop(box, 0.7)
		end
		box.Visible = true
	end
	label:SetAttribute("Raw", text)
end

function Guide.hide()
	say("")
	clear()
	Pointer.set(nil)
	Guide.Step = ""
end

local function due(lesson: Lessons.Lesson, profile: any): boolean
	return not (lesson.Big and taught) and (spent[lesson.Key] or 0) < lesson.Long and lesson.Due(profile)
end

local function finish(lesson: Lessons.Lesson, profile: any)
	if lesson.Won and profile.Learn[lesson.Key] ~= true and os.clock() - (asked[lesson.Key] or -99) > 2 then
		asked[lesson.Key] = os.clock()
		Net.send("Learn", lesson.Key)
	end
end

local function won(lesson: Lessons.Lesson)
	local word = WORDS[lesson.Key]
	calm = REST
	taught = taught or lesson.Big == true
	if not word then
		return
	end
	cheer = if lesson.Key == "Train" then PRAISE * 2.2 else PRAISE
	clear()
	Pointer.set(nil)
	say("<g>" .. word .. "</g>")
	Kit.pop(box, 1.3, 0.35)
	Audio.play("Quest", 1.1, 0.55)
	if lesson.Key == "Glove" then
		shutting = ANEW
	end
end

local function pick(profile: any): Lessons.Lesson?
	for _, lesson in Lessons.List do
		if due(lesson, profile) then
			return lesson
		end
	end
	return nil
end

function Guide.step(at: Vector3?, dt: number)
	local profile = Store.Profile
	local open = Modal.Current
	if not at or not profile or not profile.Learn or Raise.up() or (not open and not Menu.free()) then
		Guide.hide()
		return
	end
	clock += dt
	shutting = math.max(0, shutting - dt)
	if profile.Runs ~= runs then
		runs = profile.Runs
		spent = { Pet = spent.Pet or 0 }
		taught = false
	end
	local last = now
	if last and last.Won and last.Won(profile) then
		now = nil
		finish(last, profile)
		won(last)
	end
	if open then
		say("")
		clear()
		local lesson = if now and due(now, profile) then now else pick(profile)
		local aim = if lesson and lesson.Panel then lesson.Panel(profile, open.Root) else nil
		if aim then
			now = lesson
		elseif shutting > 0 then
			aim = Lessons.shut()
		end
		Pointer.set(aim, if aim and aim.Item then "Panel" .. (aim.Item :: GuiObject).Name else "")
		return
	end
	shutting = 0
	if cheer > 0 then
		cheer -= dt
		return
	end
	calm -= dt
	if calm > 0 then
		say("")
		return
	end
	local lesson = pick(profile)
	now = lesson
	if not lesson then
		Guide.hide()
		return
	end
	Guide.Step = lesson.Key
	spent[lesson.Key] = (spent[lesson.Key] or 0) + dt
	local row = lesson.Aim(profile, at)
	say(if Toast.up() then "" else row.Text)
	local point = row.Point
	Pointer.set(point, lesson.Key .. (if point and point.Item then (point.Item :: GuiObject).Name else "World"))
	if row.Goal then
		lay(at, row.Goal)
	else
		clear()
	end
end

return Guide
