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
				out.imgName = k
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
		out.rich = inst.RichText
	end
	for _, ch in inst:GetChildren() do
		local k = node(ch, w, h)
		if k then
			table.insert(out.kids, k)
		end
	end
	return out
end

local scenes = {
	{ name = "pc_lobby", vw = 1920, vh = 1080, inset = 0, touch = false, journey = false },
	{ name = "pc_caravan", vw = 1920, vh = 1080, inset = 0, touch = false, journey = false, caravan = true },
	{ name = "phone_caravan", vw = 844, vh = 390, inset = 58, safeX = 47, touch = true, journey = false, caravan = true },
	{ name = "pc_journey", vw = 1920, vh = 1080, inset = 0, touch = false, journey = true },
	{ name = "phone_lobby", vw = 844, vh = 390, inset = 58, safeX = 47, touch = true, journey = false },
	{ name = "phone_journey", vw = 844, vh = 390, inset = 58, safeX = 47, touch = true, journey = true },
	{ name = "pc_shop_talk", vw = 1920, vh = 1080, inset = 0, touch = false, journey = false, shop = "talk" },
	{ name = "pc_shop_browse", vw = 1920, vh = 1080, inset = 0, touch = false, journey = false, shop = "browse" },
	{ name = "phone_shop_browse", vw = 844, vh = 390, inset = 58, safeX = 47, touch = true, journey = false, shop = "browse" },
	{ name = "pc_settings", vw = 1920, vh = 1080, inset = 0, touch = false, journey = false, settings = "Sound" },
	{ name = "phone_settings", vw = 844, vh = 390, inset = 58, safeX = 47, touch = true, journey = false, settings = "Gameplay" },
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
	local hud = Hud.build(root, { touch = sc.touch, journey = sc.journey })
	if sc.shop then
		for _, ch in root:GetChildren() do
			if ch:IsA("GuiObject") and not string.find(ch.Name, "Silver") and not string.find(ch.Name, "Merit") then
				ch.Visible = false
			end
		end
		local r = ShopPanel.build(root, sc.touch)
		r.line.Text = "Welcome, traveler! The road is long. Are you ready for it?"
		if sc.shop == "browse" then
			r.talk.Visible = false
			r.browse.Visible = true
			r.line.Text = "Take a look. Every piece is ready for the desert."
			ShopPanel.fill(r, { name = "Padlock", text = "Locks a saddlebag against thieves.", price = 30 }, 1, 5, 100, 7, 8)
		end
	end
	if sc.caravan then
		local p = Caravan.build(root, sc.touch)
		p.status.Text = Caravan.statusText(2, 4, 1, 14, false)
	end
	local entry = { name = sc.name, vw = sc.vw, vh = sc.vh, inset = sc.inset, safeX = sc.safeX or 0, scale = scale, touch = sc.touch, root = node(root, gw, gh) }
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
