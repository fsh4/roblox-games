local E = require(if script then script.Parent.Env else "./Env")
local rgb = E.Color3.fromRGB

-- KERVAN UI v11: Roblox's own type (Builder Sans) on see-through dark glass, like the Roblox top bar and touch
-- controls; colour only where it means something (vitals, gold for names and keys). Names kept from v1-v10
-- (wood, brass, madder...) so every panel picks the look up.
local T = {}

T.ink = rgb(18, 13, 9)
T.cream = rgb(255, 252, 245)
T.sub = rgb(226, 218, 204)
T.muted = rgb(166, 156, 142)
T.gold = rgb(255, 204, 64)
T.brass = rgb(96, 84, 72)
T.brassLight = rgb(255, 240, 214)
T.rim = rgb(255, 255, 255)

T.woodTop = rgb(46, 40, 35)
T.woodBottom = rgb(28, 24, 21)
T.panelTop = rgb(46, 40, 35)
T.panelBottom = rgb(28, 24, 21)
T.content = rgb(60, 52, 45)
T.tabOff = rgb(36, 31, 27)
T.track = rgb(16, 13, 11)
T.rowShade = rgb(18, 13, 9)

T.madder = rgb(229, 72, 58)
T.madderDark = rgb(178, 44, 36)
T.indigo = rgb(54, 132, 232)
T.teal = rgb(32, 178, 160)
T.green = rgb(72, 192, 84)
T.saffronTop = rgb(255, 214, 92)
T.saffronBottom = rgb(244, 154, 34)

T.glass = rgb(10, 10, 12)
T.glassTr = 0.45

T.health = rgb(236, 64, 56)
T.stamina = rgb(255, 196, 46)
T.water = rgb(52, 170, 240)
T.food = rgb(240, 140, 52)
T.ember = rgb(232, 92, 34)
T.tentColor = rgb(150, 108, 70)
T.frost = rgb(150, 214, 255)

-- type: Builder Sans everywhere (the Roblox app's own face): ExtraBold for titles, numbers and buttons, Bold
-- for sentences
local BUILDER = "rbxasset://fonts/families/BuilderSans.json"
T.title = E.Font.new(BUILDER, E.Enum.FontWeight.ExtraBold)
T.num = T.title
T.label = T.title
T.body = E.Font.new(BUILDER, E.Enum.FontWeight.Bold)

-- HUD icons: flat sticker set (tools/icons/flat.js -> assets/ui/flat), item icons stay stud-voxel (assets/ui)
-- item kinds, game-style rarity colours on tiles: survival blue, tools steel, trade gold, relics purple
T.GROUP = {
	Survival = rgb(52, 160, 220),
	Tool = rgb(128, 138, 152),
	Trade = rgb(232, 168, 40),
	Relic = rgb(168, 92, 222),
	Weapon = rgb(196, 70, 58),
	Rare = rgb(40, 176, 160),
}

T.IMG = {
	health = "rbxassetid://132324316348219",
	stamina = "rbxassetid://106369336364394",
	water = "rbxassetid://130660747502191",
	food = "rbxassetid://130524987981822",
	silver = "rbxassetid://82679816681744",
	merit = "rbxassetid://137893190450797",
	gear = "rbxassetid://130359735071972",
	pack = "rbxassetid://122534973259120",
	knob = "rbxassetid://118685130388927",
	corner = "rbxassetid://103955928480720",
	band = "rbxassetid://91505282792078",
	check = "rbxassetid://123156135061291",
	info = "rbxassetid://92396736289398",
	warn = "rbxassetid://106542299759691",
	camel = "rbxassetid://98640173950461",
	pin = "rbxassetid://99109986556513",
	arrow = "rbxassetid://79706434584649",
	close = "rbxassetid://120979067653771",
	bag = "rbxassetid://99549701101183",
	horn = "rbxassetid://74557494329796",
	chev = "rbxassetid://131897724439308",
	fire = "rbxassetid://99796658853291",
	tent = "rbxassetid://76108470541474",
	cold = "rbxassetid://139454692726122",
	moon = "rbxassetid://124533419359941",
	eye = "rbxassetid://121917726612218",
	shield = "rbxassetid://95613120225598",
	cross = "rbxassetid://78538362167695",
	trophy = "rbxassetid://103556115772532",
	skull = "rbxassetid://129023656760440",
	fist = "rbxassetid://102295323995207",
	target = "rbxassetid://85407346466392",
	gift = "rbxassetid://130045271326226",
	item_water = "rbxassetid://137924817919024",
	item_feed = "rbxassetid://85763995655095",
	item_rope = "rbxassetid://133892070189746",
	item_torch = "rbxassetid://125197126578621",
	item_bandage = "rbxassetid://134248096915440",
	item_shovel = "rbxassetid://101642062101821",
	item_padlock = "rbxassetid://111935947811636",
	item_bell = "rbxassetid://127082947253251",
}

-- preview tools: which file under assets/ui each key was made from
T.FILE = {
	health = "flat/heart",
	stamina = "flat/bolt",
	water = "flat/drop",
	food = "flat/food",
	silver = "flat/coin",
	merit = "flat/merit",
	gear = "flat/gear",
}
for _, k in { "check", "info", "warn", "camel", "pin", "arrow", "close", "bag", "horn", "chev", "tent", "moon", "eye", "shield", "cross", "trophy", "skull", "target", "gift" } do
	T.FILE[k] = "flat/" .. k
end
T.FILE.fire = "flat/flame"
T.FILE.cold = "flat/frost"

T.BASE_W = 1280
T.BASE_H = 720

return T
