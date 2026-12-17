local Scale = {}

local function base(w, h, touch)
	local s = math.min(w / 1280, h / 720)
	if touch then
		s *= 1.1
	end
	return math.clamp(s, 0.5, 1.25)
end

-- one UIScale for the whole HUD, designed at 1280x720. Phones get 1.4x, so text stays readable on a landscape
-- phone (about 0.58 there: 22-unit text = 13 pt); tablets top out at 1.05.
function Scale.of(w, h, touch)
	if touch then
		return math.clamp(math.min(w / 1280, h / 720) * 1.4, 0.52, 1.05)
	end
	return base(w, h, false)
end

-- menus are read up close, so they get a little more room on phones, and always fit the screen height
function Scale.panel(w, h, touch, panelH, panelW)
	local s = base(w, h, touch) * (if touch then 1.45 else 1)
	s = math.min(s, (h - 16) / panelH)
	return if panelW then math.min(s, (w - 24) / panelW) else s
end

return Scale
