-- v39 the wandering merchant: on one road in five a merchant's cart pulled by two camels comes down the road toward
-- the caravan somewhere in the middle of the journey. He stops and climbs down when travellers come close, trades
-- (Trade.PLACES.Wanderer: rare things for sale, goods bought above the city price), and drives on when they leave.
local Wanderer = {}

Wanderer.CHANCE = 0.2
Wanderer.KM = { 14, 50 } -- where on the road he is met
Wanderer.AHEAD = 1100 -- studs ahead of the front traveller where he appears
Wanderer.SPEED = 6 -- studs a second down the road (toward the camp)
Wanderer.LANE = 12 -- studs to the side of the road centre
Wanderer.STOP = 46 -- a traveller this close and he pulls up
Wanderer.LEAVE = 64 -- nobody this close for WAIT seconds and he drives on
Wanderer.WAIT = 14
Wanderer.GONE = 1600 -- this far from everyone after the meeting and he is gone
Wanderer.SEAT_UP = 1.5 -- root above the bench top while sitting

Wanderer.LOOK = {
	skin = Color3.fromRGB(150, 98, 64),
	outfit = {
		Head = 138466702852029,
		MoodAnimation = 112168273527580,
		HatAccessory = "16219963028", -- dark head scarf
		FaceAccessory = "11713225815,158066137", -- tan desert goggles, beard
		BackAccessory = "96643864959572", -- brass telescope
		Shirt = 117233850870346,
		Pants = 106692209080393,
	},
}

Wanderer.ANIMS = {
	sit = "rbxassetid://2506281703",
	walk = "rbxassetid://507777826",
	jump = "rbxassetid://507765000",
	wave = "rbxassetid://507770239",
	idle = "rbxassetid://507766388",
}

-- is there a merchant on this road, and where (km); r1 and r2 are rolls in 0..1
function Wanderer.roll(r1: number, r2: number): number?
	if r1 >= Wanderer.CHANCE then
		return nil
	end
	return Wanderer.KM[1] + (Wanderer.KM[2] - Wanderer.KM[1]) * r2
end

return Wanderer
