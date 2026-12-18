local Scale = {}

Scale.DESIGN_W = 1280
Scale.DESIGN_H = 720
Scale.PC_MAX = 1.15
Scale.TOUCH_MAX = 1.05
Scale.PHONE_SHORT = 420 -- short screen side (points) up to which a touch screen is a phone
Scale.TABLET_SHORT = 720 -- and from which it is a tablet

local function fit(w, h)
	return math.min(w / Scale.DESIGN_W, h / Scale.DESIGN_H)
end

-- how much a touch screen enlarges the design: the full boost on a phone, none on a tablet, smooth in between
function Scale.touchBoost(w, h, boost)
	local t = math.clamp((math.min(w, h) - Scale.PHONE_SHORT) / (Scale.TABLET_SHORT - Scale.PHONE_SHORT), 0, 1)
	return boost + (1 - boost) * t
end

-- one UIScale for the whole HUD, designed at 1280x720. Phones get 1.4x, so text stays readable on a landscape
-- phone (about 0.58 there: 22-unit text = 13 pt); tablets and big monitors keep the design size, so menus do not
-- swallow the screen.
function Scale.of(w, h, touch)
	if touch then
		return math.clamp(fit(w, h) * Scale.touchBoost(w, h, 1.4), 0.52, Scale.TOUCH_MAX)
	end
	return math.clamp(fit(w, h), 0.5, Scale.PC_MAX)
end

-- menus are read up close, so they get a little more room on phones, and always fit the screen height
function Scale.panel(w, h, touch, panelH, panelW)
	local s = if touch then math.clamp(fit(w, h) * Scale.touchBoost(w, h, 1.7), 0.5, Scale.TOUCH_MAX) else math.clamp(fit(w, h), 0.5, Scale.PC_MAX)
	s = math.min(s, (h - 16) / panelH)
	return if panelW then math.min(s, (w - 24) / panelW) else s
end

return Scale
