local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new
local CENTER = E.Enum.TextXAlignment.Center

-- the plate you see while you are in a caravan party: the leader sets size, who may join and START;
-- the others see who leads, the timer, READY and LEAVE
local CaravanPanel = {}

local function button(parent, name, pos, size, text, color, textSize, anchor)
	local b = W.box(parent, name, pos, size, color, { anchor = anchor, corner = 12, z = 6, button = true })
	W.gradient(b, color, color:Lerp(T.ink, 0.25), 90)
	W.stroke(b, T.ink, W.OUTLINE)
	W.trim(b, 3, 9, 7, T.brassLight)
	local label = W.text(b, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), text, { font = T.title, size = textSize, alignX = CENTER, z = 8 })
	return b, label
end

function CaravanPanel.build(parent, touch)
	local w, h = if touch then 540 else 460, if touch then 262 else 214
	local plate = W.wood(parent, "CaravanPanel", UDim2.new(0.5, 0, 1, -18), UDim2.new(0, w, 0, h), { anchor = V2(0.5, 1), corner = 14, z = 5 })
	local title = W.text(plate, "Title", UDim2.new(0, 0, 0, 10), UDim2.new(1, 0, 0, 34), "", { font = T.title, size = touch and 32 or 30, alignX = CENTER, color = T.gold, z = 7 })
	local status = W.text(plate, "Status", UDim2.new(0, 0, 0, 46), UDim2.new(1, 0, 0, 26), "", { font = T.label, size = touch and 22 or 20, alignX = CENTER, z = 7, rich = true })

	local rowH = touch and 52 or 42
	local options = W.box(plate, "Options", UDim2.new(0.5, 0, 0, 80), UDim2.new(1, -36, 0, rowH), T.ink, { anchor = V2(0.5, 0), corner = 10, z = 6, tr = 0.45 })
	local sq = rowH - 8
	W.text(options, "PartyLabel", UDim2.new(0, 12, 0, 0), UDim2.new(0, 90, 1, 0), "PARTY", { font = T.title, size = touch and 22 or 19, color = T.sub, z = 8 })
	local minus = button(options, "Minus", UDim2.new(0, 98, 0.5, 0), UDim2.new(0, sq, 0, sq), "-", T.brass, touch and 30 or 26, V2(0, 0.5))
	local sizeText = W.text(options, "Size", UDim2.new(0, 98 + sq, 0, 0), UDim2.new(0, 44, 1, 0), "4", { font = T.num, size = touch and 30 or 26, alignX = CENTER, color = T.cream, z = 8 })
	local plus = button(options, "Plus", UDim2.new(0, 142 + sq, 0.5, 0), UDim2.new(0, sq, 0, sq), "+", T.brass, touch and 30 or 26, V2(0, 0.5))
	local privacy, privacyLabel = button(options, "Privacy", UDim2.new(1, -6, 0.5, 0), UDim2.new(0, touch and 190 or 160, 0, sq), "EVERYONE", T.teal, touch and 22 or 19, V2(1, 0.5))

	local bw, bh = if touch then 210 else 180, if touch then 78 else 62
	local gap = touch and 116 or 98
	local go, goLabel = button(plate, "Ready", UDim2.new(0.5, -gap, 1, -14), UDim2.new(0, bw, 0, bh), "READY", T.green, touch and 32 or 28, V2(0.5, 1))
	local leave = button(plate, "Leave", UDim2.new(0.5, gap, 1, -14), UDim2.new(0, bw, 0, bh), "LEAVE", T.madder, touch and 32 or 28, V2(0.5, 1))

	local invite = W.box(plate, "Invite", UDim2.new(1, -8, 0, -8), UDim2.new(0, touch and 170 or 150, 0, touch and 46 or 38), T.teal, { anchor = V2(1, 1), corner = 10, z = 6, button = true })
	W.gradient(invite, T.teal, T.teal:Lerp(T.ink, 0.25), 90)
	W.stroke(invite, T.ink, W.OUTLINE)
	W.text(invite, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "+ INVITE", { font = T.title, size = touch and 24 or 21, alignX = CENTER, z = 8 })

	return {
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
		fullH = h,
		shortH = h - rowH - 8,
		width = w,
	}
end

-- "2/4 travellers  ·  setting out in 15  ·  1 ready"
function CaravanPanel.statusText(count, size, ready, timer, leaving)
	if leaving then
		return "Setting out..."
	end
	local who = string.format("%d/%d travellers", count, size)
	local t = if timer and timer >= 0 then string.format('setting out in <font color="#FFCC40">%d</font>', timer) else "waiting"
	return who .. "  ·  " .. t .. (if ready > 0 then string.format("  ·  %d ready", ready) else "")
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
end

return CaravanPanel
