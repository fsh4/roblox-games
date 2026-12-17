local E = require(if script then script.Parent.Env else "./Env")
local T = require(if script then script.Parent.Theme else "./Theme")
local W = require(if script then script.Parent.Widgets else "./Widgets")

local UDim2 = E.UDim2
local V2 = E.Vector2.new

-- the plate you see while standing on a caravan carpet: who is in, the timer, READY and LEAVE
local CaravanPanel = {}

local function button(parent, name, x, text, color, big)
	local b = W.box(parent, name, UDim2.new(0.5, x, 1, -14), UDim2.new(0, big and 200 or 150, 0, big and 76 or 52), color, { anchor = V2(0.5, 1), corner = 12, z = 6, button = true })
	W.gradient(b, color, color:Lerp(T.ink, 0.25), 90)
	W.stroke(b, T.ink, W.OUTLINE)
	W.trim(b, 3, 9, 7, T.brassLight)
	W.text(b, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), text, { font = T.title, size = big and 32 or 26, alignX = E.Enum.TextXAlignment.Center, z = 8 })
	return b
end

-- touch: bigger READY / LEAVE so they stay thumb-sized after the phone HUD scale
function CaravanPanel.build(parent, touch)
	local plate = W.wood(parent, "CaravanPanel", UDim2.new(0.5, 0, 1, -18), UDim2.new(0, touch and 500 or 420, 0, touch and 190 or 158), { anchor = V2(0.5, 1), corner = 14, z = 5 })
	local title = W.text(plate, "Title", UDim2.new(0, 0, 0, 10), UDim2.new(1, 0, 0, 36), "CARAVAN 1", { font = T.title, size = 32, alignX = E.Enum.TextXAlignment.Center, color = T.gold, z = 7 })
	local status = W.text(plate, "Status", UDim2.new(0, 0, 0, 48), UDim2.new(1, 0, 0, 28), "", { font = T.label, size = touch and 22 or 20, alignX = E.Enum.TextXAlignment.Center, z = 7, rich = true })
	local gap = touch and 110 or 84
	local ready = button(plate, "Ready", -gap, "READY", T.green, touch)
	local leave = button(plate, "Leave", gap, "LEAVE", T.madder, touch)
	-- a caravan is better with friends: the invite sits on the plate's top edge, where the party is formed
	local invite = W.box(plate, "Invite", UDim2.new(1, -8, 0, -8), UDim2.new(0, touch and 170 or 150, 0, touch and 46 or 38), T.teal, { anchor = V2(1, 1), corner = 10, z = 6, button = true })
	W.gradient(invite, T.teal, T.teal:Lerp(T.ink, 0.25), 90)
	W.stroke(invite, T.ink, W.OUTLINE)
	W.text(invite, "Label", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "+ INVITE", { font = T.title, size = touch and 24 or 21, alignX = E.Enum.TextXAlignment.Center, z = 8 })
	return { plate = plate, title = title, status = status, ready = ready, leave = leave, invite = invite }
end

-- "2/4 travellers  ·  setting out in 15"
function CaravanPanel.statusText(count, size, ready, timer, leaving)
	if leaving then
		return "Setting out..."
	end
	local who = string.format("%d/%d travellers", count, size)
	local t = if timer and timer >= 0 then string.format('setting out in <font color="#FFCC40">%d</font>', timer) else "waiting"
	return who .. "  ·  " .. t .. (if ready > 0 then string.format("  ·  %d ready", ready) else "")
end

return CaravanPanel
