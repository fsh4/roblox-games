local Scale = {}

-- one UIScale for the whole HUD: designed at 1280x720, phones get a bump so touch targets stay big
function Scale.of(w, h, touch)
	local s = math.min(w / 1280, h / 720)
	if touch then
		s *= 1.4
	end
	return math.clamp(s, 0.7, 1.25)
end

return Scale
