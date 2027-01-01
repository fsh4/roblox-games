--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Config = require(Shared.Config)
local Data = require(Shared.Data.World) :: any
local Gloves = require(Shared.Gloves)
local Intro = require(Shared.Intro)
local Layout = require(Shared.Pens)
local Gym = require(script.Parent.Gym)
local Input = require(script.Parent.Input)
local Nest = require(script.Parent.Nest)
local Pen = require(script.Parent.Pen)
local Store = require(script.Parent.Store)
local Album = require(script.Parent.UI.Album)
local Eggs = require(script.Parent.UI.Eggs)
local GymBar = require(script.Parent.UI.GymBar)
local Menu = require(script.Parent.UI.Menu)
local Modal = require(script.Parent.UI.Modal)
local Pets = require(script.Parent.UI.Pets)
local Pointer = require(script.Parent.UI.Pointer)
local Raise = require(script.Parent.UI.Raise)
local Rebirth = require(script.Parent.UI.Rebirth)

export type Say = { Text: string, Goal: Vector3?, Point: Pointer.Aim? }
export type Lesson = { Key: string, Long: number, Won: ((any) -> boolean)?, Big: boolean?, Due: (any) -> boolean, Aim: (any, Vector3) -> Say, Panel: ((any, Frame) -> Pointer.Aim?)? }

local Lessons = { Reps = 5 }
local ROAD = Vector3.new(0, 0, 32)
local CLOSE, FAR = 11, 46
local RIDES, FRESH, LATE, SOON, TWO = 5, 16, 60, 16, 2

local GATES: { [string]: string } = { Glove = "Shop", Album = "Book" }

local function place(name: string): Vector3
	local spot = Data.Hub.spots[name]
	return Vector3.new(spot.x, 0, spot.z)
end
local SHOP, SELL = place("Gloves"), place("Trade")

local function gap(at: Vector3, goal: Vector3): number
	return ((at - goal) * Vector3.new(1, 0, 1)).Magnitude
end

local function item(name: string): Pointer.Aim?
	local found = Menu.find(name)
	return if found then { Item = found } else nil
end

local function button(root: Instance, name: string): GuiObject?
	for _, child in root:GetDescendants() do
		if child.Name == name and child:IsA("GuiButton") and child.Visible then
			return child
		end
	end
	return nil
end

local function press(root: Instance, name: string): Pointer.Aim?
	local found = button(root, name)
	return if found then { Item = found, Dim = true } else nil
end

local function toward(at: Vector3, goal: Vector3, tab: string, far: string, near: string): Say
	if Menu.asks() ~= "" and gap(at, goal) < CLOSE then
		return { Text = near, Point = item("Ask") }
	end
	return { Text = far, Goal = goal, Point = if gap(at, goal) > FAR then item(tab) else nil }
end

local function wanted(profile: any): (Gloves.Glove?, number)
	local owned = 0
	for _ in profile.Gloves do
		owned += 1
	end
	local pick = Gloves.next(profile.Gloves)
	return if pick and Store.coins() >= pick.Price then pick else nil, owned
end

local function new(profile: any, key: string): boolean
	return profile.Learn[key] ~= true and Intro.on(profile, GATES[key] or key) and profile.Runs <= FRESH
end

local list: { Lesson } = {
	{
		Key = "Grab",
		Long = math.huge,
		Due = function(profile: any): boolean
			return profile.Runs == 0
		end,
		Aim = function(_: any, at: Vector3): Say
			if string.find(Menu.asks(), "Grab", 1, true) then
				return { Text = "Grab its <y>tail</y>!", Point = item("Ask") }
			end
			return { Text = "Walk to the <p>sleeping animal</p>!", Goal = ROAD }
		end,
	},
	{
		Key = "Pet",
		Long = 6,
		Due = function(profile: any): boolean
			return profile.Runs == 1 and profile.Income > 0
		end,
		Aim = function(profile: any): Say
			local pet = profile.Pets[#profile.Pets]
			return { Text = "Your <p>" .. (if pet then Animals.ByName[pet.Name].Show else "pet") .. "</p> lives in your pen and earns <y>coins</y>!" .. (if Input.Kind == "Pad" then "" else " Pet it!") }
		end,
	},
	{
		Key = "Rebirth",
		Long = 18,
		Won = function(profile: any): boolean
			return profile.Rebirths > 0
		end,
		Due = function(profile: any): boolean
			return profile.Learn.Rebirth ~= true and profile.Runs <= LATE and not Gym.On and profile.Rebirths == 0 and Rebirth.Ready and Menu.find("Rebirth") ~= nil and (Menu.find("Rebirth") :: GuiObject).Visible
		end,
		Aim = function(): Say
			return { Text = "<y>Rebirth</y>! Get <g>more coins</g> and an <p>egg nest</p>", Point = item("Rebirth") }
		end,
	},
	{
		Key = "Egg",
		Long = 40,
		Due = function(profile: any): boolean
			local left = Eggs.left()
			return Intro.on(profile, "Nest") and not Gym.On and not Raise.up() and left ~= nil and left < SOON and not profile.Egg.First and Nest.goal() ~= nil
		end,
		Aim = function(_: any, at: Vector3): Say
			local goal = Nest.goal() :: Vector3
			if gap(at, goal) < CLOSE then
				return { Text = "Your first <y>egg</y>! A <p>new pet</p> is inside", Point = if Eggs.due() then item("Ask") else nil }
			end
			return { Text = "A <y>nest</y> with an <p>egg</p> is in your pen!", Goal = goal, Point = if gap(at, goal) > FAR then item("PEN") else nil }
		end,
	},
	{
		Key = "Glove",
		Big = true,
		Long = 45,
		Won = function(profile: any): boolean
			local _, owned = wanted(profile)
			return owned > 1
		end,
		Due = function(profile: any): boolean
			local pick, owned = wanted(profile)
			return new(profile, "Glove") and profile.Runs >= TWO and pick ~= nil and owned < 2
		end,
		Aim = function(_: any, at: Vector3): Say
			return toward(at, SHOP, "SHOP", "Buy stronger <y>gloves</y> in the <p>Shop</p>!", "Open the <p>Shop</p>!")
		end,
		Panel = function(profile: any, root: Frame): Pointer.Aim?
			local pick = wanted(profile)
			local card = if root.Name == "Shop" and pick then root:FindFirstChild(pick.Id, true) else nil
			return if card then press(card, "Button") else nil
		end,
	},
	{
		Key = "Grip",
		Long = 4,
		Due = function(profile: any): boolean
			return profile.Runs == TWO and new(profile, "Train") and not Gym.On
		end,
		Aim = function(): Say
			local point = item("Power")
			if point then
				point.Side = true
			end
			return { Text = "More <p>Grip</p> = <g>longer rides</g>", Point = point }
		end,
	},
	{
		Key = "Train",
		Big = true,
		Long = 30,
		Won = function(_: any): boolean
			return Gym.On and Gym.Reps >= Lessons.Reps
		end,
		Due = function(profile: any): boolean
			return new(profile, "Train") and Pen.mine() ~= nil
		end,
		Aim = function(_: any, at: Vector3): Say
			if Gym.On then
				return { Text = "Tap <y>Pull</y>! You hold on <g>longer</g>  <y>" .. math.min(Gym.Reps, Lessons.Reps) .. "/" .. Lessons.Reps .. "</y>", Point = item("Ask") }
			end
			local goal = Layout.gym(Pen.mine() :: number).Position
			return toward(at, goal, "PEN", "<y>Train</y> your grip next to your pen!", "<y>Train</y> your grip here!")
		end,
	},
	{
		Key = "Bar",
		Long = 14,
		Won = function(profile: any): boolean
			return Gym.On and profile.Bar > 1
		end,
		Due = function(profile: any): boolean
			local price = Config.Train.Price[2]
			return new(profile, "Bar") and Gym.On and profile.Bar == 1 and Store.coins() >= price
		end,
		Aim = function(): Say
			return { Text = "Buy a <y>better bar</y>! Every pull counts <g>double</g>", Point = { Item = GymBar.Offer } }
		end,
	},
	{
		Key = "Pen",
		Big = true,
		Long = 30,
		Won = function(profile: any): boolean
			return profile.Slots > Config.Pen.First
		end,
		Due = function(profile: any): boolean
			local price = Layout.price(profile.Slots)
			return new(profile, "Pen") and not Gym.On and Pen.mine() ~= nil and profile.Slots == Config.Pen.First and price ~= nil and Store.coins() >= price
		end,
		Aim = function(_: any, at: Vector3): Say
			local goal = Layout.sign(Pen.mine() :: number)
			local spot = Pen.sign()
			if gap(at, goal) < CLOSE * 1.6 and spot then
				return { Text = "Make room for <g>more pets</g>!", Point = { World = spot } }
			end
			return { Text = "Make your <y>pen</y> bigger!", Goal = goal, Point = if gap(at, goal) > FAR then item("PEN") else nil }
		end,
	},
	{
		Key = "Album",
		Big = true,
		Long = 18,
		Won = function(profile: any): boolean
			return next(profile.Album) ~= nil
		end,
		Due = function(profile: any): boolean
			return new(profile, "Album") and not Gym.On and Album.Ready and next(profile.Album) == nil
		end,
		Aim = function(): Say
			return { Text = "New animals fill your <p>Index</p>. Claim the gift!", Point = item("Index") }
		end,
		Panel = function(_: any, root: Frame): Pointer.Aim?
			return if root.Name == "Index" then press(root, "Claim") else nil
		end,
	},
	{
		Key = "Sell",
		Big = true,
		Long = 22,
		Won = function(_: any): boolean
			return Pets.spare() == 0
		end,
		Due = function(profile: any): boolean
			return new(profile, "Sell") and not Gym.On and Pets.spare() > 0
		end,
		Aim = function(_: any, at: Vector3): Say
			return toward(at, SELL, "SELL", "Sell your <p>weak pets</p> for <y>coins</y>!", "Sell your <p>weak pets</p>!")
		end,
		Panel = function(_: any, root: Frame): Pointer.Aim?
			if root.Name ~= "Pets" then
				return nil
			end
			local side = root:FindFirstChild("Side", true)
			return (if side then press(side, "Sell") else nil) or press(root, "Weak")
		end,
	},
	{
		Key = "Ride",
		Long = 60,
		Due = function(profile: any): boolean
			return profile.Runs > 0 and profile.Runs < RIDES and not Gym.On
		end,
		Aim = function(_: any, at: Vector3): Say
			if string.find(Menu.asks(), "Grab", 1, true) then
				return { Text = "Ride again! Farther away live <g>rarer pets</g>", Point = item("Ask") }
			end
			return { Text = "Ride again! Farther away live <g>rarer pets</g>", Goal = ROAD, Point = if gap(at, ROAD) > FAR then item("ROAD") else nil }
		end,
	},
}
Lessons.List = list

function Lessons.shut(): Pointer.Aim?
	local open = Modal.Current
	return if open then press(open.Root, "Close") else nil
end

return Lessons
