local Scale = {}

local function base(w, h, touch)
	local s = math.min(w / 1280, h / 720)
	if touch then
		s *= 1.1
	end
	return math.clamp(s, 0.5, 1.25)
end

-- one UIScale for the whole HUD, designed at 1280x720. v10: phones get half again as much, so text and bars
-- stay readable on a landscape phone (about 0.64 there); tablets top out at 1.1.
function Scale.of(w, h, touch)
	if touch then
		return math.clamp(math.min(w / 1280, h / 720) * 1.5, 0.55, 1.1)
	end
	return base(w, h, false)
end

-- menus are read up close, so they get a little more room on phones, and always fit the screen height
function Scale.panel(w, h, touch, panelH)
	local s = base(w, h, touch) * (if touch then 1.45 else 1)
	return math.min(s, (h - 16) / panelH)
end

return Scale
