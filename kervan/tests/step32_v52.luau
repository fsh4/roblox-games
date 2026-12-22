-- v52: class plates that outlive a swapped head, the Merchant, weapons found early, measured sounds, distance haze, tips.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Shared = ReplicatedStorage.Shared
local Services = ServerScriptService.Server.Services
local Controllers = StarterPlayer.StarterPlayerScripts.Client.Controllers
local Progress = require(Shared.Progress)
local Trade = require(Shared.Trade)
local Sounds = require(Shared.Sounds)
local SoundTrim = require(Shared.SoundTrim)
local ClassLook = require(Shared.ClassLook)
local ShowroomProps = require(Shared.ShowroomProps)
local CG = require(Services.CargoService)
local WS = require(Services.WorldService)
local RS = require(Services.RoadService)

-- class plate ------------------------------------------------------------------------------------------------------
do
	local CT = require(Controllers.ClassTagController)
	local parent = Instance.new("Folder")
	parent.Parent = Workspace
	local rig = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	rig.Parent = Workspace
	local attrs = { Class = "Merchant", Dead = false }
	local who = { DisplayName = "Farx", Character = rig, GetAttribute = function(_, k) return attrs[k] end }
	CT.refresh(who, parent, false)
	local gui = parent:FindFirstChild("KervanClassTag")
	local old = rig:FindFirstChild("Head")
	check("a plate points at the head and is not inside the character", gui ~= nil and gui.Adornee == old and not gui:IsDescendantOf(rig))
	check("it reads the class with its logo", gui and gui.Class.Text == "MERCHANT" and gui.Class.Logo.Image ~= "" and gui.Enabled)
	check("the default name gives way to the plate", rig.Humanoid.DisplayDistanceType == Enum.HumanoidDisplayDistanceType.None)
	local d = Instance.new("HumanoidDescription")
	d.Head = 138466702852029
	rig.Humanoid:ApplyDescription(d)
	local new = rig:FindFirstChild("Head")
	check("loading an avatar swaps the head part (why the old tags vanished)", new ~= old)
	CT.refresh(who, parent, false)
	check("the plate moves to the new head", gui.Parent == parent and gui.Adornee == new and gui.Enabled)
	attrs.Class = "Scout"
	CT.refresh(who, parent, false)
	check("a new class repaints it", gui.Class.Text == "SCOUT")
	CT.refresh(who, parent, true)
	check("hidden during a scene", not gui.Enabled)
	CT.refresh(who, parent, false)
	check("and back after it", gui.Enabled)
	rig:Destroy()
	CT.refresh(who, parent, false)
	check("no character, no plate", parent:FindFirstChild("KervanClassTag") == nil)
	local mode = Workspace:GetAttribute("Mode")
	Workspace:SetAttribute("Mode", "Journey")
	local walker = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	walker.Parent = Workspace
	who.Character = walker
	CT.refresh(who, parent, false)
	local small = parent:FindFirstChild("KervanClassTag")
	check("on the journey the plate is only a small name", small and small:FindFirstChild("Class") == nil and small:FindFirstChild("Name").Text == "Farx" and small:FindFirstChild("Name").TextSize <= 16)
	attrs.Class = "Guard"
	CT.refresh(who, parent, true)
	check("it still hides in a scene", small and not small.Enabled)
	CT.refresh(who, parent, false)
	check("and comes back", small and small.Enabled)
	Workspace:SetAttribute("Mode", mode)
	walker:Destroy()
	CT.refresh(who, parent, false)
	parent:Destroy()
end

-- the Merchant -----------------------------------------------------------------------------------------------------
do
	local d = Progress.clean(Progress.defaults())
	d.Owned.Classes.Merchant = true
	d.Class = "Merchant"
	local lo = Progress.loadout(d)
	check("the Merchant sells for a fifth more", lo.sell == 1.2 and Progress.loadout(Progress.defaults()).sell == 1)
	local plain, dear = Trade.sellPrice("Silk", "MarketOasis", 0), Trade.sellPrice("Silk", "MarketOasis", 0, 1.2)
	check("a trader pays the Merchant more", dear > plain and math.abs(dear - plain * 1.2) <= 1, plain .. "/" .. dear)
	check("the Merchant has an outfit and a showroom kit", ClassLook.CLASSES.Merchant ~= nil and #ShowroomProps.class("Merchant", 1) >= 8 and ShowroomProps.POSE.Merchant ~= nil)
	-- selling must never beat buying from the same trader
	local loop = nil
	for place in Trade.PLACES do
		for _, b in Trade.stock(place) do
			local buy = Trade.buyPrice(b.id, place)
			for other in Trade.PLACES do
				if buy and Trade.sellPrice(b.id, other, 0, 1.2) > buy then
					loop = b.id .. " " .. place .. " > " .. other
				end
			end
		end
	end
	check("no buy-and-resell loop for the Merchant", loop == nil, loop)
end

-- weapons ------------------------------------------------------------------------------------------------------------
do
	local W = CG.WEAPON_PITY
	local saved = table.clone(CG.seen)
	table.clear(CG.seen)
	check("a club is due by km 3", W.Club * 60 <= 3 and CG.overdue(0.05, W) == "Club")
	CG.seen.Club = 1
	check("a blade is next, by km 10", CG.overdue(0.05, W) == nil and CG.overdue(0.17, W) == "Scimitar")
	CG.seen.Scimitar = 1
	check("a gun by km 21, then rounds for it", CG.overdue(0.37, W) == "Flintlock")
	table.clear(CG.seen)
	for k, v in saved do
		CG.seen[k] = v
	end
	local kinds = 0
	for _, k in { "House", "Hamlet", "Tent", "Wreck", "Shed", "NomadCamp", "Fallen" } do
		if (CG.LOOT[k].Club or 0) > 0 then
			kinds += 1
		end
	end
	check("clubs lie in every kind of home and wreck", kinds == 7, kinds)
	local function share(list, id)
		local sum = 0
		for _, w in list do
			sum += w
		end
		return list[id] / sum
	end
	check("weapons stay a find, not the usual thing", share(CG.LOOT.House, "Club") + share(CG.LOOT.House, "Scimitar") < 0.05)
end

-- sounds -------------------------------------------------------------------------------------------------------------
do
	local ids, bad = {}, {}
	local function add(v)
		if type(v) == "number" and v > 1e6 then
			ids[v] = true
		elseif type(v) == "table" then
			for _, x in v do
				add(x)
			end
		end
	end
	for _, v in Sounds do
		add(v)
	end
	local list = {}
	for id in ids do
		local s = Instance.new("Sound")
		s.SoundId = Sounds.asset(id)
		table.insert(list, s)
	end
	local ContentProvider = game:GetService("ContentProvider")
	ContentProvider:PreloadAsync(list, function(id, status)
		if status ~= Enum.AssetFetchStatus.Success then
			table.insert(bad, id)
		end
	end)
	check("this game may play every sound it uses", #list > 80 and #bad == 0, #list .. " sounds, bad: " .. table.concat(bad, " "))
	local wild = nil
	for id, t in SoundTrim do
		if t[1] < 0.3 or t[1] > 4 or t[2] < 0 or t[2] > 1.5 then
			wild = id
		end
	end
	check("level trims stay sane", wild == nil, wild)
	local groan = false
	for _, set in { Sounds.JOURNEY_AMBIENCE, Sounds.WEATHER.storm } do
		for _, a in set do
			groan = groan or a.id == 9114228832
		end
	end
	check("the groaning wind is gone", not groan)
	check("the morning music is the soft one, no beat", Sounds.CUES.dawn.id == 1846452922 and Sounds.CUES.dawn.volume <= 0.1 and Sounds.CUES.dawn.hold < 87)
	check("road music stays quiet", Sounds.CUES.dusk.id == 1838822672 and Sounds.CUES.dusk.volume <= 0.3 and Sounds.CUES.oasis.volume <= 0.15)
	check("evening music starts before the night", Sounds.DUSK_HOUR < 19 and Sounds.DUSK_HOUR > 15)
end

-- distance -----------------------------------------------------------------------------------------------------------
do
	WS.journeyLight()
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	check("the near ground stays clear", atmo.StartDistance == WS.CLEAR and WS.CLEAR >= 100 and dof.FocusDistance - dof.InFocusRadius <= 0 and dof.NearIntensity == 0)
	check("the lens blur is far off and in the lightest tier", dof.FocusDistance + dof.InFocusRadius >= 300 and dof.FarIntensity > 0.1 and dof.FarIntensity < 0.22, dof.FarIntensity)
	RS.light(12)
	local noon = atmo.Density
	RS.light(23)
	check("the haze holds through the day and stays light", noon <= 0.32 and atmo.Density <= 0.4 and atmo.StartDistance == WS.CLEAR, noon)
	local w, l = Workspace:GetAttribute("Weather"), Workspace:GetAttribute("WeatherLevel")
	Workspace:SetAttribute("Weather", "Sandstorm")
	Workspace:SetAttribute("WeatherLevel", 1)
	RS.light(12)
	check("a sandstorm closes in all the way", atmo.StartDistance == 0 and atmo.Density >= 0.7)
	Workspace:SetAttribute("Weather", w)
	Workspace:SetAttribute("WeatherLevel", l)
end

-- tips -----------------------------------------------------------------------------------------------------------------
do
	local ok, TC = pcall(require, Controllers.TipsController)
	check("the tips load", ok, TC)
	if ok then
		local seen, short = {}, true
		for _, t in TC.TIPS do
			short = short and seen[t.id] == nil and type(t.when) == "function" and type(t.text) == "function"
			seen[t.id] = true
		end
		check("tips cover fighting, water, the camel and a full bag", short and seen.fists and seen.weapon and seen.thirst and seen.feed and seen.call and seen.full)
		check("tips leave room to play", TC.PAUSE >= 10 and TC.SHOW <= 8)
	end
end

for _, r in results do
	print(r)
end
print(string.format("STEP32 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
