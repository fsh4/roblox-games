local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local CENTER = E.Enum.TextXAlignment.Center

-- v44 the small plate at the top of the screen while you are in a caravan party (it used to cover the carpet and
-- your own avatar): the leader sets size and who may join; START or READY, INVITE and LEAVE sit in one row.
-- Who is ready shows on the carpet itself as a green outline (Controllers/LobbyPoseController)
local CaravanPanel = {}

local function button(parent, name, size, text, color, textSize, order)
	local b = W.box(parent, name, UDim2.new(0, 0, 0, 0), size, color, { corner = 10, z = 6, button = true })
	b.LayoutOrder = order or 0
	W.gradient(b, color, color:Lerp(T.ink, 0.25), 90)
	W.stroke(b, T.ink, 2.5)
	W.trim(b, 2, 7, 7, T.brassLight)
	local label = W.text(b, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), text, { font = T.title, size = textSize, alignX = CENTER, z = 8 })
	return b, label
end

local function row(parent, name, pos, size, anchor)
	local f = E.Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.AnchorPoint = anchor
	f.Position = pos
	f.Size = size
	f.ZIndex = 6
	f.Parent = parent
	return f
end

-- the visible buttons of the row, side by side and centred
function CaravanPanel.layout(p)
	local list = {}
	local total = 0
	for _, b in { p.ready, p.invite, p.leave } do
		if b.Visible then
			table.insert(list, b)
			total += b.Size.X.Offset
		end
	end
	total += math.max(0, #list - 1) * p.gap
	local x = -total / 2
	for _, b in list do
		b.AnchorPoint = V2(0, 0.5)
		b.Position = UDim2.new(0.5, x, 0.5, 0)
		x += b.Size.X.Offset + p.gap
	end
end

function CaravanPanel.build(parent, touch)
	local w = if touch then 440 else 400
	local btnH = if touch then 46 else 40
	local optH = if touch then 44 else 36
	local head = if touch then 62 else 56
	local fullH = head + optH + 8 + btnH + 12
	local shortH = head + btnH + 12
	local plate = W.wood(parent, "CaravanPanel", UDim2.new(0.5, 0, 0, 10), UDim2.new(0, w, 0, fullH), { anchor = V2(0.5, 0), corner = 12, z = 5 })
	local title = W.text(plate, "Title", UDim2.new(0, 0, 0, 6), UDim2.new(1, 0, 0, if touch then 28 else 26), "", { font = T.title, size = touch and 24 or 22, alignX = CENTER, color = T.gold, z = 7 })
	local status = W.text(plate, "Status", UDim2.new(0, 0, 0, if touch then 34 else 32), UDim2.new(1, 0, 0, 22), "", { font = T.label, size = touch and 18 or 16, alignX = CENTER, z = 7, rich = true })

	local options = W.box(plate, "Options", UDim2.new(0.5, 0, 0, head), UDim2.new(1, -24, 0, optH), T.ink, { anchor = V2(0.5, 0), corner = 8, z = 6, tr = 0.45 })
	local sq = optH - 8
	W.text(options, "PartyLabel", UDim2.new(0, 10, 0, 0), UDim2.new(0, 70, 1, 0), "PARTY", { font = T.title, size = touch and 18 or 16, color = T.sub, z = 8 })
	local minus = W.box(options, "Minus", UDim2.new(0, 76, 0.5, 0), UDim2.new(0, sq, 0, sq), T.brass, { anchor = V2(0, 0.5), corner = 8, z = 7, button = true })
	W.stroke(minus, T.ink, 2)
	W.text(minus, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "-", { font = T.title, size = touch and 24 or 22, alignX = CENTER, z = 8 })
	local sizeText = W.text(options, "Size", UDim2.new(0, 76 + sq, 0, 0), UDim2.new(0, 36, 1, 0), "4", { font = T.num, size = touch and 24 or 22, alignX = CENTER, color = T.cream, z = 8 })
	local plus = W.box(options, "Plus", UDim2.new(0, 112 + sq, 0.5, 0), UDim2.new(0, sq, 0, sq), T.brass, { anchor = V2(0, 0.5), corner = 8, z = 7, button = true })
	W.stroke(plus, T.ink, 2)
	W.text(plus, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "+", { font = T.title, size = touch and 24 or 22, alignX = CENTER, z = 8 })
	local privacy = W.box(options, "Privacy", UDim2.new(1, -5, 0.5, 0), UDim2.new(0, touch and 150 or 136, 0, sq), T.teal, { anchor = V2(1, 0.5), corner = 8, z = 7, button = true })
	W.gradient(privacy, T.teal, T.teal:Lerp(T.ink, 0.25), 90)
	W.stroke(privacy, T.ink, 2)
	local privacyLabel = W.text(privacy, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "EVERYONE", { font = T.title, size = touch and 17 or 15, alignX = CENTER, z = 8 })

	local buttons = row(plate, "Buttons", UDim2.new(0.5, 0, 1, -10), UDim2.new(1, -20, 0, btnH), V2(0.5, 1))
	local go, goLabel = button(buttons, "Ready", UDim2.new(0, touch and 156 or 146, 0, btnH), "READY", T.green, touch and 24 or 22, 1)
	local invite = button(buttons, "Invite", UDim2.new(0, touch and 112 or 100, 0, btnH), "+ INVITE", T.teal, touch and 19 or 17, 2)
	local leave = button(buttons, "Leave", UDim2.new(0, touch and 122 or 110, 0, btnH), "LEAVE", T.madder, touch and 24 or 22, 3)

	local out = {
		plate = plate,
		title = title,
		status = status,
		options = options,
		minus = minus,
		plus = plus,
		sizeText = sizeText,
		privacy = privacy,
		privacyLabel = privacyLabel,
		ready = go,
		readyLabel = goLabel,
		leave = leave,
		invite = invite,
		buttons = buttons,
		gap = 8,
		fullH = fullH,
		shortH = shortH,
		width = w,
	}
	CaravanPanel.layout(out)
	return out
end

-- "2/4 travellers  ·  setting out in 15"
function CaravanPanel.statusText(count, size, ready, timer, leaving)
	if leaving then
		return "Setting out..."
	end
	local who = string.format("%d/%d travellers", count, size)
	local t = if timer and timer >= 0 then string.format('setting out in <font color="#FFCC40">%d</font>', timer) else "waiting"
	return who .. "  ·  " .. t
end

function CaravanPanel.titleText(leaderName, isLeader)
	if isLeader then
		return "YOUR CARAVAN"
	end
	return string.upper(string.format("%s's caravan", leaderName ~= "" and leaderName or "A"))
end

local function tint(b, color)
	local g = b:FindFirstChildOfClass("UIGradient")
	if g then
		g.Color = E.ColorSequence.new(color, color:Lerp(T.ink, 0.25))
	end
end

-- s: count, size, ready, timer, leaving, leader, isLeader, friends, meReady, max
function CaravanPanel.apply(p, s)
	p.title.Text = CaravanPanel.titleText(s.leader, s.isLeader)
	local line = CaravanPanel.statusText(s.count, s.size, s.ready, s.timer, s.leaving)
	if s.friends and not s.leaving then
		line ..= "  ·  friends only"
	end
	p.status.Text = line
	local lead = s.isLeader and not s.leaving
	p.options.Visible = lead
	local size = UDim2.new(0, p.width, 0, if lead then p.fullH else p.shortH)
	p.plate.Size = size
	local shadow = p.plate.Parent and p.plate.Parent:FindFirstChild("CaravanPanelShadow")
	if shadow then
		shadow.Size = size
	end
	p.sizeText.Text = tostring(s.size)
	p.minus.Visible = s.size > math.max(1, s.count)
	p.plus.Visible = s.size < s.max
	p.privacyLabel.Text = if s.friends then "FRIENDS ONLY" else "EVERYONE"
	tint(p.privacy, if s.friends then T.indigo else T.teal)
	if s.isLeader then
		p.readyLabel.Text = "START"
		tint(p.ready, T.green)
	else
		p.readyLabel.Text = if s.meReady then "WAITING" else "READY"
		tint(p.ready, if s.meReady then T.brass else T.green)
	end
	p.ready.Visible = not s.leaving
	p.leave.Visible = not s.leaving
	p.invite.Visible = not s.leaving and (s.isLeader or not s.friends)
	CaravanPanel.layout(p)
end

return CaravanPanel
