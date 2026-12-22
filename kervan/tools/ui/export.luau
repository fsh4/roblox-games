-- builds the UI offline (same modules the client uses) and writes a layout JSON for tools/ui/render.html
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Instance, UDim2 = roblox.Instance, roblox.UDim2

local luau = require("@lune/luau")
-- Config uses engine globals (Vector3, game): load it with a small stand-in environment
local Config = luau.load(fs.readFile("src/shared/Config.luau"), {
	debugName = "Config",
	environment = { Vector3 = roblox.Vector3, Color3 = roblox.Color3, Enum = roblox.Enum, math = math, table = table, string = string, pairs = pairs, ipairs = ipairs, type = type, tostring = tostring, setmetatable = setmetatable },
})()
local Theme = require("../../src/shared/Ui/Theme")
local Hud = require("../../src/shared/Ui/Hud")
local Panel = require("../../src/shared/Ui/SettingsPanel")
local Caravan = require("../../src/shared/Ui/CaravanPanel")
local ShopPanel = require("../../src/shared/Ui/ShopPanel")

local function c3(c)
	return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
end

local function node(inst, pw, ph)
	if not inst:IsA("GuiObject") then
		return nil
	end
	local s, p, a = inst.Size, inst.Position, inst.AnchorPoint
	local w = s.X.Scale * pw + s.X.Offset
	local h = s.Y.Scale * ph + s.Y.Offset
	local out = {
		n = inst.Name,
		x = p.X.Scale * pw + p.X.Offset - a.X * w,
		y = p.Y.Scale * ph + p.Y.Offset - a.Y * h,
		w = w,
		h = h,
		r = inst.Rotation,
		z = inst.ZIndex,
		bg = c3(inst.BackgroundColor3),
		bt = inst.BackgroundTransparency,
		vis = inst.Visible,
		kids = {},
	}
	for _, ch in inst:GetChildren() do
		if ch:IsA("UICorner") then
			out.corner = ch.CornerRadius.Offset + ch.CornerRadius.Scale * math.min(w, h)
		elseif ch:IsA("UIStroke") then
			out.stroke = { c = c3(ch.Color), t = ch.Thickness, tr = ch.Transparency, mode = ch.ApplyStrokeMode.Name }
		elseif ch:IsA("UIGradient") then
			local k = ch.Color.Keypoints
			out.grad = { a = c3(k[1].Value), b = c3(k[#k].Value), rot = ch.Rotation }
		end
	end
	out.clip = inst.ClipsDescendants
	if inst:IsA("ImageLabel") then
		out.img = inst.Image
		for k, v in Theme.IMG do
			if v == inst.Image then
				out.imgName = Theme.FILE[k] or k
			end
		end
		out.fit = inst.ScaleType.Name
		out.it = inst.ImageTransparency
		out.tile = inst.TileSize.X.Offset
	end
	if inst:IsA("TextLabel") or (inst:IsA("TextButton") and inst.Text ~= "") then
		out.text = inst.Text
		out.ts = inst.TextSize
		out.tc = c3(inst.TextColor3)
		out.font = string.match(inst.FontFace.Family, "families/(%w+)") or "BuilderSans"
		out.weight = inst.FontFace.Weight.Value
		out.ax = inst.TextXAlignment.Name
		out.ay = inst.TextYAlignment.Name
		out.rich = inst.RichText
		out.wrap = inst.TextWrapped
		out.trunc = inst.TextTruncate.Name == "AtEnd"
	end
	local list
	local kidsInst = {}
	for _, ch in inst:GetChildren() do
		if ch:IsA("UIListLayout") then
			list = ch
		end
		local k = node(ch, w, h)
		if k then
			table.insert(out.kids, k)
			table.insert(kidsInst, { k = k, inst = ch })
		end
	end
	if list then
		-- the renderer has no layout engine: stack the children here, as UIListLayout would (vertical only)
		table.sort(kidsInst, function(a, b)
			return a.inst.LayoutOrder < b.inst.LayoutOrder
		end)
		local y = 0
		for _, e in kidsInst do
			if e.k.vis then
				e.k.y = y
				e.k.x = if list.HorizontalAlignment.Name == "Right" then w - e.k.w elseif list.HorizontalAlignment.Name == "Center" then (w - e.k.w) / 2 else 0
				y += e.k.h + list.Padding.Offset
			end
		end
	end
	return out
end

local scenes = {
	{ name = "pc_lobby", vw = 1920, vh = 1080, inset = 0, touch = false, journey = false },
	{ name = "pc_caravan", vw = 1920, vh = 1080, inset = 0, touch = false, journey = false, caravan = "leader" },
	{ name = "phone_caravan", vw = 800, vh = 360, inset = 54, safeX = 44, touch = true, journey = false, caravan = true },
	{ name = "pc_caravan_member", vw = 1920, vh = 1080, inset = 0, touch = false, journey = false, caravan = "member" },
	{ name = "phone_caravan_leader", vw = 800, vh = 360, inset = 54, safeX = 44, touch = true, journey = false, caravan = "leader" },
	{ name = "pc_journey", vw = 1920, vh = 1080, inset = 58, touch = false, journey = true },
	{ name = "phone_lobby", vw = 800, vh = 360, inset = 54, safeX = 44, touch = true, journey = false },
	{ name = "phone_journey", vw = 800, vh = 360, inset = 54, safeX = 44, touch = true, journey = true },
	{ name = "phone_road", vw = 800, vh = 360, inset = 54, safeX = 44, touch = true, journey = true, stand = "road" },
	{ name = "phone_rope", vw = 800, vh = 360, inset = 54, safeX = 44, touch = true, journey = true, stand = "rope" },
	{ name = "phone_fight", vw = 800, vh = 360, inset = 54, safeX = 44, touch = true, journey = true, stand = "fight" },
	{ name = "phone_tutorial", vw = 800, vh = 360, inset = 54, safeX = 44, touch = true, journey = true, tutorial = true },
	{ name = "pc_tutorial", vw = 1920, vh = 1080, inset = 58, touch = false, journey = true, tutorial = true },
	{ name = "pc_shop", vw = 1920, vh = 1080, inset = 0, touch = false, journey = false, shop = true },
	{ name = "phone_shop", vw = 800, vh = 360, inset = 54, safeX = 44, touch = true, journey = false, shop = true },
	{ name = "tablet_shop", vw = 1024, vh = 768, inset = 58, touch = true, journey = false, shop = true },
	{ name = "tablet11_shop", vw = 1194, vh = 834, inset = 58, touch = true, journey = false, shop = true },
	{ name = "pc1440_shop", vw = 2560, vh = 1440, inset = 0, touch = false, journey = false, shop = true },
	{ name = "tablet_journey", vw = 1024, vh = 768, inset = 58, touch = true, journey = true },
	{ name = "tablet_trade_buy", vw = 1024, vh = 768, inset = 58, touch = true, trade = "buy" },
	{ name = "tablet_bag", vw = 1024, vh = 768, inset = 58, touch = true, journey = true, bag = true },
	{ name = "pc_daily", vw = 1920, vh = 1080, inset = 0, touch = false, daily = 2, ready = true },
	{ name = "phone_daily", vw = 800, vh = 360, inset = 54, safeX = 44, touch = true, daily = 5, ready = false },
	{ name = "pc_classes", vw = 1920, vh = 1080, inset = 0, touch = false, journey = false, shop = true, outfit = "Classes" },
	{ name = "phone_camels", vw = 800, vh = 360, inset = 54, safeX = 44, touch = true, journey = false, shop = true, outfit = "Camels" },
	{ name = "pc_settings", vw = 1920, vh = 1080, inset = 0, touch = false, journey = false, settings = "Sound" },
	{ name = "phone_settings", vw = 800, vh = 360, inset = 54, safeX = 44, touch = true, journey = false, settings = "Gameplay" },
	{ name = "pc_loading", vw = 1920, vh = 1080, inset = 0, touch = false, loading = true },
	{ name = "phone_loading", vw = 844, vh = 390, inset = 0, touch = true, loading = true },
	{ name = "pc_bag", vw = 1920, vh = 1080, inset = 0, touch = false, journey = true, bag = true },
	{ name = "phone_bag", vw = 800, vh = 360, inset = 54, safeX = 44, touch = true, journey = true, bag = true },
	{ name = "pc_death", vw = 1920, vh = 1080, inset = 0, touch = false, death = true },
	{ name = "phone_death", vw = 800, vh = 360, inset = 0, touch = true, death = true },
	{ name = "pc_summary", vw = 1920, vh = 1080, inset = 0, touch = false, summary = "lost" },
	{ name = "phone_summary", vw = 800, vh = 360, inset = 0, touch = true, summary = "arrived" },
	{ name = "pc_trade_sell", vw = 1920, vh = 1080, inset = 58, touch = false, trade = "sell" },
	{ name = "pc_trade_buy", vw = 1920, vh = 1080, inset = 58, touch = false, trade = "buy" },
	{ name = "phone_trade_buy", vw = 800, vh = 360, inset = 54, safeX = 44, touch = true, trade = "buy" },
	{ name = "pc_map", vw = 1920, vh = 1080, inset = 0, touch = false, map = true },
	{ name = "phone_map", vw = 800, vh = 360, inset = 0, safeX = 44, touch = true, map = true },
	{ name = "tablet_map", vw = 1024, vh = 768, inset = 0, touch = true, map = true, at = 0 },
	{ name = "pc_map_road", vw = 1920, vh = 1080, inset = 0, touch = false, map = true, at = 5400 },
	{ name = "pc_map_city", vw = 1920, vh = 1080, inset = 0, touch = false, map = true, at = 35900 },
}

local Scale = require("../../src/shared/Ui/Scale")
local out = {}
for _, sc in scenes do
	local gw = sc.vw - 2 * (sc.safeX or 0)
	local gh = sc.vh - sc.inset
	local scale = Scale.of(gw, gh, sc.touch)
	local gui = Instance.new("ScreenGui")
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1 / scale, 1 / scale)
	root.Parent = gui
	if sc.loading then
		-- same fit as src/first/KervanLoading (own ScreenGui, IgnoreGuiInset)
		local Screen = require("../../src/first/KervanLoading/Screen")
		scale = math.clamp(math.min(gw / 1280, gh / 720), 0.4, 1.4)
		local sky = Screen.sky(root)
		sky.Size = UDim2.fromScale(1, 1)
		root.Size = UDim2.fromScale(1 / scale, 1 / scale)
		local r = Screen.build(root, Screen.TIPS[2], gw / scale)
		Screen.setProgress(r, 0.62, "Waking the camels...")
		local entry = { name = sc.name, vw = sc.vw, vh = sc.vh, inset = sc.inset, safeX = 0, scale = scale, touch = sc.touch, root = node(root, gw, gh) }
		-- where the 3D window lands on screen (tools composite the Stage render there)
		local v = r.viewport
		entry.window = { x = (gw / scale / 2 + v.Position.X.Offset - Screen.VIEW.w / 2) * scale, y = (gh / scale / 2 + v.Position.Y.Offset - Screen.VIEW.h / 2) * scale, w = Screen.VIEW.w * scale, h = Screen.VIEW.h * scale }
		table.insert(out, entry)
		continue
	end
	if sc.map then
		-- same fit as MapController (own ScreenGui, no scale: the cells are whole pixels)
		local Journey = require("../../src/shared/Journey")
		local Mound = require("../../src/shared/Mound")
		local MapPanel = require("../../src/shared/Ui/MapPanel")
		root.Size = UDim2.fromScale(1, 1)
		scale = 1
		local sp = Journey.spine(4242)
		local plan = Journey.plan(sp, 4242)
		local list = {}
		for _, it in Mound.plan(Journey.KM, Journey.rng(77)) do
			table.insert(list, { it.s, it.lat })
		end
		local k = MapPanel.tileOf(sp, sc.at or plan.landmarks[1].s)
		local m = MapPanel.layout(sp, plan, k)
		local r = MapPanel.build(root, sc.touch, m, MapPanel.cellPx(gw, gh))
		MapPanel.setMounds(r, m, list)
		local mid = k * MapPanel.SPAN
		local me = Journey.at(sp, mid - 200, 20)
		local o1 = Journey.at(sp, mid - 330, -30)
		MapPanel.setPlayers(r, m, { { o1.X, o1.Z, false }, { me.X, me.Z, true } })
		print("map frames", r.frames)
		table.insert(out, { name = sc.name, vw = sc.vw, vh = sc.vh, inset = sc.inset, safeX = sc.safeX or 0, scale = scale, touch = sc.touch, root = node(root, gw, gh) })
		continue
	end
	if sc.death or sc.summary then
		if sc.death then
			local DeathPanel = require("../../src/shared/Ui/DeathPanel")
			local r = DeathPanel.build(root, sc.touch)
			r.cause.Text = DeathPanel.causeText("Torn apart by jackals")
			r.who.Text = "YUSUF_THE_BOLD"
			r.hint.Text = 'Everyone is down  ·  the caravan is lost in <font color="#FF6A5A">14</font>'
			r.getUpLabel.Text = "GET UP  R$ 19"
		else
			local SummaryPanel = require("../../src/shared/Ui/SummaryPanel")
			scale = math.min(scale, (gh - 12) / SummaryPanel.H)
			root.Size = UDim2.fromScale(1 / scale, 1 / scale)
			local r = SummaryPanel.build(root, sc.touch)
			SummaryPanel.fill(r, { how = sc.summary, party = 3, lost = 1, km = 23.6, time = 1420, nights = 2, oases = 3, found = 18, sold = 11, silver = 342, revives = 1 })
			r.rank.Text, r.gain.Text, r.up.Text = "RANK 4", "+215 merit  (caravan +25%, daily x2)", "40 merit to rank 5"
			r.fill.Size = UDim2.new(0.62, 0, 1, 0)
		end
		table.insert(out, { name = sc.name, vw = sc.vw, vh = sc.vh, inset = sc.inset, safeX = 0, scale = scale, touch = sc.touch, root = node(root, gw, gh) })
		continue
	end
	if sc.trade then
		local TradePanel = require("../../src/shared/Ui/TradePanel")
		local Items = require("../../src/shared/Items")
		scale = Scale.panel(gw, gh, sc.touch, TradePanel.H, TradePanel.W)
		root.Size = UDim2.fromScale(1 / scale, 1 / scale)
		local r = TradePanel.build(root, sc.touch)
		local buy = {}
		for _, b in { { "FeedSack", 10 }, { "DryGrass", 3 }, { "Waterskin", 8 }, { "WaterBarrel", 22 }, { "Dates", 4 }, { "Bandage", 9 }, { "Medicine", 16 }, { "Torch", 5 }, { "Firewood", 4 }, { "Tent", 30 }, { "Club", 10 }, { "Scimitar", 45 }, { "Flintlock", 95 } } do
			table.insert(buy, { id = b[1], price = b[2] })
		end
		local state = {
			title = "Well of Saba",
			silver = 40,
			camel = true,
			sell = { { id = "Silk", from = "Camel", index = 1, price = 38 }, { id = "Spice", from = "Camel", index = 2, price = 24 }, { id = "Dates", from = "Bag", index = 1, price = 2 }, { id = "CopperPot", from = "Carry", index = 1, price = 11 } },
			buy = buy,
		}
		local function name(id)
			local it = Items.BY_ID[id]
			return if it then it.name else id
		end
		local function icon(f, id) end
		TradePanel.fill(r, state, sc.trade, name, icon, 62, if sc.trade == "buy" then 3 else 1)
		TradePanel.receipt(r, if sc.trade == "buy" then "Bought Dates  ·  in your bag" else "Sold Rope  +4 silver", true)
		table.insert(out, { name = sc.name, vw = sc.vw, vh = sc.vh, inset = sc.inset, safeX = sc.safeX or 0, scale = scale, touch = sc.touch, root = node(root, gw, gh) })
		continue
	end
	if sc.daily then
		local DailyPanel = require("../../src/shared/Ui/DailyPanel")
		scale = Scale.panel(gw, gh, sc.touch, DailyPanel.H, DailyPanel.W)
		root.Size = UDim2.fromScale(1 / scale, 1 / scale)
		DailyPanel.fill(DailyPanel.build(root), sc.daily, sc.ready, "5h 12m")
		table.insert(out, { name = sc.name, vw = sc.vw, vh = sc.vh, inset = sc.inset, safeX = sc.safeX or 0, scale = scale, touch = sc.touch, root = node(root, gw, gh) })
		continue
	end
	if sc.bag then
		local BagPanel = require("../../src/shared/Ui/BagPanel")
		scale = math.min(Scale.panel(gw, gh, sc.touch, BagPanel.H), (gw - 16) / BagPanel.W)
		root.Size = UDim2.fromScale(1 / scale, 1 / scale)
		local r = BagPanel.build(root, sc.touch)
		BagPanel.fill(r, {
			camel = { items = { "Waterskin", "Silk", "Dates", "WaterBarrel", "FeedSack", "Carpet", "Rope", "Spice", "Lapis" }, reach = true },
			carry = { "CopperPot" },
			bag = { "Waterskin", "Dates", "Bandage" },
		})
		table.insert(out, { name = sc.name, vw = sc.vw, vh = sc.vh, inset = sc.inset, safeX = sc.safeX or 0, scale = scale, touch = sc.touch, root = node(root, gw, gh) })
		continue
	end
	local hud = Hud.build(root, { touch = sc.touch, journey = sc.journey })
	local ActionButton = require("../../src/shared/Ui/ActionButton")
	if hud.hotbar then
		local Hotbar = require("../../src/shared/Ui/Hotbar")
		if sc.tutorial then
			Hotbar.fill(hud.hotbar, { bag = { "Waterskin" }, carry = { "Carpet" }, held = 0, near = false })
		else
			Hotbar.fill(hud.hotbar, { bag = { "Waterskin", "Dates", "Rope" }, carry = {}, held = 1, near = true })
		end
	end
	if hud.use then
		ActionButton.fill(hud.use, if sc.tutorial then nil else "Waterskin")
	end
	if sc.journey and not sc.tutorial then
		if hud.punch then
			hud.punch.button.Visible = sc.stand == "fight"
		end
		if hud.camelWound then
			hud.camelWound.Parent.Visible = true
			hud.camelWound.Size = UDim2.new(0.45, 0, 1, 0)
		end
		if hud.load then
			hud.load.button.Visible = sc.stand == nil
			hud.load.word.Text = "GIVE"
		end
		if hud.line then
			hud.line.button.Visible = sc.stand == "rope"
		end
	end
	if hud.run then
		-- same fallback as HudController: Roblox's small-screen jump button, 70 pt, centre 60 / 55 pt in from the corner
		Hud.placeTouch(hud, -60 / scale, -55 / scale, 70 / scale)
		Hud.camelButton(hud, if sc.stand == "road" then "call" elseif sc.stand == "fight" then nil else "ride")
		if sc.stand == "fight" or sc.stand == "rope" then
			hud.use.button.Visible = false
			hud.hotbar.action.Visible = false
		end
		Hud.placePunch(hud)
	end
	if sc.tutorial then
		hud.hint.Visible = false
	end
	local topNode, noticeNode
	local robloxEnd = (sc.safeX or 0) + (if sc.touch then 197 else 250)
	if sc.journey or sc.inset > 0 then
		-- Roblox's top bar row (TopbarSafeInsets): from the end of the Roblox buttons to the right safe edge
		local TopBar = require("../../src/shared/Ui/TopBar")
		local areaW, areaH = sc.vw - (sc.safeX or 0) - robloxEnd, sc.inset
		local top = Instance.new("Frame")
		top.Name = "Top"
		top.BackgroundTransparency = 1
		top.Size = UDim2.fromOffset(areaW, areaH)
		local f = TopBar.frame(areaW, areaH, sc.touch, robloxEnd, sc.vw)
		TopBar.gear(top, f)
		if not sc.journey then
			TopBar.groupButton(top, f, "")
			TopBar.dailyButton(top, f)
		end
		topNode = node(top, areaW, areaH)
		topNode.x, topNode.y = robloxEnd, 0
		-- under the row (CoreUISafeInsets, not scaled): notices top right, tutorial pill
		if sc.journey then
			local nw, nh = sc.vw - 2 * (sc.safeX or 0), sc.vh - sc.inset
			local nt = Instance.new("Frame")
			nt.Name = "Notice"
			nt.BackgroundTransparency = 1
			nt.Size = UDim2.fromOffset(nw, nh)
			local box = TopBar.stack(nt, if sc.tutorial then TopBar.TRACKER_Y + select(2, TopBar.trackerSize(sc.touch)) + 6 else 6, TopBar.noticeWidth(sc.touch))
			if sc.tutorial then
				TopBar.banner(box, { title = "Waterskin", text = "in your bag 1/4", kind = "item" }, 2, sc.touch)
				TopBar.banner(box, { title = "Carpet", text = "heavy, in your arms", kind = "camel" }, 1, sc.touch)
				local o = TopBar.tracker(nt, sc.touch)
				TopBar.setTracker(o, 2, 5, "Load the Carpet", if sc.touch then 'Walk to your camel, or <font color="#FFCC40">LOAD</font>' else 'Walk into your camel\'s <font color="#FFCC40">gold ring</font> or press <font color="#FFCC40">R</font>')
			else
				TopBar.banner(box, { title = "Dates loaded", text = "camel 5/12", kind = "camel" }, 3, sc.touch)
				TopBar.banner(box, { title = "Fresh water", text = "water 64 to 100", kind = "water" }, 2, sc.touch)
				if not sc.touch then
					TopBar.banner(box, { title = "Night falls", kind = "info" }, 1, sc.touch)
				end
			end
			noticeNode = node(nt, nw, nh)
			noticeNode.x, noticeNode.y = sc.safeX or 0, sc.inset
		end
	end
	if sc.shop then
		scale = ShopPanel.scale(scale, gw, gh, sc.touch)
		root.Size = UDim2.fromScale(1 / scale, 1 / scale)
		for _, ch in root:GetChildren() do
			if ch:IsA("GuiObject") and not string.find(ch.Name, "Silver") and not string.find(ch.Name, "Merit") then
				ch.Visible = false
			end
		end
		local Shop = require("../../src/shared/Shop")
		local r = ShopPanel.build(root, sc.touch, Shop.ITEMS)
		local owned = { rope = 2, water = 5 }
		ShopPanel.fill(r, Shop.ITEMS, 7, function(id)
			return owned[id] or 0
		end, Shop.MAX_EACH, 100)
		if sc.outfit then
			local Outfit = require("../../src/shared/Ui/OutfitPanel")
			local Progress = require("../../src/shared/Progress")
			ShopPanel.setTab(r, sc.outfit)
			local o = Outfit.build(r.panel, sc.touch, ShopPanel, ShopPanel.bigButton)
			o.area.Visible = true
			local states = { "on", "own", "buy", "rank", "rank", "fitted", "poor", "rank" }
			local list = {}
			local src = if sc.outfit == "Classes" then { Progress.CLASSES } else { Progress.CAMELS, Progress.GEAR }
			for _, l in src do
				for _, it in l do
					table.insert(list, { id = it.id, name = it.name, perks = it.perks, icon = it.icon or "camel", price = it.price, rank = it.rank, state = states[#list + 1], tag = if sc.outfit == "Camels" then (if l == Progress.GEAR then "GEAR" else "BREED") else nil })
				end
			end
			Outfit.fill(o, list, 2)
		end
		local sub = ShopPanel.subtitle(root, sc.touch)
		sub.pill.Visible = true
		sub.pill.Position = UDim2.new(0.3, 0, 1, -40)
		sub.text.Text = ShopPanel.subtitleText("Yusuf", "A padlock! Wise. Thieves love a lazy caravan.")
	end
	if sc.caravan then
		local p = Caravan.build(root, sc.touch)
		local lead = sc.caravan == "leader"
		Caravan.apply(p, { count = 2, size = 3, ready = 1, timer = 14, leaving = false, leader = "Farx", isLeader = lead, friends = not lead, meReady = false, max = 4 })
	end
	local entry = { name = sc.name, vw = sc.vw, vh = sc.vh, inset = sc.inset, safeX = sc.safeX or 0, scale = scale, touch = sc.touch, root = node(root, gw, gh), top = topNode, notice = noticeNode }
	if sc.settings then
		-- same fit as SettingsController (own ScreenGui, DeviceSafeInsets)
		local pw, ph = sc.vw - 2 * (sc.safeX or 0), sc.vh
		local ps = Scale.panel(pw, ph, sc.touch, Panel.H)
		local proot = Instance.new("Frame")
		proot.Name = "Root"
		proot.BackgroundTransparency = 1
		proot.Size = UDim2.fromScale(1 / ps, 1 / ps)
		Panel.build(proot, Config, Config.defaultSettings(), { touch = sc.touch })
		entry.panel = node(proot, pw, ph)
		entry.panelScale = ps
	end
	table.insert(out, entry)
end
fs.writeFile(process.args[1] or "build/ui.json", serde.encode("json", out))
print("ui scenes", #out)
