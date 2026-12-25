--!strict
local Ease = {}
Ease.__index = Ease

local RATES = { 0.45, 0.5, 0.57, 0.66, 0.76, 0.87 }
local LOOK, NEAR, EXTRA = 0.7, 12, 0.12
local RUNS = 6

export type View = { Phase: string, Cool: number, T: number, Side: number? }
export type Ease = typeof(setmetatable({} :: { Done: number, Look: number, On: boolean, Air: boolean }, Ease))

function Ease.new(): Ease
	return setmetatable({ Done = 0, Look = 0, On = false, Air = false }, Ease)
end

function Ease.start(self: Ease, runs: number)
	self.Done = if runs >= RUNS then #RATES else self.Done
	self.Look, self.On, self.Air = 0, false, false
end

function Ease.step(self: Ease, view: View, dt: number): number?
	local base = RATES[self.Done + 1]
	local want: number? = nil
	if view.Phase == "Leap" and base then
		self.Air = true
		want = base
	elseif self.Air and view.Phase ~= "Leap" then
		self.Air = false
		self.Done += 1
		self.Look = 0
	elseif base and view.Phase == "Drag" and view.Cool == 0 and view.T > 1 and view.Side and view.Side < NEAR and self.Look < LOOK then
		self.Look += dt
		want = math.min(1, base + EXTRA)
	end
	if want then
		self.On = true
	elseif self.On then
		self.On = false
		return 1
	end
	return want
end

return Ease
