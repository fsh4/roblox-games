local Scale = {}

-- one UIScale for the whole HUD: designed at 1280x720; phones stay compact (Dead Rails-sized), never below 0.5
function Scale.of(w, h, touch)
	local s = math.min(w / 1280, h / 720)
	if touch then
		s *= 1.1
	end
	return math.clamp(s, 0.5, 1.25)
end

-- menus are read up close, so they get a little more room on phones, and always fit the screen height
function Scale.panel(w, h, touch, panelH)
	local s = Scale.of(w, h, touch) * (if touch then 1.45 else 1)
	return math.min(s, (h - 16) / panelH)
end

return Scale
