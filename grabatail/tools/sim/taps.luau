local process = require("@lune/process")
local World = require("./world")
local Engine = World.Engine
local mode, seedwait = process.args[1] or "none", tonumber(process.args[2]) or 0
World.load("build/game.rbxl", { 844, 390 }, true)
World.boot()
World.run(0.3 + seedwait)
local p = World.join(1, "Farx")
World.run(2.5)
local ctx = World.client(p)
local Run, Pointer, Input = World.module(ctx, "Run"), World.module(ctx, "UI.Pointer"), World.module(ctx, "Input")
World.run(2)
World.within(ctx, function() Run.begin(1) end)
World.run(12, 30, function() return Run.State ~= "Run" end)
World.run(6, 60, function() local s = Run.now() return not (s.Phase == "Aim" and s.T > 1 and math.abs(s.Swing) < 0.2) end)
World.within(ctx, Input.press)
local t, taps, dead, next_, phase, deadT, last = 0, 0, 0, 0.5, "", 0, {}
local key = ({ left = "A", right = "D" })[mode]
if key then World.key(ctx, key, true) end
World.run(60, 30, function()
	t += 1/30
	local s = Run.now()
	if not s or Run.State ~= "Run" then return false end
	if s.Phase ~= phase then
		table.insert(last, string.format("%.1f %s p=%s grip%.0f%%", t, s.Phase, tostring(Pointer.on()), s.Grip / s.Max * 100))
		phase = s.Phase
	end
	if mode == "weave" and math.floor(t * 30) % 45 == 0 then
		local a = math.floor(t * 30) // 45 % 2 == 0
		World.key(ctx, "A", a) World.key(ctx, "D", not a)
	end
	if mode == "away" and s.Phase == "Drag" then
		local l = s.Lock
		local a = not l or l.U < s.U
		if l and math.abs(l.U - s.U) < 14 then World.key(ctx, "D", a and true) World.key(ctx, "A", not a) else World.key(ctx, "D", false) World.key(ctx, "A", false) end
	end
	if s.Phase == "Over" then table.insert(last, string.format("%.1f OVER at %d m", t, s.S)) return false end
	if t > next_ and (s.Phase == "Drag" or s.Phase == "Tumble") and s.Cool <= 0 then
		next_ = t + (if s.Phase == "Tumble" then 0.35 else 1)
		local ph, cool, g = s.Phase, s.Cool, s.Grip
		World.within(ctx, Input.press)
		taps += 1
		if s.Phase == ph and s.Cool == cool and not s.Due then
			dead += 1
			table.insert(last, string.format("%.1f DEAD TAP in %s pointer=%s", t, ph, tostring(Pointer.on())))
		end
	end
	return nil
end)
print(mode, "taps", taps, "dead", dead)
for i, r in last do if i < 45 then print("  ", r) end end
print("problems", World.problems())
