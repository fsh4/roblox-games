--!strict
local Animals = require(script.Parent.Animals)
local Buck = require(script.Parent.Buck)
local Cart = require(script.Parent.Cart)
local Catch = require(script.Parent.Catch)
local Config = require(script.Parent.Config)
local Conga = require(script.Parent.Conga)
local Curio = require(script.Parent.Curio)
local Gloves = require(script.Parent.Gloves)
local Grip = require(script.Parent.Grip)
local Herd = require(script.Parent.Herd)
local Rigs = require(script.Parent.Data.AnimalRigs) :: { [string]: any }
local Rift = require(script.Parent.Rift)
local Road = require(script.Parent.Road)
local Stampede = require(script.Parent.Stampede)
local Story = require(script.Parent.Story)
local Swing = require(script.Parent.Swing)
local Thief = require(script.Parent.Thief)
local Tricks = require(script.Parent.Tricks)
local Util = require(script.Parent.Util)
local Worlds = require(script.Parent.Worlds)

local EASY = Worlds.List[2].From

export type Mount = {
	K: number,
	Name: string,
	Variant: number,
	Info: Animals.Info,
	S: number,
	U: number,
	V: number,
	VU: number,
	Y: number,
	Age: number,
	Mad: boolean,
	Warned: boolean,
	Close: number,
	Lane: number,
	Beat: number,
	Rear: number,
	Front: number,
	Tall: number,
	Hop: number,
	World: number,
	Hold: number,
	Size: number,
	Scale: number,
	Goal: number,
	Step: number,
	Tame: boolean?,
	Free: boolean?,
	Rescue: boolean?,
	Wait: number?,
	Weave: boolean?,
	Chase: boolean?,
	Nap: number?,
	Doze: boolean?,
	Called: boolean?,
	Tiny: number?,
	Line: boolean?,
}

export type Options = { Big: boolean?,
	Road: Road.Road,
	Seed: number,
	Start: number,
	Name: string,
	Variant: number,
	Max: number,
	Glove: string,
	Luck: Herd.Luck,
	Tails: { [string]: number },
	Count: Catch.Count?,
	Gate: number?,
}

local Sim = {}
Sim.__index = Sim

local SHOVE = 62
local WAKE, BOLT = 0.5, 0.95
local HANG = 6.6
local ROAR, TINY, PREY = 170, 7, 3
local RAMP, RISE = 58, 13

local function fit(mount: Mount, scale: number)
	local rig = Rigs[mount.Name]
	local body = rig.parts.Body
	mount.Scale = scale
	mount.Rear = rig.marks.TailPivot.Z * scale
	mount.Front = body.size.Z / 2 * scale + 2
	mount.Tall = (body.pivot.Y + body.centre.Y + body.size.Y / 2) * scale
end

function Sim.mount(k: number, name: string, variant: number, s: number, u: number, world: number): Mount
	local info = Animals.ByName[name]
	local mount: Mount = {
		K = k, Name = name, Variant = variant, Info = info, S = s, U = u, V = 0, VU = 0, Y = 0, Age = 0, Mad = false, Warned = false, Close = 12, Lane = u, Beat = k * 1.7,
		Rear = 0, Front = 0, Tall = 0, Hop = 0, World = world, Hold = Cart.hold(name, variant), Size = 1, Scale = 1, Goal = 1, Step = 0,
	}
	fit(mount, 1)
	return mount
end

function Sim.new(o: Options)
	local mount = Sim.mount(0, o.Name, o.Variant, o.Start, 0, Worlds.at(o.Start))
	local self = setmetatable({
		Road = o.Road,
		Seed = o.Seed,
		Luck = o.Luck,
		Tails = table.clone(o.Tails),
		Glove = Gloves.ByName[o.Glove],
		Start = o.Start,
		Max = o.Max,
		Grip = o.Max,
		Phase = "Aim",
		T = 0,
		Clock = 0,
		Mount = mount :: Mount?,
		Last = mount,
		S = o.Start - mount.Rear - HANG,
		U = 0,
		VS = 0,
		VU = 0,
		Carry = 0,
		Y = 0,
		VY = 0,
		Due = nil :: Mount?,
		Sure = false,
		Rope = HANG,
		Herd = {} :: { Mount },
		K = 0,
		Final = nil :: Mount?,
		LastLane = 0,
		Flow = mount.Info.Speed * Config.Pace.All,
		Combo = 0,
		Coins = 0,
		Count = 0,
		Leaps = 0,
		Perfects = 0,
		New = 0,
		Hitch = {} :: { number },
		Longest = 0,
		Taken = {} :: { [number]: boolean },
		Ramp = nil :: number?,
		Top = o.Start,
		World = Worlds.at(o.Start),
		Cool = 0,
		CoolMax = 1,
		Safe = false,
		Count0 = (o.Count or { Metres = 0, Perfects = 0, Glove = Gloves.ByName[o.Glove].Luck, Friends = 0, Pass = false, Stampede = false, Fell = false }) :: Catch.Count,
		Events = {} :: { any },
		LeapT = 0,
		LeapV = 0,
		LeapY = 0,
		LeapHigh = 0,
		LeapSpan = 1,
		Sweet = false,
		Tired = 0,
		Lock = nil :: Mount?,
		Ring = o.Start,
		Rescuer = nil :: Mount?,
		Pull = 0,
		Swing = -1,
		Held = 0,
		Level = 1,
		Boost = 0,
		BoostMax = 1,
		Power = 0,
		Chances = 0,
		Misses = 0,
		Bonks = 0,
		Saves = 0,
		Cart = {} :: { Cart.Cargo },
		Pack = {} :: { Cart.Cargo },
		Big = (o.Big == true) :: boolean,
		Room = Cart.room(o.Big),
		Rush = false,
		Magnet = 0,
		Purse = 0,
		Balloon = 0,
		Helmet = false,
		Nears = 0,
		Close = {} :: { [number]: boolean },
		Trick = nil :: Tricks.Trick?,
		Buck = 0,
		BuckT = 0,
		BuckHold = 0,
		BuckWait = Buck.at(Worlds.at(o.Start)).First,
		Bucks = 0,
		Thrown = 0,
		Dust = 0,
		Fall = false,
		Rise = false,
		Risen = false,
		Extra = 1,
		Cubed = 0,
		Looted = 0,
		Dice = Random.new(o.Seed * 13 + 5),
		Thief = nil :: Thief.Thief?,
		ThiefAt = 0,
		Drops = {} :: { Thief.Drop },
		Gate = o.Gate,
		Lit = 0,
		Shoved = false,
		RoarAt = 0,
		Roars = 0,
		Called = 0,
		Conga = Stampede.conga(o.Luck.Wild),
		Line = 0,
		LineK = -1,
		Page = Story.passed(o.Start),
		Read = 0,
		Danced = false,
	}, Sim)
	self.ThiefAt = Thief.next(self.Dice, o.Start, true)
	self:fill()
	return self
end

export type Nap = { Id: number, K: number, World: number, Name: string, Variant: number, S: number, U: number, Till: number }
export type Sim = typeof(Sim.new({} :: any))

function Sim.emit(self: Sim, kind: string, a: any?, b: any?, c: any?)
	table.insert(self.Events, { kind, a, b, c })
end

local usual: { number } = {}
for index, world in Worlds.List do
	local sum, count = 0, 0
	for _, info in Animals.List do
		if info.World == world.Name then
			sum += info.Speed
			count += 1
		end
	end
	usual[index] = sum / count
end

function Sim.far(self: Sim): number
	return math.clamp((self.S - self.Start) / Config.Pace.Ramp, 0, 1)
end

function Sim.top(self: Sim, info: Animals.Info): number
	local mean = usual[self.World]
	return Config.Pace.All * (mean + (info.Speed - mean) * Config.Pace.Kind) * (1 + Config.Pace.Fast * self:far()) * (1 + Config.Power.Fast * self:strong())
end

function Sim.strong(self: Sim): number
	return Grip.fast(self.Max, self.S)
end

function Sim.need(self: Sim, mount: Mount): number
	return Grip.need(mount.S, mount.Name)
end

function Sim.open(self: Sim, key: string): boolean
	local shut = self.Luck.Shut
	return shut == nil or not shut[key]
end

local function whim(self: Sim, mount: Mount)
	if self.Luck.First or mount.K < 5 then
		return
	end
	local roll = Random.new(self.Seed * 7 + mount.K * 97):NextNumber()
	local rare = mount.Info.Rarity >= 4 or mount.Variant > 1
	mount.Doze = if Herd.dozes(mount.K, self.Luck) then true else nil
	if mount.Doze or roll < (if rare then Config.Wild.Rare elseif mount.Info.Rarity == 3 then Config.Wild.Some else 0) then
		mount.Wait = 0
		mount.V = 0
		mount.U = if mount.Lane > 0 then Config.Half + 1.5 else -Config.Half - 1.5
		mount.Lane = if mount.Lane > 0 then 13 else -13
	elseif rare and roll < Config.Wild.Weave then
		mount.Weave = true
	end
end

local function chaser(self: Sim)
	local side = if self.U > 0 then -1 else 1
	local home = Worlds.at(self.S)
	local name, variant = Herd.pick(self.Seed, self.K, home, self.Luck)
	local mount = Sim.mount(self.K, name, variant, self.S - 66, side * 12, home)
	mount.V = self.Flow + 20
	mount.Close = -17
	mount.Chase = true
	table.insert(self.Herd, mount)
	self:emit("Chase", mount)
end

function Sim.still(self: Sim): boolean
	return self.Phase == "Aim" or self.Phase == "Wake"
end

function Sim.party(self: Sim, s: number): boolean
	return self.Conga and not Worlds.List[Worlds.at(s)].Own
end

function Sim.fill(self: Sim)
	while true do
		local final = self.Final
		local line = final ~= nil and self.K >= Conga.From - 1 and self:party(final.S)
		local rng = Random.new(self.Seed + (self.K + 1) * 71)
		local edge = if line then (final :: Mount).S + Conga.Step elseif final then final.S + (if self.K < 3 then 38 else rng:NextNumber(Config.Herd.Near, Config.Herd.Far) * (1 + Config.Pace.Gap * self:far())) else self.Start + 38
		if edge > self.S + Config.Herd.Sight or (self.Gate and math.max(edge, self.S + Config.Herd.Sight - 90) > self.Gate - 45) then
			break
		end
		if edge < self.S + Config.Herd.Sight - 90 and not self:still() then
			edge = self.S + Config.Herd.Sight - rng:NextNumber(0, 20)
		end
		self.K += 1
		if self.K % Config.Wild.Chase == 0 and self.Phase == "Drag" and not line and not self.Thief and self:open("Chase") then
			chaser(self)
			self.K += 1
		end
		local lane = rng:NextNumber(-Config.Herd.Lane, Config.Herd.Lane)
		if math.abs(lane - self.LastLane) < 6 then
			lane = if self.LastLane > 0 then self.LastLane - 10 else self.LastLane + 10
		end
		if self.K == 1 and self.Luck.First then
			lane = 0
		end
		self.LastLane = lane
		local home = Worlds.at(edge)
		local name, variant = Herd.pick(self.Seed, self.K, home, self.Luck)
		local mount = Sim.mount(self.K, name, variant, edge, lane, home)
		mount.Close = rng:NextNumber(Config.Herd.Slow, Config.Herd.Fast)
		mount.V = if self:still() then 0 else self.Flow - mount.Close
		if line then
			mount.Line, mount.Close, mount.Lane = true, Conga.Close, Conga.lane(edge)
			mount.U = mount.Lane
		else
			whim(self, mount)
		end
		self.Final = mount
		table.insert(self.Herd, mount)
	end
end

function Sim.multiplier(self: Sim): number
	return math.min(1 + self.Combo * Config.Combo.Step, Config.Combo.Max)
end

function Sim.pay(self: Sim, amount: number, why: string)
	local gain = amount * self:multiplier() * (1 + 0.1 * #self.Hitch) * Worlds.List[self.World].Coin
	if self.Purse > 0 then
		gain *= Config.Powers.Double
	elseif self.Rush then
		gain *= Config.Rush.Coins
	end
	gain *= self.Extra
	if why == "Coin" and Stampede.coins(self.Luck.Wild) then
		gain *= 3
	end
	self.Coins += gain
	self:emit("Coins", gain, why)
end

function Sim.heal(self: Sim, part: number)
	self.Grip = math.min(self.Max, self.Grip + self.Max * part)
end

function Sim.swap(self: Sim, part: number, most: number, chance: number): boolean
	if self.Luck.First then
		self:heal(part)
		return false
	end
	local gone = self.Max - self.Grip
	if gone > self.Max * Config.Swap.Mercy and chance > 0 and self.Dice:NextNumber() < chance then
		self.Grip = self.Max
		return true
	end
	self.Grip += math.min(self.Max * part, gone * most)
	return false
end

function Sim.tame(self: Sim, mount: Mount, sure: boolean?)
	mount.Tame = true
	local cargo = Cart.cargo(mount.K, mount.Name, mount.Variant, mount.World, mount.Size)
	table.insert(self.Cart, cargo)
	cargo.Sure = if mount.Nap or sure then true else nil
	local lost = Cart.stow(self.Cart, self.Room)
	self:emit("Tame", mount, cargo, lost)
end

function Sim.nap(self: Sim, nap: Nap): Mount?
	if not self:open("Nap") or nap.S < self.S + 60 or self.Phase == "Over" then
		return nil
	end
	local mount = Sim.mount(nap.K, nap.Name, nap.Variant, nap.S, nap.U, nap.World)
	mount.Wait = 0
	mount.Nap = nap.Id
	mount.Close = -2
	table.insert(self.Herd, mount)
	return mount
end

function Sim.call(self: Sim, k: number, name: string, variant: number): Mount?
	if self.Phase == "Over" or self:still() then
		return nil
	end
	local side = if self.U > 0 then -1 else 1
	local mount = Sim.mount(k, name, variant, self.S + ROAR, side * 9, self.World)
	mount.V = self.Flow
	mount.Close = Config.Herd.Slow * 0.8
	mount.Called = true
	self.Called += 1
	table.insert(self.Herd, mount)
	self:emit("Called", mount)
	return mount
end

local function roar(self: Sim, mount: Mount, every: number, dt: number)
	self.RoarAt -= dt
	if self.RoarAt > 0 then
		return
	end
	self.RoarAt = every
	self.Roars += 1
	local hit = {}
	for _, other in self.Herd do
		local gap = other.S - mount.S
		if #hit < 3 and gap > 0 and gap < ROAR and not other.Free and not other.Called and not other.Nap and not other.Rescue then
			other.Tiny = TINY
			other.Wait = nil
			table.insert(hit, other)
		end
	end
	self:heal(0.06 * Grip.might(self.Max, self:need(mount)))
	self:emit("Roar", mount, hit)
end

function Sim.shut(self: Sim)
	local mount = self.Mount
	if mount and not mount.Tame then
		self:tame(mount)
	end
	self.Phase = "Over"
	self.T = 0
	self.Safe = true
	self.Shoved = true
	if mount then
		mount.S = math.min(mount.S, (self.Gate :: number) - mount.Front - 2)
		mount.V = -SHOVE
	end
	self:emit("Shut", mount)
end

function Sim.wake(self: Sim, id: number): Mount?
	for index, mount in self.Herd do
		if mount.Nap == id then
			table.remove(self.Herd, index)
			self:emit("Gone", mount)
			return mount
		end
	end
	return nil
end

local function learn(self: Sim, mount: Mount)
	local kind = Config.Kinds[mount.Info.Kind]
	local trick = if mount.Info.Trick and self:open("Trick") then Tricks[mount.Info.Trick] else nil
	self.Trick = trick
	self.RoarAt = 1.6
	self.Extra = kind.Coins * (if trick then trick.Coins or 1 else 1)
	self.Buck, self.BuckHold, self.BuckWait, self.Dust = 0, 0, math.max(self.BuckWait, Buck.Rest), 0
	if not trick then
		return
	end
	if trick.Fall then
		self.Fall = true
	end
	if trick.Rise and not self.Risen then
		self.Rise = true
	end
	if trick.Power then
		self:power(trick.Power)
	end
	if trick.Rush and self.Boost <= 0 then
		self.Power, self.BoostMax = trick.Rush, 2.6
		self.Boost = self.BoostMax
	end
end

local function buck(self: Sim, mount: Mount, dt: number, steer: number)
	if not self:open("Buck") or self:party(mount.S) then
		return
	end
	local rule = Buck.at(self.World)
	if mount.Info.Rarity < rule.From and not mount.Mad then
		return
	end
	if self.Buck == 0 then
		self.BuckWait -= dt * Buck.pace(mount.Mad)
		if self.Thief or self.T < 1.4 then
			self.BuckWait = math.max(self.BuckWait, 1)
		end
		if self.BuckWait <= 0 and self.Boost <= 0 then
			local side = Buck.side(self.Road, mount.S, mount.U, mount.V, self.Clock)
			if side then
				self.Buck, self.BuckT, self.BuckHold = side, rule.Time, 0
				self.Bucks += 1
				self:emit("Buck", mount, side, rule.Time)
			end
		end
		return
	end
	self.BuckT -= dt
	if steer * self.Buck > 0.3 then
		self.BuckHold += dt
	end
	if self.BuckHold >= Buck.Need then
		self.Buck, self.BuckWait = 0, rule.Every
		self:heal(Buck.Win * Grip.might(self.Max, self:need(mount)))
		self:pay(6, "Buck")
		self:emit("Rode", mount)
	elseif self.BuckT <= 0 then
		self.Buck, self.BuckWait = 0, rule.Every
		self.Grip = math.max(self.Max * 0.02, self.Grip * (1 - rule.Lose))
		self.VY = 18
		self.Thrown += 1
		self:emit("Thrown", mount, rule.Lose)
	end
end

function Sim.push(self: Sim, s: number): number
	return if Worlds.List[self.World].Name == "Reef" then Config.Current * math.sin(s / 85) else 0
end

function Sim.power(self: Sim, name: string)
	if name == "Helmet" then
		self.Helmet = true
	elseif name == "Magnet" then
		self.Magnet = Config.Powers.Magnet
	elseif name == "Purse" then
		self.Purse = Config.Powers.Purse
	else
		self.Balloon = Config.Powers.Balloon
		self.VY = 26
	end
	self:emit("Power", name)
end

function Sim.chest(self: Sim, item: Road.Item)
	local dice = item.Who or 1
	if dice <= 620 then
		self:pay(30, "Chest")
		self:emit("Chest", item, "Coins")
	else
		self:heal(1)
		self:emit("Chest", item, "Grip")
	end
end

function Sim.grow(self: Sim, k: number, size: number, variant: number, same: boolean): Mount?
	local found = if self.Mount and self.Mount.K == k then self.Mount else nil
	for _, other in self.Herd do
		if other.K == k and not other.Nap then
			found = found or other
		end
	end
	for _, cargo in self.Cart do
		if cargo.K == k then
			cargo.Size, cargo.Variant = size, variant
			cargo.Worth = Cart.worth(cargo.Name, variant, size)
		end
	end
	if found and not Grip.owns(self.Tails, found.Name, variant) then
		self.Tails[found.Name] = bit32.bor(self.Tails[found.Name] or 0, bit32.lshift(1, variant - 1))
		self.New += 1
	end
	if found then
		found.Size, found.Variant = size, variant
		found.Goal = Curio.of(found.Name, size)
		found.Step = math.max(found.Goal - found.Scale, 0) / Curio.Grow
		if found ~= self.Mount then
			fit(found, found.Goal)
		elseif self.Phase == "Drag" then
			found.Mad, found.Warned, found.Age = false, false, math.min(found.Age, found.Info.Patience * 0.4)
			self.Buck, self.BuckWait = 0, math.max(self.BuckWait, Buck.Rest)
			if same then
				self:pay(Curio.Same, "Cube")
			end
			self.Rush = true
			self.Power, self.BoostMax, self.Boost = Curio.Fast, Curio.Rage, Curio.Rage
		end
	end
	return found
end

function Sim.prize(self: Sim, k: number, size: number, variant: number): Mount?
	self.Danced = true
	local found = self:grow(k, size, variant, false)
	for _, cargo in self.Cart do
		if cargo.K == k then
			cargo.Sure = true
			return found
		end
	end
	if found and self.Phase ~= "Over" then
		self:tame(found, true)
	end
	return found
end

local function thief(self: Sim, dt: number)
	for index = #self.Drops, 1, -1 do
		local drop = self.Drops[index]
		drop.Age += dt
		if drop.S < self.S - 12 then
			table.remove(self.Drops, index)
		end
	end
	local now = self.Thief
	local mount = self.Mount
	if not now then
		if self.S > self.ThiefAt and not self:party(self.S) and mount and self.Phase == "Drag" and self.Boost <= 0 and self.Cool == 0 and self.Buck == 0 and self.Dust == 0 and self:open("Thief") then
			local made = Thief.new(self.Dice, mount.S + Thief.Ahead, mount.U)
			made.V = mount.V
			self.Thief = made
			self:emit("Thief", made)
		end
		return
	end
	local nose = if mount then mount.S + mount.Front else self.S + 24
	local gap = now.S - nose
	local drop = Thief.run(now, self.Dice, if mount then mount.V else self.Flow, gap, dt)
	if drop and #self.Drops < 26 then
		table.insert(self.Drops, drop)
	end
	local gone = now.Age > Thief.Life or gap < -9 or self.Phase == "Tumble" or self.Phase == "Over"
	if mount and gap < 2.5 and gap > -9 and math.abs(now.U - mount.U) < 5.5 + 1.5 * mount.Scale and mount.Y < 7 then
		self.Looted += 1
		self:heal(Thief.Heal)
		local before = self.Coins
		self:pay(Thief.Pay, "Thief")
		self:emit("Loot", now, self.Coins - before)
		gone = true
	elseif gone then
		self:emit("Dig", now)
	end
	if gone then
		self.Thief = nil
		self.ThiefAt = Thief.next(self.Dice, self.S)
	end
end

function Sim.reach(self: Sim, mount: Mount): number
	return mount.Rear + self.Rope + mount.Front + Config.Leap.Ahead
end

function Sim.airtime(self: Sim): number
	return Config.Leap.Time / math.sqrt(Worlds.List[self.World].Gravity)
end

function Sim.sweet(self: Sim, gap: number, reach: number): boolean
	return math.abs(gap - reach) < Config.Leap.AlongReach + self.Glove.Reach - 1
end

function Sim.aim(self: Sim)
	local mount = self.Mount
	if self.Phase == "Leap" then
		self.Ring = self.S + self.LeapV * (1 - self.LeapT) * self.LeapSpan
	elseif mount then
		local full = self:airtime()
		local reach = self:reach(mount)
		local far = reach + Config.Leap.Past + self.Glove.Reach
		local best, found, jump, time = math.huge, nil, reach, full
		for _, other in self.Herd do
			if not other.Free and (other.Wait or 1) > Config.Wild.Jump then
				local gap = other.S - other.Rear - self.S
				local span = full * math.clamp(gap / reach, Config.Leap.Short, 1)
				local ahead = gap + (other.V - mount.V) * span
				local side = math.abs(other.U - self.U)
				if ahead > Config.Leap.Near and ahead < far and side < Config.Leap.Side then
					local score = side + math.abs(ahead - reach) * 0.3 - (if other == self.Lock then 3 else 0)
					if score < best then
						best, found, jump, time = score, other, ahead, span
					end
				end
			end
		end
		self.Lock = found
		self.LeapSpan = time
		self.Sweet = found ~= nil and self:sweet(jump, reach)
		self.LeapV = mount.V + jump / time
		self.Ring = self.S + jump + (if found then found.V * time else mount.V * time)
	end
end

function Sim.grab(self: Sim, mount: Mount, how: string, miss: number)
	local index = table.find(self.Herd, mount)
	if index then
		table.remove(self.Herd, index)
	end
	mount.Age, mount.Mad, mount.Warned, mount.Rescue, mount.Tame = 0, false, false, nil, nil
	self.Mount = mount
	self.Last = mount
	self.Phase = "Drag"
	self.T = 0
	self.Rope = math.clamp(mount.S - mount.Rear - self.S, -3, mount.Info.Rope)
	self:cool(Config.Leap.Cool)
	self.Lock = nil
	self.Rescuer = nil
	self.Ramp = nil
	local hop = how == "Land" and not self.Sweet
	local perfect = how == "Land" and self.Sweet and miss < Config.Leap.Perfect + self.Glove.Reach * 0.3
	mount.V = math.max(mount.V, self.Carry * (if perfect then 1 else Config.Pace.Keep), self.VS * (if perfect then 0.8 else 0.74))
	self.Carry = mount.V
	local species = self.Tails[mount.Name] == nil
	local fresh = not Grip.owns(self.Tails, mount.Name, mount.Variant)
	local need = self:need(mount)
	local might = Grip.might(self.Max, need) * (if self.Max < Config.Power.Early then Config.Power.Kind else 1)
	local rest = if self.Luck.First then 1 else math.clamp(self.Held / Config.Power.Rest, Config.Power.Least, 1)
	local swap, lucky = Config.Swap, false
	if fresh then
		self.Tails[mount.Name] = bit32.bor(self.Tails[mount.Name] or 0, bit32.lshift(1, mount.Variant - 1))
		self.New += 1
		lucky = self:swap((if species or mount.Variant > 1 then (if mount.S < Worlds.List[2].From then 1 else Config.Grip.New) else Config.Grip.Perfect) * might, swap.New, if perfect then swap.Sweet else swap.Lucky)
	elseif how == "Land" then
		lucky = self:swap((if perfect then Config.Grip.Perfect elseif hop then Config.Leap.Hop else Config.Grip.Land) * might * rest, if perfect then swap.Perfect elseif hop then swap.Hop else swap.Land, if hop or rest < 1 then 0 elseif perfect then swap.Sweet else swap.Lucky)
	else
		self.Saves += 1
		self:heal(0.1)
	end
	if how == "Land" then
		if not hop then
			self.Combo += 1
		end
		self.Leaps += 1
		if perfect then
			self.Perfects += 1
			if Worlds.List[mount.World].Own and Rift.inside(mount.S) then
				self.Lit = self.Lit % Rift.Need + 1
				self:emit("Lit", self.Lit)
			end
		end
		if mount.Tiny then
			mount.Tiny = nil
			self:pay(20 * PREY, "Prey")
		end
		self:pay((if perfect then 8 else 3) * Animals.Variants[mount.Variant].Coins, if perfect then "Perfect" else "Land")
	end
	if self:party(mount.S) then
		self.Line, self.LineK = Conga.count(self.Line, self.LineK, mount.K, how)
		if how == "Land" and self.Line > Conga.Need then
			self:pay(Conga.Pay, "Line")
		end
		self:emit("Line", self.Line, how == "Land")
	end
	learn(self, mount)
	if mount.Nap then
		self:tame(mount)
	end
	self:emit("Grab", mount, how, { Lucky = lucky, Perfect = perfect, New = fresh, Hop = hop, Weak = self.Max < need, Quick = rest < 0.75 })
	local rush = Animals.rush(mount.Variant)
	if rush > 0 then
		self.Rush = true
		self.Power = Config.Rush.Fast
		self.BoostMax = if rush == 2 then Config.Rush.Long else Config.Rush.Time
		self.Boost = self.BoostMax
		self:emit("Rush", mount, self.BoostMax)
	end
end

function Sim.cool(self: Sim, time: number)
	self.Cool, self.CoolMax = time, time
end

function Sim.clutch(self: Sim, how: string, level: number)
	self.Phase = "Wake"
	self.T = 0
	if how == "Perfect" or how == "Good" then
		self.Power, self.BoostMax = Swing.reward(level, how == "Perfect")
		self.Boost = self.BoostMax
		if how == "Perfect" then
			self.Combo = level
		end
	end
	self:emit("Clutch", how, level)
end

function Sim.tap(self: Sim): boolean
	if self.Cool > 0 then
		return false
	end
	if self.Phase == "Aim" then
		if self.T < Swing.Lead * 0.7 then
			return false
		end
		self:clutch(Swing.judge(self.T, self.Luck.First))
		return true
	end
	if self.Phase == "Drag" then
		local mount = self.Mount :: Mount
		self:aim()
		self.Phase = "Leap"
		self.LeapT = 0
		self.Carry = mount.V
		self.Held = mount.Age
		self.LeapY = self.Y
		self.LeapHigh = (9 + mount.Tall * 0.75) * (self.LeapSpan / self:airtime()) ^ 1.5
		self.T = 0
		self.Mount = nil
		mount.Free = true
		mount.Close = 16
		table.insert(self.Herd, mount)
		self:emit("Leap", mount)
		return true
	elseif self.Phase == "Tumble" then
		local best, found = math.huge, nil
		for _, other in self.Herd do
			if not other.Free then
				local along = math.abs(other.S - other.Rear - self.S)
				local side = math.abs(other.U - self.U)
				if along < Config.Tumble.Reach + self.Glove.Reach and side < Config.Tumble.Reach and along + side < best then
					best, found = along + side, other
				end
			end
		end
		if found then
			self.Due = found
			self:emit("Reach", found)
			self:catch()
			return true
		end
		self:cool(Config.Tumble.Cool)
		self.Grip = math.max(0, self.Grip - self.Max * Config.Tumble.Miss)
		self:emit("Swipe")
	end
	return false
end

function Sim.catch(self: Sim)
	local due = self.Due
	if due and due.S - due.Rear - self.S >= Config.Tumble.Clear then
		self.Due = nil
		self.Sure = false
		self:grab(due, "Scramble", 0)
	end
end

function Sim.tumble(self: Sim, why: string)
	self.Due = nil
	self.Phase = "Tumble"
	self.T = 0
	self.Cool = 0
	self.Boost = 0
	self.Rush = false
	self.Balloon = 0
	self.Mount = nil
	self.Combo = 0
	self.VY = 26
	self.Ramp = nil
	self.Carry = 0
	self.VS = math.min(self.VS, 70)
	self.Misses += 1
	self.Buck, self.Dust = 0, 0
	local free = self.Fall
	self.Fall = false
	if not free then
		self.Grip = math.max(0, self.Grip - self.Max * Config.Grip.Miss)
	end
	self:emit("Tumble", why, free)
	if self.Grip <= 0 then
		self.Grip = 0
	end
	self:rescue()
end

function Sim.rescue(self: Sim)
	self.K += 1
	local rng = Random.new(self.Seed + self.K * 71)
	local name, variant = Herd.pick(self.Seed, self.K, self.World, self.Luck)
	local mount = Sim.mount(self.K, name, variant, self.S - 52, math.clamp(self.U + rng:NextNumber(-7, 7), -20, 20), self.World)
	mount.V = self.VS + 42
	mount.Rescue = true
	mount.Lane = mount.U
	self.Due = nil
	self.Rescuer = mount
	table.insert(self.Herd, mount)
end

function Sim.over(self: Sim, why: string)
	self.Phase = "Over"
	self.T = 0
	self.Mount = nil
	self:emit("Over", why)
end

function Sim.home(self: Sim): boolean
	if self.Phase ~= "Drag" or self.Top - self.Start < Config.Home.Metres then
		return false
	end
	local mount = self.Mount :: Mount
	if not mount.Tame then
		self:tame(mount)
	end
	self.Phase = "Over"
	self.T = 0
	self.Safe = true
	self:emit("Home", self.Mount)
	return true
end

function Sim.luck(self: Sim): number
	local count = table.clone(self.Count0)
	count.Metres = self.Top - self.Start
	count.Perfects = self.Perfects
	return Catch.luck(count)
end

function Sim.revive(self: Sim)
	self.Chances += 1
	self.Grip = self.Max * 0.7
	self.Phase = "Tumble"
	self.T = 0
	self.VS = 34
	self.VY = 22
	self.Due = nil
	self.Sure = true
	self:rescue()
	self:emit("Revive")
end

function Sim.bonk(self: Sim, item: Road.Item)
	if self.Helmet then
		self.Helmet = false
		self.VY = 14
		self:emit("Helmet", item)
		return
	end
	self.Grip = math.max(0, self.Grip - self.Max * Config.Grip.Bonk * self.Glove.Soft)
	self.VY = 24
	self.Bonks += 1
	local lost = table.remove(self.Hitch)
	self:emit("Bonk", item, lost)
end

function Sim.lift(self: Sim, s: number): number
	local ramp = self.Ramp
	if not ramp then
		return 0
	end
	local t = (s - ramp) / RAMP
	return if t > 0 and t < 1 then RISE * 4 * t * (1 - t) else 0
end

function Sim.touch(self: Sim, before: number, mountBefore: number?)
	local mount = self.Mount
	local big = mount ~= nil and mount.Size >= Curio.Smash
	local mighty = big or self.Max > Grip.need(self.S) * Config.Power.Smash
	for index = #self.Drops, 1, -1 do
		local drop = self.Drops[index]
		if mount and drop.S < mount.S + 2 and math.abs(drop.U - mount.U) < 5 + 1.5 * mount.Scale or drop.S < self.S + 2 and math.abs(drop.U - self.U) < 5 then
			table.remove(self.Drops, index)
			self.Count += 1
			self:pay(1, "Coin")
			self:emit("Drop", drop)
		end
	end
	local first = math.floor((math.min(before, self.S) - 6) / Road.Length)
	local last = math.floor(((if mount then mount.S else self.S) + 30) / Road.Length)
	for index = math.max(first, 0), last do
		for _, item in self.Road:items(index) do
			if not self.Taken[item.Key] and (item.Kind ~= "Cube" or self:open("Cube")) then
				if item.Kind == "Coin" or item.Kind == "Hitch" or item.Kind == "Chest" or item.Kind == "Cube" then
					local pull = item.Kind == "Coin" and self.Magnet > 0
					local wide = if pull then Config.Powers.Reach elseif item.Kind == "Coin" then 4.6 elseif item.Kind == "Chest" or item.Kind == "Cube" then 7 else 5.6
					local near = item.S > before - 3 and item.S <= self.S + 3 and math.abs(item.U - self.U) < wide and (pull or math.abs(item.Y - self.Y) < 7)
					local front = mount and mountBefore and item.Kind ~= "Hitch" and item.S > mountBefore - 3 and item.S <= mount.S + 3 and math.abs(item.U - mount.U) < wide and math.abs(item.Y - mount.Y) < 7
					if (near or front) and self.Phase ~= "Leap" and (item.Kind ~= "Cube" or (mount and self.Phase == "Drag")) then
						self.Taken[item.Key] = true
						if item.Kind == "Coin" then
							self.Count += 1
							self:pay(1, "Coin")
							self:emit("Take", item)
						elseif item.Kind == "Chest" then
							self:chest(item)
						elseif item.Kind == "Cube" then
							self.Cubed += 1
							self.ThiefAt = math.max(self.ThiefAt, item.S + 300)
							self:heal(Curio.Heal)
							self:emit("Cube", item, mount)
						elseif mount and #self.Hitch < 24 then
							table.insert(self.Hitch, item.Who :: number)
							self.Longest = math.max(self.Longest, #self.Hitch)
							self:pay(5, "Hitch")
							self:emit("Take", item)
						end
					end
				elseif item.Kind == "Ramp" then
					if mount and mountBefore and item.S > mountBefore and item.S <= mount.S and math.abs(item.U - mount.U) < item.Half then
						self.Ramp = item.S
						self:emit("Ramp", item)
					end
				elseif item.Kind == "Rock" then
					local at = Road.where(item, self.Clock)
					if mount and mountBefore and item.S > mountBefore + 8 and item.S <= mount.S + 8 and math.abs(at - mount.U) < item.Half + 1.5 and mount.Y < 5 then
						if self.Trick and self.Trick.Leap then
							mount.Hop = 1
							self.VY = math.max(self.VY, 21)
							self.Taken[item.Key] = true
							self:emit("Skip", item)
						elseif mount.Info.Smash or self.Boost > 0 or mighty then
							self.Taken[item.Key] = true
							self:pay(if mount.Info.Smash then 5 else 2, "Smash")
							self:emit("Smash", item)
						else
							mount.Hop = 1
						end
					end
					local gap = math.abs(at - self.U) - item.Half - 0.8
					if not self.Taken[item.Key] and not self.Close[item.Key] and item.S > before and item.S <= self.S + 1 and self.Y < 4.5 then
						if gap < 0 and (self.Phase == "Drag" or self.Phase == "Tumble") then
							self.Taken[item.Key] = true
							if self.Boost > 0 or mighty then
								self:emit("Smash", item)
							else
								self:bonk(item)
							end
						elseif gap >= 0 and gap < Config.Near and self.Phase == "Drag" then
							self.Close[item.Key] = true
							self.Nears += 1
							self:pay(2, "Near")
							self:emit("Near", item, if at > self.U then 1 else -1)
						end
					end
				end
			end
		end
	end
end

function Sim.herd(self: Sim, dt: number)
	local mount = self.Mount
	local flow = if mount then (if self.Boost > 0 then math.min(mount.V, self:top(mount.Info)) else mount.V) else self.Flow
	if self.Phase == "Leap" then
		flow = self.Flow
	end
	self.Flow = Util.approach(self.Flow, flow, 2.5, dt)
	for index = #self.Herd, 1, -1 do
		local other = self.Herd[index]
		if other.Rescue then
			local want = if self.Phase == "Tumble" then self.VS + (if other == self.Due or (self.Sure and other == self.Rescuer) then Config.Tumble.Rush elseif other.S - other.Rear < self.S - 10 then 48 elseif other.S - other.Rear < self.S + 9 then 9 else 40) else self.Flow
			other.V = Util.approach(other.V, want, 9, dt)
			other.Lane = Util.approach(other.Lane, math.clamp(self.U, other.Lane - 8, other.Lane + 8), 1.2, dt)
		elseif self:still() then
			other.V = 0
		elseif other.Wait == 0 then
			other.V = 0
			if other.S - self.S < (if other.Doze then Config.Wild.Doze else Config.Wild.See) then
				other.Wait = dt
				self:emit("Startle", other)
			end
		elseif other.Wait then
			other.Wait += dt
			if other.Wait > Config.Wild.Jump then
				other.V = Util.approach(other.V, self.Flow - 5, 4.2, dt)
			end
			if other.Wait > Config.Wild.Calm then
				other.Wait = nil
			end
		else
			if other.Chase and other.S > self.S + 62 then
				other.Chase = nil
				other.Close = Config.Herd.Slow
			end
			if other.Tiny then
				other.Tiny -= dt
				if other.Tiny <= 0 then
					other.Tiny = nil
					self:emit("Grown", other)
				end
			end
			local want = if self.Phase == "Over" then self:top(other.Info) else math.max(self.Flow - other.Close - (if other.Tiny then 7 else 0), 18)
			other.V = Util.approach(other.V, want, 3, dt)
		end
		other.Beat += dt
		other.S += other.V * dt
		local before = other.U
		if other.Wait == nil or other.Wait > Config.Wild.Jump then
			local lane = if other.Line then Conga.lane(other.S) elseif other.Weave then math.sin(other.Beat * 1.15) * 15 else other.Lane + math.sin(other.Beat * 1.3) * 1.2
			other.U = Util.approach(other.U, lane, if other.Wait then 2 else 3, dt)
		end
		other.VU = (other.U - before) / math.max(dt, 1e-3)
		other.Y = if other.Info.Fly then Util.approach(other.Y, 7 + math.sin(other.Beat * 3), 3, dt) elseif other.Line and not self:still() then Conga.hop(self.Clock, other.K) else 0
		if other.S < self.S - (if self.Phase == "Tumble" then 120 else 70) or (self.Gate and other.S + other.Front > self.Gate - 3 and other ~= self.Lock) then
			table.remove(self.Herd, index)
			self:emit("Gone", other)
		end
	end
	self:fill()
end

function Sim.step(self: Sim, dt: number, steer: number)
	self.Clock += dt
	local phase = self.Phase
	if phase == "Leap" then
		dt *= Config.Leap.Slow
	end
	self.T += dt
	self.Cool = math.max(0, self.Cool - dt)
	self.Magnet = math.max(0, self.Magnet - dt)
	self.Purse = math.max(0, self.Purse - dt)
	self.Balloon = math.max(0, self.Balloon - dt)
	local before = self.S
	local mount = self.Mount
	if phase == "Aim" then
		local was, level = self.Swing, self.Level
		local x, now, beat, gone = Swing.at(self.T, self.Luck.First)
		self.Swing = x
		if gone then
			self:clutch("Late", 1)
		else
			self.Level = now
			if now > level then
				self:emit("Level", now)
			end
			if was * x < 0 or x == 0 then
				self:emit("Swing", now, beat)
			end
		end
	elseif phase == "Wake" then
		local m = mount :: Mount
		if self.T >= WAKE then
			if m.V == 0 then
				self:emit("Bolt", m)
			end
			m.V = Util.toward(m.V, self:top(m.Info) * (1 + self.Power), 85 * (1 + self.Power * 0.8) * dt)
			m.S += m.V * dt
		end
		local hold = m.S - m.Rear - self.S
		self.Rope = hold
		if self.T >= BOLT then
			self.Phase = "Drag"
			self.T = 0
			self.VS = m.V
			self:emit("Yank", m)
		end
	elseif phase == "Drag" then
		local m = mount :: Mount
		local info = m.Info
		m.Age += dt
		self.Tired += dt * math.min(1, Config.Power.Tire * Grip.need(self.S) / self.Max)
		if not m.Tame and m.Age >= m.Hold then
			self:tame(m)
		end
		if self.Dust > 0 then
			self.Dust = math.max(0, self.Dust - dt)
		elseif m.Age > Config.Dust.After and m.Age - dt <= Config.Dust.After and self:open("Dust") then
			self.Dust = Config.Dust.Time
			self:emit("Dust", m)
		end
		buck(self, m, dt, steer)
		local trick = self.Trick
		if trick and trick.Roar then
			roar(self, m, trick.Roar, dt)
		end
		if trick and trick.Heal then
			self:heal(trick.Heal * dt * math.min(1, Grip.might(self.Max, self:need(m))))
		end
		if not m.Warned and m.Age > info.Patience * 0.7 then
			m.Warned = true
			self:emit("Warn", m)
		end
		if not m.Mad and m.Age > info.Patience then
			m.Mad = true
			self:emit("Mad", m)
		end
		local boost = self.Boost > 0
		self.Boost = math.max(0, self.Boost - dt)
		if boost and self.Boost == 0 then
			self.Rush = false
			self:emit("Calm")
		end
		local goal = self:top(info) * (if m.Mad then 1.12 elseif boost then 1 + self.Power else 1) * Config.Kinds[info.Kind].Fast * (if self.Dust > 0 then 1 + Config.Dust.Fast else 1) * (if m.Nap then 1 + Config.Nap.Fast else 1)
		if trick and trick.Fast then
			goal *= trick.Fast + ((trick.Slow or 1) - trick.Fast) * math.min(1, m.Age / 8)
		elseif trick and trick.Pulse then
			goal *= 1 + trick.Pulse * math.sin(m.Age * 2.4)
		end
		m.V = Util.toward(m.V, goal, (if boost then 130 elseif m.V > goal then Config.Pace.Ease else 42) * dt)
		local agile = 33 * (if info.Drift then 0.95 else 1)
		m.VU = Util.approach(m.VU, steer * agile, if info.Drift then 3.2 else 9, dt)
		m.Beat += dt
		if m.Scale < m.Goal then
			local rear = m.Rear
			fit(m, math.min(m.Goal, m.Scale + m.Step * dt))
			m.S += m.Rear - rear
		end
		local sway = (info.Sway or 0) * math.sin(m.Beat * 2.6) + (if m.Mad then 9 * math.sin(m.Beat * 5.2) else 0) + self:push(m.S)
		local from = m.S
		m.U = math.clamp(m.U + (m.VU + sway) * dt, -Config.Half, Config.Half)
		m.S += m.V * dt
		local long = Util.approach(self.Rope, info.Rope + m.V * 0.022, 5, dt)
		self.Rope = math.min(long, self.Rope + m.V * Config.Pace.Slack * (if self.Rope < 2 then 1.7 else 1) * dt)
		self.S = math.max(self.S, m.S - m.Rear - self.Rope)
		self.VS = (self.S - before) / math.max(dt, 1e-3)
		self.U, self.VU = Util.spring(self.U, self.VU, m.U, 34, 6.4, dt)
		self.U = math.clamp(self.U, -Config.Half - 3, Config.Half + 3)
		if m.Hop > 0 then
			m.Hop = math.max(0, m.Hop - dt * 2.4)
		end
		local lift = self:lift(m.S)
		local fly = if info.Fly then Util.approach(m.Y, info.Fly + math.sin(m.Beat * 3) * 1.4, 2.2, dt) else 0
		m.Y = math.max(lift, fly) + math.sin(m.Hop * math.pi) * 5
		local ground = math.max(self:lift(self.S), if info.Fly then math.max(0, m.Y - 4.5) else 0, math.min(1, self.Balloon) * 7.5)
		self.VY -= 95 * dt
		self.Y += self.VY * dt
		if self.Y <= ground then
			self.Y = ground
			self.VY = if self.VY < -14 then -self.VY * 0.35 else 0
		end
		if self.Ramp and self.S > self.Ramp + RAMP then
			self.Ramp = nil
			self:emit("Thump")
		end
		if info.Coins then
			self.Pull += dt
			if self.Pull > 0.25 then
				self.Pull = 0
				self:pay(1, "Trail")
			end
		end
		self:touch(before, from)
		if self.Phase == "Drag" then
			self.Grip -= (if boost then 0 else 1) * Grip.drain(self.S, m.Name, self.Glove.Id, #self.Hitch, self.Tired) * Grip.strain(self.Max, self.S) * Config.Kinds[info.Kind].Drain * (if m.Mad then 2.8 else 1) * (if self.Y > 6 then 0.5 else 1) * (if self.S < EASY then self.Luck.Ease or 1 else 1) * dt
			if self.Grip <= 0 and self.Rise then
				self.Rise, self.Risen = false, true
				self.Grip = self.Max * 0.5
				self.Power, self.BoostMax, self.Boost = 0.4, 3, 3
				self:emit("Rise", m)
			elseif self.Grip <= 0 then
				self.Grip = 0
				m.Free = true
				table.insert(self.Herd, m)
				self:over("Grip")
			end
		end
	elseif phase == "Leap" then
		local span = self.LeapSpan
		self.LeapT += dt / span
		local t = math.min(self.LeapT, 1)
		self.VS = self.LeapV
		self.S += self.LeapV * dt
		self.VU = Util.approach(self.VU, steer * Config.Leap.Steer, 8, dt)
		self.U = math.clamp(self.U + self.VU * dt, -Config.Half - 2, Config.Half + 2)
		self.Y = self.LeapY * (1 - t) + self.LeapHigh * 4 * t * (1 - t)
		local best, found = math.huge, nil
		for _, other in self.Herd do
			if not other.Free and other.Wait ~= 0 then
				local along = (other.S - other.Rear) + other.V * (1 - t) * span - (self.S + self.LeapV * (1 - t) * span)
				local side = other.U - self.U
				local far = math.sqrt(along * along + side * side)
				if math.abs(along) < Config.Leap.AlongReach + self.Glove.Reach and far < best then
					best, found = far, other
				end
			end
		end
		self.Lock = found
		if found and t > 0.35 then
			local side = found.U - self.U
			if math.abs(side) < Config.Leap.SideReach * 1.5 then
				self.U += math.clamp(side, -6 * dt, 6 * dt)
			end
			local aid = if self.Luck.Ease then (1 - self.Luck.Ease) * Config.Leap.Aid else 0
			local wide = math.abs(side) - Config.Leap.Perfect - 1
			if aid > 0 and wide > 0 then
				self.U += math.sign(side) * math.min(wide, aid * dt)
			end
			local left = math.max((1 - t) * span, 0.05)
			local miss = (found.S - found.Rear + found.V * left - 3) - (self.S + self.LeapV * left)
			self.S += math.clamp(miss / left, -26, 26) * dt
		end
		if t >= 1 then
			if found and math.abs(found.U - self.U) < Config.Leap.SideReach + self.Glove.Reach then
				self.Y = 0
				self:grab(found, "Land", math.abs(found.U - self.U))
			else
				self.Y = 0
				self:tumble("Miss")
			end
		end
	elseif phase == "Tumble" then
		self.VS = Util.approach(self.VS, 12, 0.85, dt)
		self.S += self.VS * dt
		self.VU = Util.approach(self.VU, steer * 16, 4, dt)
		self.U = math.clamp(self.U + self.VU * dt, -Config.Half, Config.Half)
		self.VY -= 95 * dt
		self.Y += self.VY * dt
		if self.Y <= 0 then
			self.Y = 0
			self.VY = if self.VY < -8 then -self.VY * 0.55 else 0
		end
		self:touch(before, nil)
		self.Lock = nil
		for _, other in self.Herd do
			if not other.Free and math.abs(other.S - other.Rear - self.S) < Config.Tumble.Reach + self.Glove.Reach and math.abs(other.U - self.U) < Config.Tumble.Reach then
				self.Lock = other
			end
		end
		local rescuer = self.Rescuer
		if self.Sure and not self.Due and rescuer and rescuer.S - rescuer.Rear > self.S - 4 then
			self.Due = rescuer
		end
		if self.Due then
			self.Lock = self.Due
			self:catch()
		end
		local limit = Config.Tumble.Time
		if self.Phase == "Tumble" and not self.Due and not self.Sure and (self.T > limit or self.Grip <= 0 and self.T > 0.5) then
			self:over(if self.Grip <= 0 then "Grip" else "Miss")
		end
	elseif phase == "Over" and self.Safe and mount then
		mount.V = Util.approach(mount.V, 0, 2.1, dt)
		mount.VU = Util.approach(mount.VU, 0, 5, dt)
		mount.S += mount.V * dt
		mount.Y = Util.approach(mount.Y, 0, 4, dt)
		self.S = if self.Shoved then mount.S - mount.Rear - self.Rope else math.max(self.S, mount.S - mount.Rear - self.Rope)
		self.VS = (self.S - before) / math.max(dt, 1e-3)
		self.U, self.VU = Util.spring(self.U, self.VU, mount.U, 34, 6.4, dt)
		self.Y = Util.approach(self.Y, 0, 6, dt)
	elseif phase == "Over" then
		self.VS = Util.approach(self.VS, 0, 2.2, dt)
		self.S += self.VS * dt
		self.VY -= 95 * dt
		self.Y = math.max(0, self.Y + self.VY * dt)
		if self.Y == 0 then
			self.VY = if self.VY < -10 then -self.VY * 0.4 else 0
		end
	end
	if self.Phase ~= "Leap" then
		self:aim()
	end
	self:herd(dt)
	thief(self, dt)
	if self.Gate and self.Phase ~= "Over" then
		if self.Phase == "Drag" and self.Mount and self.Mount.S + self.Mount.Front > self.Gate - 2 then
			self:shut()
		elseif self.S > self.Gate - 4 then
			self.S, self.VS = self.Gate - 4, 0
		end
	end
	local page = Story.passed(self.S)
	if page > self.Page then
		self.Page = page
		if Story.inside(self.S) then
			self.Read += 1
			self:emit("Page", page, Story.side(self.U))
		end
	end
	local gate = self.Top // Config.Gate
	self.Top = math.max(self.Top, self.S)
	if self.Top // Config.Gate > gate then
		self:emit("Gate", (gate + 1) * Config.Gate)
	end
	local world = Worlds.at(self.S)
	if world > self.World then
		self.World = world
		self:emit("World", world)
	end
end

return Sim
