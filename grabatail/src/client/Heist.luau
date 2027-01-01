--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Config = require(Shared.Config)
local Rules = require(Shared.Heist)
local Intro = require(Shared.Intro)
local Util = require(Shared.Util)
local Beast = require(script.Parent.Beast)
local Flair = require(script.Parent.Flair)
local Fx = require(script.Parent.Fx)
local Models = require(script.Parent.Models)
local Mover = require(script.Parent.Mover)
local Net = require(script.Parent.Net)
local Signs = require(script.Parent.Signs)
local Audio = require(script.Parent.Sound)
local Store = require(script.Parent.Store)
local HeistBar = require(script.Parent.UI.HeistBar)
local Invite = require(script.Parent.UI.Invite)
local Theme = require(script.Parent.UI.Theme)
local Toast = require(script.Parent.UI.Toast)

type Load = { Parts: { MeshPart }, Offsets: { CFrame } }
type Show = { Id: number, Folder: Folder, Beast: Beast.Beast, Name: string, Up: number, State: string, Nap: number, Title: TextLabel, Line: TextLabel, Lid: Part }

local Heist = { Go = nil :: ((CFrame) -> ())? }
local me = Players.LocalPlayer
local EGG = "EggGolden"
local STRIPE = { "ffffff", "a58bff" }
local LIGHT = { Sleep = "4fd63a", Stir = "ffc62a", Look = "ff4b4b" }
local away = CFrame.new(0, -4000, 0)
local show: Show?
local loads: { [Player]: Load } = {}
local sent, clock = 0, 0

local function block(parent: Instance, size: Vector3, at: CFrame, color: string): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Material = Enum.Material.Plastic
	part.TopSurface = Enum.SurfaceType.Studs
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Color = Util.hex(color)
	part.Size = size
	part.CFrame = at
	part.Parent = parent
	return part
end

local function model(name: string, scale: number, parent: Instance): Load
	local load: Load = { Parts = {}, Offsets = {} }
	for index, key in Models.Parts[name] do
		local part = Models.clone(key, scale)
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.CFrame = away
		part.Parent = parent
		load.Parts[index], load.Offsets[index] = part, Models.offset(key, scale)
	end
	return load
end

local function place(load: Load, at: CFrame)
	for index, part in load.Parts do
		Mover.put(part, at * load.Offsets[index])
	end
end

local function create(id: number): Show
	local folder = Instance.new("Folder")
	folder.Name = "Heist"
	folder.Parent = Workspace
	for index = 0, 9 do
		block(folder, Vector3.new(3, 0.3, 2), CFrame.new(-13.5 + index * 3, 0.16, Rules.Line), STRIPE[index % 2 + 1])
	end
	place(model("EggNest", 0.9, folder), CFrame.new(0, 0.05, Rules.Nest))
	for index, x in { -3.6, 0, 3.6 } do
		place(model(EGG, 0.42, folder), CFrame.new(x, 1.6 + (index % 2) * 0.3, Rules.Nest - 0.5) * CFrame.Angles(0, index, 0.1))
	end
	local lid = block(folder, Vector3.new(30, 0.2, 1), CFrame.new(0, 0.12, Rules.Line + 2), LIGHT.Sleep)
	local name = Rules.name(id)
	local beast = Beast.new(name, 1, folder)
	beast:resize(Rules.High / math.max(beast.High / beast.Scale, 0.1))
	beast:face("Sleep")
	beast.Fold = 1
	local sign = Signs.bill(Vector3.new(0, 20, Rules.Giant - 4), 20, 6, 170, folder, 26)
	Audio.at("Rumble", Vector3.new(0, 4, Rules.Giant), 160, 0.4, 1.3)
	return { Id = id, Folder = folder, Beast = beast, Name = name, Up = 0, State = "Sleep", Nap = 0, Title = Signs.line(sign, 0, 0.55, Theme.White), Line = Signs.line(sign, 0.55, 0.45, Theme.Gold), Lid = lid }
end

local function unload(player: Player)
	local load = loads[player]
	if load then
		loads[player] = nil
		for _, part in load.Parts do
			part:Destroy()
		end
	end
end

local function clean()
	local old = show
	if old then
		show = nil
		old.Beast:free()
		old.Beast.Folder.Parent = nil
		old.Folder:Destroy()
		HeistBar.show(nil, 0, false)
		Invite.set("Heist", nil)
	end
	for player in table.clone(loads) do
		unload(player)
	end
end

local function carry(folder: Folder)
	for _, player in Players:GetPlayers() do
		local head = if player:GetAttribute("HeistEgg") and player.Character then player.Character:FindFirstChild("Head") :: BasePart? else nil
		if head then
			local load = loads[player]
			if not load then
				load = model(EGG, 0.42, folder)
				loads[player] = load
				Fx.burst("Star", head.CFrame.Position + Vector3.yAxis * 2, 12, "ffe36b")
				if player == me then
					Audio.play("Grab", 1.2)
				end
			end
			place(load, CFrame.new(head.CFrame.Position + Vector3.new(0, 1.1 + math.sin(clock * 6) * 0.1, 0)))
		else
			unload(player)
		end
	end
	for player in table.clone(loads) do
		if player.Parent == nil then
			unload(player)
		end
	end
end

local function sneak(on: boolean)
	local human = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
	if me:GetAttribute("Sneak") ~= on then
		me:SetAttribute("Sneak", on)
	end
	local from, to = if on then Config.Walk else Config.Sneak, if on then Config.Sneak else Config.Walk
	if human and human.WalkSpeed == from then
		human.WalkSpeed = to
	end
end

local function body(): BasePart?
	return me.Character and me.Character.PrimaryPart
end

local function won(): number
	return (me:GetAttribute("HeistWon") or 0) :: any
end

function Heist.near(): boolean
	local part = body()
	return show ~= nil and part ~= nil and Intro.on(Store.Profile, "Shop") and not me:GetAttribute("HeistEgg") and won() < Rules.Most and Rules.near(part.CFrame.Position)
end

function Heist.grab()
	if show and os.clock() - sent > 0.4 then
		sent = os.clock()
		Net.send("HeistGrab", show.Id)
	end
end

local function mood(item: Show, state: string)
	if item.State == state then
		return
	end
	item.State = state
	item.Beast:face(if state == "Look" then "Wake" else "Sleep")
	item.Lid.Color = Util.hex(LIGHT[state])
	local part = body()
	local close = part ~= nil and Rules.inside(part.CFrame.Position)
	if state == "Look" then
		Fx.burst("Star", item.Beast.Head.Position + Vector3.new(0, 3, 0), 6, "ffffff")
		if close then
			Audio.play("Warn", 1, 0.6)
		end
	elseif state == "Stir" and close then
		Audio.play("Grunt", 0.9, 0.5)
	end
end

local function invite(item: Show)
	local part = body()
	local left = Rules.Most - won()
	if left <= 0 or not part or Rules.inside(part.CFrame.Position) or part.Anchored or not Intro.on(Store.Profile, "Shop") then
		Invite.set("Heist", nil)
		return
	end
	Invite.set("Heist", {
		Key = tostring(item.Id), Icon = "EvGiantNap", Title = "Sleeping Giant", Line = left .. " eggs left for you", Color = "a58bff", Text = "Go", Paint = "Lime",
		Press = function()
			if Heist.Go then
				Heist.Go(Rules.home(me.UserId))
			end
		end,
	})
end

function Heist.step(dt: number)
	local id = Workspace:GetAttribute("HeistId") :: any
	if show and show.Id ~= id then
		clean()
	end
	if not show and type(id) == "number" then
		show = create(id)
	end
	local item = show
	if not item then
		if me:GetAttribute("Sneak") then
			sneak(false)
		end
		return
	end
	clock += dt
	local from = (Workspace:GetAttribute("HeistFrom") or 0) :: any
	local state = Rules.at(item.Id, Workspace:GetServerTimeNow() - from)
	mood(item, state)
	item.Up = Util.toward(item.Up, 1, dt / 1.2)
	local rise = 1 - (1 - item.Up) ^ 3
	local shake = if state == "Stir" then math.sin(clock * 34) * 0.18 else 0
	item.Beast:pose(CFrame.lookAlong(Vector3.new(shake, (rise - 1) * 18, Rules.Giant), Vector3.new(0, 0, -1)), 0, 0, 0, dt)
	item.Nap -= dt
	if state == "Sleep" and item.Nap <= 0 then
		item.Nap = 0.9
		Fx.burst("Sleep", item.Beast.Head.Position + Vector3.new(0, 4, 0), 2)
	end
	item.Title.Text = if state == "Look" then "Freeze!" elseif state == "Stir" then "Careful..." else "Sleeping " .. Animals.ByName[item.Name].Show
	item.Title.TextColor3 = Util.hex(LIGHT[state])
	carry(item.Folder)
	invite(item)
	local part = body()
	local inside = part ~= nil and not part.Anchored and won() < Rules.Most and Intro.on(Store.Profile, "Shop") and part.CFrame.Position.Z > Rules.Line - 12 and math.abs(part.CFrame.Position.X) < Rules.Half + 4 and part.CFrame.Position.Z < Rules.Giant + 12
	sneak(inside)
	item.Title.Visible, item.Line.Visible = not inside, not inside
	item.Line.Text = "Sneak in, grab an egg"
	HeistBar.show(if inside then state else nil, won(), me:GetAttribute("HeistEgg") == true)
end

function Heist.start()
	Net.on("HeistSeen", function()
		local part = body()
		if part then
			Fx.burst("Dust", part.CFrame.Position, 12, "ffffff")
		end
		Audio.play("Bonk", 1.1, 0.7)
		Toast.say("It saw you! Try again", true)
	end)
	Net.on("HeistWin", function(count: number, text: string)
		local part = body()
		if part then
			Fx.burst("Confetti", part.CFrame.Position + Vector3.yAxis * 4, 30)
			Flair.wave(CFrame.new(part.CFrame.Position - Vector3.yAxis * 2.7), "ffe36b", 18)
		end
		Audio.play(if count == Rules.Most then "New" else "Coins", 1, 0.8)
		Toast.say("Egg " .. count .. " of " .. Rules.Most .. ": " .. text)
	end)
end

return Heist
