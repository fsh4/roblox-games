local Engine = require("./engine")
local World = require("./world")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local Bot = {}

function Bot.new(context, skill, touch)
	local bot = { ctx = context, skill = skill or 0.6, touch = touch, held = {}, rng = Engine.Random.new(context.player.UserId * 31), react = 0, steer = 0, pause = 0.5, leaps = 0 }
	bot.Run = World.module(context, "Run")
	bot.Menu = World.module(context, "UI.Menu")
	return bot
end

local function key(bot, name, on)
	if (bot.held[name] or false) ~= on then
		bot.held[name] = on
		World.key(bot.ctx, name, on)
	end
end

local function tap(bot)
	if bot.touch then
		World.touch(bot.ctx, "InputBegan", {}, 800, 200)
	else
		World.key(bot.ctx, "Space", true)
		World.key(bot.ctx, "Space", false)
	end
end

local function lean(bot, steer)
	if bot.touch then
		local wide = 844 * 0.055
		if not bot.finger then
			bot.finger = {}
			World.touch(bot.ctx, "InputBegan", bot.finger, 200, 250)
			World.touch(bot.ctx, "InputEnded", bot.finger, 200, 250)
			bot.finger = {}
			World.touch(bot.ctx, "InputBegan", bot.finger, 200, 250)
		end
		World.touch(bot.ctx, "InputChanged", bot.finger, 200 + steer * wide, 250)
	else
		key(bot, "A", steer < -0.25)
		key(bot, "D", steer > 0.25)
	end
end

local function wants(bot, sim)
	local rng, skill = bot.rng, bot.skill
	local road = sim.Road
	local u = if sim.Phase == "Drag" then sim.Mount.U else sim.U
	local want = 0
	if sim.Phase == "Drag" then
		local best, target = -1e9, nil
		for _, other in sim.Herd do
			if not other.Free and other.S > sim.Mount.S + 6 and (not target or other.S < target.S) then
				target = other
			end
		end
		for goal = -15, 15, 3 do
			local value = -math.abs(goal - u) * 0.05
			if target then
				value -= math.abs(goal - target.U) * 0.16
			end
			for i = 0, 1 do
				for _, item in road:items((sim.S // 200) + i) do
					local ahead = item.S - sim.S
					if not sim.Taken[item.Key] and ahead > -2 and ahead < 75 then
						if item.Kind == "Rock" and math.abs((if item.Move == "Car" then (sim.Road :: any).where(item, sim.Clock + ahead / 70) else item.U) - goal) < item.Half + 2 then
							value -= 5 * skill * (1.2 - ahead / 75)
						elseif item.Kind ~= "Rock" and item.Kind ~= "Ramp" and math.abs(item.U - goal) < 4 then
							value += 0.35
						end
					end
				end
			end
			if value > best then
				best, want = value, goal
			end
		end
	elseif sim.Lock then
		want = sim.Lock.U
	end
	want += (rng:NextNumber() - 0.5) * 10 * (1 - skill)
	local steer = math.clamp((want - u) / 4, -1, 1)
	return if math.abs(steer) < 0.25 then 0 else steer
end

function Bot.step(bot, dt)
	local Run, rng, skill = bot.Run, bot.rng, bot.skill
	if Run.State == "Run" then
		local sim = Run.now()
		bot.pause = 1.2
		if not sim or sim.Phase == "Over" then
			return
		end
		bot.react -= dt
		if bot.react <= 0 then
			bot.react = 0.12 + (1 - skill) * 0.5 * rng:NextNumber()
			lean(bot, wants(bot, sim))
		end
		if sim.Phase == "Aim" then
			if sim.T > 0.6 and math.abs(sim.Swing) < 0.9 - skill * 0.6 and rng:NextNumber() < dt * (0.8 + skill * 4) then
				tap(bot)
			end
			return
		end
		if sim.Phase == "Drag" and sim.Lock and rng:NextNumber() < dt * (1.2 + skill * 5) * (if sim.Mount.Age > 2.5 or sim.Grip < sim.Max * 0.6 then 1 else 0.15) then
			if math.abs(sim.Lock.U - sim.U) < 14 * skill + 4 then
				tap(bot)
				bot.leaps += 1
			end
		elseif sim.Phase == "Tumble" and sim.Lock and rng:NextNumber() < dt * (3 + skill * 6) then
			tap(bot)
		end
		return
	end
	if bot.touch then
		bot.finger = nil
	else
		key(bot, "A", false)
		key(bot, "D", false)
	end
	bot.pause -= dt
	if bot.pause > 0 or bot.idle then
		return
	end
	bot.pause = 0.8
	if Run.State == "Hub" then
		local character = bot.ctx.player.Character
		local body = character and character:FindFirstChild("HumanoidRootPart")
		if body and not body.Anchored and (body.CFrame.Position - Vector3.new(0, 3, 38)).Magnitude > 4 then
			character:PivotTo(CFrame.new(0, 3, 38))
			return
		end
		World.key(bot.ctx, "E", true)
		World.key(bot.ctx, "E", false)
	elseif Run.State == "Result" then
		if bot.ctx.player.PlayerGui.Tails.Result.Visible then
			World.button(bot.ctx, "Tails.Result." .. (bot.after or "Again"))
		else
			tap(bot)
			World.key(bot.ctx, "E", true)
			World.key(bot.ctx, "E", false)
		end
	elseif Run.State == "Follow" then
		bot.pause = 0.14
		tap(bot)
	end
end

return Bot
