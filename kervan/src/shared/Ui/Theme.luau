local E = require(if script then script.Parent.Env else "./Env")
local rgb = E.Color3.fromRGB

-- KERVAN UI: dark walnut + brass trim, madder / indigo / turquoise / saffron accents (the lobby's tile palette)
local T = {}

T.ink = rgb(26, 13, 5)
T.cream = rgb(255, 243, 214)
T.sub = rgb(232, 207, 160)
T.muted = rgb(201, 171, 120)
T.gold = rgb(246, 210, 122)
T.brass = rgb(201, 146, 61)
T.brassLight = rgb(224, 166, 58)

T.woodTop = rgb(67, 39, 26)
T.woodBottom = rgb(42, 22, 11)
T.panelTop = rgb(61, 35, 20)
T.panelBottom = rgb(39, 21, 10)
T.content = rgb(90, 53, 32)
T.tabOff = rgb(47, 26, 13)
T.track = rgb(27, 15, 7)
T.rowShade = rgb(26, 13, 5)

T.madder = rgb(168, 50, 42)
T.madderDark = rgb(143, 42, 34)
T.indigo = rgb(44, 79, 138)
T.teal = rgb(31, 127, 122)
T.green = rgb(62, 138, 58)
T.saffronTop = rgb(244, 203, 98)
T.saffronBottom = rgb(211, 143, 38)

T.health = rgb(196, 55, 44)
T.stamina = rgb(232, 184, 58)
T.water = rgb(42, 157, 181)
T.food = rgb(217, 130, 43)

-- type: calligraphic titles (same family as the lobby signs), heavy serif for numbers and labels
T.title = E.Font.new("rbxasset://fonts/families/Fondamento.json", E.Enum.FontWeight.Regular)
T.num = E.Font.new("rbxasset://fonts/families/Merriweather.json", E.Enum.FontWeight.Heavy)
T.label = E.Font.new("rbxasset://fonts/families/Merriweather.json", E.Enum.FontWeight.Heavy)
T.body = E.Font.new("rbxasset://fonts/families/Merriweather.json", E.Enum.FontWeight.Bold)

-- stud-voxel icons and ornaments (assets/ui/*.png, uploaded as decals)
-- item kinds, game-style rarity colours on tiles: survival blue, tools steel, trade gold, relics purple
T.GROUP = {
	Survival = rgb(46, 132, 168),
	Tool = rgb(108, 116, 128),
	Trade = rgb(196, 140, 40),
	Relic = rgb(138, 74, 172),
}

T.IMG = {
	health = "rbxassetid://84472413102154",
	stamina = "rbxassetid://109005685381056",
	water = "rbxassetid://118414025797607",
	food = "rbxassetid://139392516086217",
	silver = "rbxassetid://115514216806329",
	merit = "rbxassetid://105877775267652",
	gear = "rbxassetid://114845668274320",
	pack = "rbxassetid://122534973259120",
	knob = "rbxassetid://118685130388927",
	corner = "rbxassetid://103955928480720",
	band = "rbxassetid://91505282792078",
	item_water = "rbxassetid://137924817919024",
	item_feed = "rbxassetid://85763995655095",
	item_rope = "rbxassetid://133892070189746",
	item_torch = "rbxassetid://125197126578621",
	item_bandage = "rbxassetid://134248096915440",
	item_shovel = "rbxassetid://101642062101821",
	item_padlock = "rbxassetid://111935947811636",
	item_bell = "rbxassetid://127082947253251",
}

T.BASE_W = 1280
T.BASE_H = 720

return T
