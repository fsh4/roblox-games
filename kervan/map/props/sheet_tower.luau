local Region = require("../journey/Region")
local out = {}
for _, e in Region.props() do
	if e.kind == "Watchtower" then
		table.insert(out, { name = e.name, prop = e.k, w = 18, h = 30 })
	end
end
return out
