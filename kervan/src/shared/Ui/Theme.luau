local E = require(if script then script.Parent.Env else "./Env")
local rgb = E.Color3.fromRGB

local T = {}

T.ink = rgb(30, 14, 6)
T.woodDark = rgb(46, 24, 14)
T.wood = rgb(86, 46, 26)
T.woodLight = rgb(128, 74, 40)
T.madderDark = rgb(98, 30, 22)
T.madder = rgb(156, 48, 34)
T.teal = rgb(32, 140, 140)
T.tealLight = rgb(96, 196, 188)
T.saffron = rgb(226, 160, 52)
T.brass = rgb(210, 158, 62)
T.brassLight = rgb(248, 212, 122)
T.brassDark = rgb(138, 92, 32)
T.cream = rgb(255, 236, 196)
T.parchment = rgb(240, 222, 184)
T.silver = rgb(214, 218, 222)
T.track = rgb(34, 18, 10)

T.health = rgb(200, 62, 46)
T.water = rgb(48, 168, 184)
T.food = rgb(228, 164, 56)
T.stamina = rgb(244, 220, 150)

-- Dead Rails-style type: heavy serif with a thick ink outline
T.title = E.Font.new("rbxasset://fonts/families/Merriweather.json", E.Enum.FontWeight.Heavy)
T.body = E.Font.new("rbxasset://fonts/families/Merriweather.json", E.Enum.FontWeight.Bold)
T.bodyHeavy = E.Font.new("rbxasset://fonts/families/Merriweather.json", E.Enum.FontWeight.ExtraBold)

T.STUD_IMAGE = "rbxassetid://112753705692385"
T.orange = rgb(232, 120, 36)
T.green = rgb(96, 178, 64)
T.red = rgb(214, 58, 48)
T.purple = rgb(120, 64, 172)
T.panel = rgb(52, 28, 18)
T.panelLight = rgb(92, 52, 30)

T.BASE_W = 1280
T.BASE_H = 720

return T
