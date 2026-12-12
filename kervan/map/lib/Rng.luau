local Rng = {}
Rng.__index = Rng

function Rng.new(seed)
	return setmetatable({ state = (seed or 1) % 2147483647 }, Rng)
end

function Rng:next()
	self.state = (self.state * 48271) % 2147483647
	return self.state / 2147483647
end

function Rng:range(a, b)
	return a + (b - a) * self:next()
end

function Rng:int(a, b)
	return math.floor(self:range(a, b + 1 - 1e-9))
end

function Rng:pick(list)
	return list[self:int(1, #list)]
end

return Rng
