--!nonstrict
local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local CAS = game:GetService("ContextActionService")
local me = Players.LocalPlayer
local Art = require(script.Parent.JarArt)
local Out = require(script.Parent.EventRunners)
local Pose = require(script.Parent.Pose)
local Beast = require(script.Parent.Beast)
local Audio = require(script.Parent.Sound)
local Net = require(script.Parent.Net)
local Signs = require(script.Parent.Signs)
local Theme = require(script.Parent.UI.Theme)
local Donation = require(script.Parent.UI.JarDonation)
local Events = require(script.Parent.UI.Events)
local Jar = {}
local site = Art.Site
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local Y = Vector3.yAxis
local function sat(x)
	return math.clamp(x, 0, 1)
end
local function ease(x)
	x = sat(x)
	return x * x * (3 - 2 * x)
end
local function tag(adornee)
	local board = Instance.new("BillboardGui")
	board.Name = "Pot"
	board.MaxDistance = 130
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.Size = UDim2.fromScale(11, 3.6)
	board.Adornee = adornee
	board.Parent = adornee
	Signs.line(board, 0, 0.36, Theme.White).Text = "Coin Jar"
	local many = Signs.line(board, 0.34, 0.42, Theme.Gold)
	local time = Signs.line(board, 0.74, 0.26, Theme.White)
	return board, many, time
end
local event
local function create(id)
	local folder = Instance.new("Folder")
	folder.Name = "JarFestival"
	folder.Parent = workspace
	local art = Art.create(folder)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CFrame = CFrame.new(site)
	anchor.Parent = folder
	local gui, many, time = tag(anchor)
	local cap = workspace:GetAttribute("JarGoal") or 1
	local total = workspace:GetAttribute("JarTotal") or 0
	return { id = id, folder = folder, art = art, gui = gui, many = many, time = time, cap = cap, shown = total / cap, toss = {}, rain = {}, pets = {} }
end
local function reset(t)
	if t.joints then
		Pose.apply(t.joints, {})
		t.joints = nil
	end
	for _, p in t.coin do
		p:Destroy()
	end
end
local function clean(e)
	for _, t in e.toss do
		reset(t)
	end
	for _, pet in e.pets do
		if pet.actor then
			pet.actor:free()
			pet.actor.Folder.Parent = nil
		end
	end
	e.art.shell:Destroy()
	e.art.pile:Destroy()
	e.folder:Destroy()
end
local function throw(e, t, f)
	local row = Art.sample(f)
	local user = Players:GetPlayerByUserId(t.uid)
	local char = user and user.Character
	local lift = row[1]
	local reach = row[2]
	local pose = {
		Root = C(0, lift, 0),
		Waist = A(-0.26 * math.sin(math.pi * sat(f / 16)) + 0.17 * lift, 0, 0),
		Neck = A(0.24, 0, 0),
	}
	for i, side in { "Right", "Left" } do
		local dir = if i == 1 then 1 else -1
		pose[side .. "Shoulder"] = A(reach, 0, -dir * 0.29)
		pose[side .. "Elbow"] = A(0.49 * (1 - sat(f / 14)), 0, 0)
		pose[side .. "Hip"] = A(0.38 * lift * dir, 0, 0)
		pose[side .. "Knee"] = A(-0.42 * math.abs(lift), 0, 0)
	end
	local blend = ease(f / 4) * (1 - ease((f - 24) / 10))
	for key, value in pose do
		pose[key] = CFrame.identity:Lerp(value, blend)
	end
	if char and char == t.char and user:GetAttribute("JarThrow") and f < 36 then
		if not t.joints then
			t.joints = Pose.joints(char)
			t.rig = Pose.own(t.joints)
		end
		Pose.apply(t.joints, pose)
	elseif t.joints then
		Pose.apply(t.joints, {})
		t.joints = nil
	end
	local hand = t.origin * Pose.grip(pose, t.rig)
	if f < 13 then
		t.from = hand
	end
	local u = row[3]
	local h = 9.52 * (1 + 0.25 * t.total / e.cap)
	local into = site + Y * (h - 0.55)
	local point = (t.from or hand):Lerp(into, 1 - (1 - u) ^ 2) + Y * row[4]
	if f > 42 then
		point = into - Y * (sat((f - 42) / 5) * 1.3)
	end
	if f < 47 then
		Art.place(t.coin, C(point) * A(0.16, math.pi / 2 + u * math.pi * 5, 0.25))
	elseif not t.hit then
		t.hit = true
		for _, p in t.coin do
			p.Transparency = 1
		end
		Audio.play("Coin", 1.17)
	end
	return row[5], row[6]
end
local herd = { "Dog", "Pig", "ArcticFox", "RedPanda", "Cat", "Raccoon", "Lion", "MoonWolf", "Tiger" }
local function prepare(e)
	local rand = Random.new(863)
	for i = 1, 18 do
		local x = (if i % 2 == 0 then 1 else -1) * (11 + ((i - 1) % 6) * 10 + rand:NextNumber(-3, 3))
		local z = 59 + math.floor((i - 1) / 6) * 42 + rand:NextNumber(0, 20)
		local dest = V(x, 0, z)
		e.pets[i] = { goal = dest, from = V(x * 1.35, 0, z + 26), delay = rand:NextNumber(0, 0.72), coins = {} }
		for j = 1, 3 do
			local c = Art.coin(e.folder)
			Art.place(c, C(0, -400, 0))
			local drop = { coin = c, at = dest + V((j - 2) * 1.7, 0.75, rand:NextNumber(-1.5, 1.5)), start = (j - 1) * 3 + i * 0.16, spin = i * 5 + j }
			table.insert(e.rain, drop)
			table.insert(e.pets[i].coins, drop)
		end
	end
end
local function finale(e, s, dt)
	if s < 0 then
		return
	end
	if not e.launched then
		e.launched = true
		Audio.play("Bell", 1.18)
		prepare(e)
	end
	local row = Art.sample(91 + s * 30)
	if s < 2 then
		Art.show(e.art, e.shown, row[7], 1 - 0.08 * math.sin(sat(s / 0.46) * math.pi), row[8])
	elseif e.art.shell.Parent then
		e.art.shell.Parent = nil
		e.art.pile.Parent = nil
	end
	e.gui.Enabled = e.gui.Enabled and s < 0.4
	local rain = s - 1.05
	if rain < 0 then
		return
	end
	for _, drop in e.rain do
		if drop.taken then
			continue
		end
		local t = rain - drop.start
		if t < 0 then
			continue
		end
		local u = sat(t / 1.12)
		local y = 64 * (1 - u * u) + math.abs(math.sin(math.max(0, t - 1.12) * 7)) * math.max(0, 2.4 - (t - 1.12) * 4)
		Art.place(drop.coin, C(drop.at + Y * y) * A(0, t * 3 + drop.spin, 0))
	end
	if rain < 10 then
		return
	end
	for i, pet in e.pets do
		local t = rain - 10 - pet.delay
		if t < 0 or pet.gone then
			continue
		end
		if not pet.actor then
			local b = Beast.new(herd[(i - 1) % #herd + 1], 1, e.folder)
			b:resize(3.1 / math.max(b.High, 1))
			b.Stroll = true
			b:fade(0, 1)
			pet.actor = b
		end
		local actor = pet.actor
		local point = pet.from:Lerp(pet.goal, sat(t / 1.16))
		local lane = pet.goal.X * 0.16 + (i % 3 - 1) * 1.3
		local heading = V(0, 0, -1)
		if t >= 1.16 then
			heading = V(2 * (lane - pet.goal.X) / pet.goal.Z, 0, -1).Unit
		end
		actor:pose(CFrame.lookAt(point, point + heading), if t < 1.16 then 22 else 38, 0, 0, dt)
		if t >= 1.06 then
			for j, drop in pet.coins do
				drop.taken = true
				local target = actor.Head.Position + V(0, 0.12 * (j - 1), 0) + heading * 1.1
				local u = ease((t - 1.06) / 0.32)
				Art.place(drop.coin, C(drop.at:Lerp(target, u) + Y * math.sin(math.pi * u) * 2) * A(0, t * 6, math.pi / 2))
			end
		end
		if t >= 1.48 then
			local pack = Instance.new("Model")
			pack.Name = "JarRunner"
			actor.Folder.Parent = pack
			for _, drop in pet.coins do
				for _, piece in drop.coin do
					piece.Parent = pack
				end
			end
			pack.Parent = workspace
			pet.gone = true
			pet.actor = nil
			local coins = pet.coins
			local start = workspace:GetServerTimeNow() - (t - 1.48)
			Out.add(pack, pet.goal, start, 60 + i % 6 * 4, lane, function(cf, delta, age, speed)
				actor:pose(cf, speed, 0, 0, delta)
				for j, drop in coins do
					local pos = actor.Head.Position + Y * (0.12 * (j - 1)) + cf.LookVector * 1.1
					Art.place(drop.coin, C(pos) * A(0, (age + 1.48) * 6, math.pi / 2))
				end
			end, function()
				actor:free()
				actor.Folder.Parent = nil
				pack:Destroy()
			end)
		end
	end
end
local function step(dt)
	local id = workspace:GetAttribute("JarId")
	if event and event.id ~= id then
		clean(event)
		event = nil
	end
	if not id then
		return
	end
	if not event then
		event = create(id)
	end
	local e = event
	local now = workspace:GetServerTimeNow()
	local total = workspace:GetAttribute("JarTotal") or 0
	local close = workspace:GetAttribute("JarLaunch")
	local hop, stretch = 0, 1
	local waiting = false
	for i = #e.toss, 1, -1 do
		local t = e.toss[i]
		local f = (now - t.start) * 30
		if f >= 65 then
			reset(t)
			table.remove(e.toss, i)
		else
			local h, k = throw(e, t, f)
			if h > hop then
				hop, stretch = h, k
			end
			if f < 42 and t.total == total then
				waiting = true
			end
		end
	end
	if not waiting then
		e.shown += (total / e.cap - e.shown) * math.min(1, dt * 9)
	end
	e.gui.StudsOffsetWorldSpace = Y * (11.7 + 2.4 * e.shown + hop)
	local sec = math.max(0, math.ceil((workspace:GetAttribute("JarEnds") or 0) - now))
	e.gui.Enabled = Events.Place ~= "Ride"
	e.many.Text = math.floor(total / e.cap * 100) .. "%"
	e.time.Text = string.format("%d:%02d", sec // 60, sec % 60)
	if close and now >= close then
		finale(e, now - close, dt)
	else
		Art.show(e.art, e.shown, hop, stretch, 0)
	end
end
function Jar.start()
	Donation.start()
	local function lock()
		local on = me:GetAttribute("PetThrow") or me:GetAttribute("JarThrow")
		if on then
			CAS:BindActionAtPriority("PawThrowLock", function()
				return Enum.ContextActionResult.Sink
			end, false, 4000, unpack(Enum.PlayerActions:GetEnumItems()))
		else
			CAS:UnbindAction("PawThrowLock")
		end
	end
	for _, key in { "PetThrow", "JarThrow" } do
		me:GetAttributeChangedSignal(key):Connect(lock)
	end
	lock()
	Net.on("JarToss", function(id, uid, origin, start, total)
		if workspace:GetAttribute("JarId") ~= id then
			return
		end
		if not event then
			event = create(id)
		end
		if event.id ~= id then
			return
		end
		local user = Players:GetPlayerByUserId(uid)
		table.insert(event.toss, { uid = uid, char = user and user.Character, origin = origin, start = start, total = total, coin = Art.coin(event.folder) })
	end)
	RS.PreSimulation:Connect(step)
end
return Jar
