-- The lobby shop scene. Walking up to the SUPPLIES stall makes Yusuf the merchant pop up from behind his
-- counter (wave, smile, a short line in the subtitle pill at the bottom of the screen); stepping in front of
-- the counter opens his window: the camera looks straight at the stall from the front, framed to the left of
-- the Supplies panel. The eight goods sit on the shelves behind him; pick one and he walks over, takes it
-- down and sets it on the brass tray in the middle of the counter, where it turns slowly, a bit bigger, with a
-- gold outline; whatever was there before floats back to its shelf. A purchase gets a cheer, a shrug if you
-- can't pay. Everything here is local: each player raises their own merchant; the server only sells.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Shop = require(Shared.Shop)
local ShopPanel = require(Shared.Ui.ShopPanel)
local Scale = require(Shared.Ui.Scale)
local HudController = require(script.Parent.HudController)
local MerchantFace = require(script.Parent.MerchantFace)
local MerchantRig = require(script.Parent.MerchantRig)
local SoundController = require(script.Parent.SoundController)
local OutfitController = require(script.Parent.OutfitController)
local Showroom = require(script.Parent.Showroom)

local player = Players.LocalPlayer

local ShopController = {}

-- Roblox-owned R15 emotes (usable in any experience)
ShopController.ANIMS = {
	idle = "rbxassetid://507766388",
	wave = "rbxassetid://507770239",
	cheer = "rbxassetid://507770677",
	point = "rbxassetid://507770453",
	laugh = "rbxassetid://507770818",
	walk = "rbxassetid://507777826",
}

local merchant, root, hum, spot, station, items, display
local shownCF, hiddenCF
local face
local tracks = {}
local homeFace, homeTracks -- the stall Yusuf; face / tracks point at the showroom copy while it is shown
local state = "hidden" -- hidden | rising | up | scene | lowering
local index = 1
local tab = "Supplies"
local refs
local remotes
local typing = 0
local react = 0
local cooldownAway = false
local gui
local rig
local sparkle
local job = 0
local prevFov
-- where he stands and faces, in his own home frame (shownCF): x along the counter, +z toward the shelves
local mv = { pos = Vector3.zero, yaw = 0, toPos = Vector3.zero, toYaw = 0, walking = false }
local WALK_SPEED = 9
local TURN_SPEED = 9
local TRAY_SCALE = 1.3
local HAND_SCALE = 1.15

local function hrp()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local controlsCache
local function controls()
	if controlsCache ~= nil then
		return controlsCache or nil
	end
	local ps = player:FindFirstChild("PlayerScripts")
	local pmod = ps and ps:FindFirstChild("PlayerModule")
	local ok, pm = pcall(function()
		return pmod and require(pmod)
	end)
	controlsCache = (ok and pm and pm:GetControls()) or false
	return controlsCache or nil
end

local function play(name, fade)
	local t = tracks[name]
	if t then
		t:Play(fade or 0.2)
	end
end

local function loadTracks()
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	for name, id in ShopController.ANIMS do
		local a = Instance.new("Animation")
		a.AnimationId = id
		local ok, t = pcall(animator.LoadAnimation, animator, a)
		if ok then
			t.Priority = if name == "idle" then Enum.AnimationPriority.Idle elseif name == "walk" then Enum.AnimationPriority.Movement else Enum.AnimationPriority.Action
			t.Looped = name == "idle" or name == "walk"
			tracks[name] = t
		end
	end
end

-- in the scene his line types out in the subtitle pill under him while his jaw moves
local sub
local subTicket = 0
local SCENE_SUB = UDim2.new(0.3, 0, 1, -36)
local subScale -- UIScale of the subtitle layer
local placeSub -- keeps the scene subtitle inside the free part of the screen
local CALL_SUB = UDim2.new(0.5, 0, 1, -120)
local function say(text)
	typing += 1
	local my = typing
	if not sub then
		return
	end
	subTicket += 1
	sub.pill.Position = SCENE_SUB
	if placeSub then
		placeSub()
	end
	sub.pill.Visible = true
	sub.pill.BackgroundTransparency = 0.25
	sub.text.TextTransparency = 0
	face:Talk(true)
	task.spawn(function()
		for i = 1, #text, 2 do
			if typing ~= my then
				return
			end
			sub.text.Text = ShopPanel.subtitleText("Yusuf", string.sub(text, 1, i))
			task.wait(0.04)
		end
		sub.text.Text = ShopPanel.subtitleText("Yusuf", text)
		if typing == my then
			task.wait(0.15)
			face:Talk(false)
		end
	end)
end

-- outside the scene he calls out through the same pill, centred, fading in and out
local function shout(text)
	if not sub then
		return
	end
	face:Talk(true)
	task.delay(math.min(2.5, #text * 0.03), function()
		face:Talk(false)
	end)
	subTicket += 1
	local my = subTicket
	typing += 1
	sub.text.Text = ShopPanel.subtitleText("Yusuf", text)
	sub.pill.Position = CALL_SUB
	sub.max.MaxSize = Vector2.new(4000, 4000)
	sub.pill.Visible = true
	sub.pill.BackgroundTransparency = 1
	sub.text.TextTransparency = 1
	TweenService:Create(sub.pill, TweenInfo.new(0.2), { BackgroundTransparency = 0.25 }):Play()
	TweenService:Create(sub.text, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
	task.delay(3.6, function()
		if subTicket ~= my then
			return
		end
		TweenService:Create(sub.pill, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
		local tw = TweenService:Create(sub.text, TweenInfo.new(0.35), { TextTransparency = 1 })
		tw:Play()
		tw.Completed:Wait()
		if subTicket == my then
			sub.pill.Visible = false
		end
	end)
end

local function puff()
	local a = Instance.new("Attachment")
	a.WorldPosition = spot.Position + Vector3.new(0, 0.6, 0)
	a.Parent = Workspace.Terrain
	local p = Instance.new("ParticleEmitter")
	p.Texture = "rbxasset://textures/particles/smoke_main.dds"
	p.Color = ColorSequence.new(Color3.fromRGB(226, 190, 134))
	p.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.2) })
	p.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	p.Lifetime = NumberRange.new(0.5, 0.9)
	p.Speed = NumberRange.new(3, 6)
	p.SpreadAngle = Vector2.new(80, 80)
	p.Rate = 0
	p.Parent = a
	p:Emit(14)
	task.delay(1.5, function()
		a:Destroy()
	end)
end

local function rise()
	state = "rising"
	mv.pos, mv.toPos, mv.yaw, mv.toYaw = Vector3.zero, Vector3.zero, 0, 0
	puff()
	SoundController.play("pop", 0.5)
	root.CFrame = hiddenCF
	local tw = TweenService:Create(root, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = shownCF })
	tw:Play()
	face:Set("surprise")
	task.delay(0.35, function()
		face:Set("happy")
		play("wave")
	end)
	tw.Completed:Wait()
	if state == "rising" then
		state = "up"
		shout(Shop.line("hello"))
		task.delay(1.2, function()
			face:Set("smile")
		end)
	end
end

local function lower()
	state = "lowering"
	face:Set("smile")
	local tw = TweenService:Create(root, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = hiddenCF })
	tw:Play()
	tw.Completed:Wait()
	if state == "lowering" then
		state = "hidden"
	end
end

-- camera: straight in front of the stall, looking along the stall's axis; moved sideways (not turned) so the
-- whole stall - shelves, merchant and tray - sits in the free part of the screen left of the panel
local SCENE_FOV = 24 -- narrow lens from further back: the sideways shift reads as straight-on
local function freePart()
	local vs = Workspace.CurrentCamera.ViewportSize
	if refs and refs.panel and refs.panel.AbsoluteSize.X > 0 then
		return math.clamp((refs.panel.AbsolutePosition.X + gui.AbsolutePosition.X) / vs.X, 0.3, 1)
	end
	return 0.62
end

function placeSub()
	if not sub or not subScale then
		return
	end
	local free = freePart()
	local sg = sub.pill:FindFirstAncestorOfClass("ScreenGui")
	local width = if sg then sg.AbsoluteSize.X else Workspace.CurrentCamera.ViewportSize.X
	sub.pill.Position = UDim2.new(free / 2, 0, 1, -36)
	sub.max.MaxSize = Vector2.new(math.max(220, width * free / subScale.Scale - 90), 4000)
end

local function sceneCF()
	local cam = Workspace.CurrentCamera
	local vs = cam.ViewportSize
	local tanV = math.tan(math.rad(SCENE_FOV) / 2)
	local tanH = tanV * vs.X / math.max(vs.Y, 1)
	local free = freePart()
	local fwd = shownCF.LookVector -- toward the buyer
	local camRight = -shownCF.RightVector
	local centre = (shownCF * CFrame.new(0, 0, -0.6)).Position
	centre = Vector3.new(centre.X, (display and display.Position.Y or centre.Y) + 2.4, centre.Z)
	local dist = math.max(8.2 / (tanH * free), 3.4 / tanV)
	local shift = (1 - free) * dist * tanH
	local aim = centre + camRight * shift
	return CFrame.lookAt(aim + fwd * dist + Vector3.new(0, dist * 0.03, 0), aim)
end

local function setHud(sceneOn)
	if HudController.gui then
		HudController.gui.Enabled = not sceneOn
	end
	gui.Enabled = sceneOn
end

local function buildGui()
	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	gui = Instance.new("ScreenGui")
	gui.Name = "KervanShop"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")
	local layer = Instance.new("Frame")
	layer.Name = "Root"
	layer.BackgroundTransparency = 1
	layer.Parent = gui
	local ui = Instance.new("UIScale")
	ui.Parent = layer
	local function fit()
		local sz = gui.AbsoluteSize
		local sc = ShopPanel.scale(Scale.of(sz.X, sz.Y, touch), sz.X, sz.Y, touch)
		ui.Scale = sc
		layer.Size = UDim2.fromScale(1 / sc, 1 / sc)
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	refs = ShopPanel.build(layer, touch, Shop.ITEMS)

	local sg = Instance.new("ScreenGui")
	sg.Name = "KervanSubtitle"
	sg.ResetOnSpawn = false
	sg.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	sg.DisplayOrder = 4
	sg.Parent = gui.Parent
	local sl = Instance.new("Frame")
	sl.BackgroundTransparency = 1
	sl.Parent = sg
	local su = Instance.new("UIScale")
	subScale = su
	su.Parent = sl
	local function fit2()
		local sz = sg.AbsoluteSize
		local sc = Scale.of(sz.X, sz.Y, touch)
		su.Scale = sc
		sl.Size = UDim2.fromScale(1 / sc, 1 / sc)
	end
	fit2()
	sg:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit2)
	sub = ShopPanel.subtitle(sl, touch)
	sub.pill.Position = CALL_SUB
	sub.max.MaxSize = Vector2.new(4000, 4000)
end

local function refresh()
	ShopPanel.fill(refs, Shop.ITEMS, index, function(id)
		return player:GetAttribute("Has_" .. id) or 0
	end, Shop.MAX_EACH, player:GetAttribute("Silver") or 0)
end

local setTab
local fetch
local function showItem(i, quiet)
	index = (i - 1) % #Shop.ITEMS + 1
	react += 1
	refresh()
	if not quiet then
		SoundController.play("click", 0.45)
	end
	task.spawn(fetch, Shop.ITEMS[index].id)
end

local function hideCharacter(on)
	local c = player.Character
	if not c then
		return
	end
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = if on then 1 else 0
		end
	end
end

local exitScene

-- Yusuf reacts to a line kind (Shop.LINES): the words, a face, a gesture
local function sayKind(k)
	if state ~= "scene" then
		return
	end
	react += 1
	local my = react
	local good = k == "outfit" or k == "take" or k == "classes" or k == "camels"
	face:Set(if good then "happy" elseif k == "poor" then "sad" else "surprise")
	if k == "outfit" then
		play(if math.random() < 0.5 then "cheer" else "laugh")
		Showroom.celebrate()
	elseif k == "take" then
		play("cheer")
		Showroom.celebrate()
	elseif k == "classes" or k == "camels" then
		play("wave")
	end
	say(Shop.line(k))
	task.delay(1.7, function()
		if react == my and state == "scene" then
			face:Set("smile")
		end
	end)
end

-- Yusuf presents the tile that came onto the showroom table
local function sayItem(e)
	local line = e and Shop.ITEM_LINES[e.id]
	if state ~= "scene" or not line or not Showroom.active() then
		return
	end
	react += 1
	local my = react
	local rare = e.price and e.price >= 1000
	face:Set(if rare then "surprise" else "happy")
	play(if rare then "cheer" else "point")
	say(line)
	task.delay(1.8, function()
		if react == my and state == "scene" then
			face:Set("smile")
		end
	end)
end

local function useActor(stage)
	if stage and Showroom.face then
		face, tracks = Showroom.face, Showroom.tracks
	else
		face, tracks = homeFace, homeTracks
	end
end

local function snapCamera()
	local cam = Workspace.CurrentCamera
	if cam.CameraType == Enum.CameraType.Scriptable then
		cam.CFrame = if Showroom.active() then Showroom.camera(SCENE_FOV, freePart()) else sceneCF()
	end
end

function setTab(name, quiet)
	if name == tab then
		return
	end
	tab = name
	ShopPanel.setTab(refs, name)
	if not quiet then
		SoundController.play("click", 0.45)
	end
	if name == "Supplies" then
		OutfitController.show(nil)
		if Showroom.active() then
			typing += 1
			Showroom.fade(function()
				Showroom.close()
				useActor(false)
				snapCamera()
				if tab == "Supplies" and state == "scene" then
					say(Shop.line("browse"))
				end
			end)
		end
		return
	end
	if state ~= "scene" then
		OutfitController.show(name)
		return
	end
	typing += 1
	Showroom.fade(function()
		if tab ~= name or state ~= "scene" then
			return
		end
		Showroom.open(name)
		useActor(true)
		OutfitController.show(name)
		snapCamera()
		local my = react
		task.delay(0.35, function()
			if react == my and tab == name then
				sayKind(if name == "Classes" then "classes" else "camels")
				local e = OutfitController.current()
				task.delay(2.6, function()
					if tab == name and state == "scene" and react == my + 1 then
						sayItem(e)
					end
				end)
			end
		end)
	end)
end

local function cycleTab(dir)
	local i = table.find(ShopPanel.TABS, tab) or 1
	setTab(ShopPanel.TABS[(i - 1 + dir) % #ShopPanel.TABS + 1])
end

local function bindKeys()
	local cols = 4
	ContextActionService:BindActionAtPriority("ShopNav", function(_, st, input)
		if st ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		local k = input.KeyCode
		if k == Enum.KeyCode.Tab or k == Enum.KeyCode.ButtonR1 then
			cycleTab(1)
			return Enum.ContextActionResult.Sink
		elseif k == Enum.KeyCode.ButtonL1 then
			cycleTab(-1)
			return Enum.ContextActionResult.Sink
		elseif k == Enum.KeyCode.Backspace or k == Enum.KeyCode.Q or k == Enum.KeyCode.ButtonB then
			exitScene()
			return Enum.ContextActionResult.Sink
		end
		local outfit = tab ~= "Supplies"
		local function go(d)
			if outfit then
				OutfitController.move(d)
			else
				showItem(index + d)
			end
		end
		if k == Enum.KeyCode.Return or k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonA then
			if outfit then
				OutfitController.confirm()
			else
				ShopController.buy()
			end
			return Enum.ContextActionResult.Sink
		end
		if k == Enum.KeyCode.Left or k == Enum.KeyCode.A or k == Enum.KeyCode.DPadLeft then
			go(-1)
		elseif k == Enum.KeyCode.Right or k == Enum.KeyCode.D or k == Enum.KeyCode.DPadRight then
			go(1)
		elseif k == Enum.KeyCode.Up or k == Enum.KeyCode.W or k == Enum.KeyCode.DPadUp then
			go(-cols)
		elseif k == Enum.KeyCode.Down or k == Enum.KeyCode.S or k == Enum.KeyCode.DPadDown then
			go(cols)
		elseif k == Enum.KeyCode.Backspace or k == Enum.KeyCode.Q or k == Enum.KeyCode.ButtonB then
			exitScene()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.A, Enum.KeyCode.D, Enum.KeyCode.W, Enum.KeyCode.S, Enum.KeyCode.Return, Enum.KeyCode.E, Enum.KeyCode.Backspace, Enum.KeyCode.Q, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight, Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.Tab, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1)
end

-- the goods: on their shelf, in his hand, on the tray, or floating back home
local goods = {} -- id -> { m, home, where, scale, h, fly }
local function findGoods()
	local lobby = Workspace:FindFirstChild("Lobby")
	local folder = lobby and lobby:FindFirstChild("ShopGoods", true)
	if not folder then
		return
	end
	for _, m in folder:GetChildren() do
		local id = m:GetAttribute("Item")
		if m:IsA("Model") and id and not (goods[id] and goods[id].m == m) then
			goods[id] = { m = m, home = m:GetPivot(), where = "home", scale = 1, h = m:GetExtentsSize().Y, hl = m:FindFirstChildOfClass("Highlight"), spin = 0 }
		end
	end
end

local function sendHome(g)
	if g.where == "home" or g.where == "fly" then
		return
	end
	g.where = "fly"
	g.fly = { from = g.m:GetPivot(), fromScale = g.scale, t = 0 }
end

local function yawTo(dir: Vector3)
	return math.atan2(-dir.X, -dir.Z)
end

local function angleDiff(a, b)
	return (b - a + math.pi) % (2 * math.pi) - math.pi
end

local function waitFor(my, cond, timeout)
	local t = 0
	while job == my and not cond() and t < (timeout or 4) do
		t += task.wait()
	end
	return job == my
end

local function walkTo(target: Vector3, my)
	local d = target - mv.pos
	if d.Magnitude > 0.3 then
		mv.toYaw = yawTo(d)
		waitFor(my, function()
			return math.abs(angleDiff(mv.yaw, mv.toYaw)) < 0.5
		end, 0.6)
	end
	mv.toPos = target
	return waitFor(my, function()
		return (mv.pos - target).Magnitude < 0.05
	end)
end

local function faceTo(yaw, my)
	mv.toYaw = yaw
	return waitFor(my, function()
		return math.abs(angleDiff(mv.yaw, yaw)) < 0.08
	end, 1)
end

-- Yusuf takes the item down from its shelf and sets it on the tray; anything else out goes back home
function fetch(id)
	job += 1
	local my = job
	findGoods()
	local g = goods[id]
	if not g or not rig then
		return
	end
	for oid, o in goods do
		if oid ~= id then
			sendHome(o)
		end
	end
	if g.where == "tray" then
		return
	end
	if g.where ~= "hand" then
		if g.where == "fly" then
			g.where = "home"
			g.fly = nil
			g.scale = 1
		end
		rig:Pose("rest", 0.2)
		local at = shownCF:PointToObjectSpace(g.home.Position)
		local high = at.Y > 2.2
		if not walkTo(Vector3.new(math.clamp(at.X * 0.72, -4, 4), 0, 0.4), my) then
			return
		end
		if not faceTo(math.pi, my) then
			return
		end
		rig:Pose(if high then "reachHigh" else "reachLow", 0.25)
		task.wait(0.32)
		if job ~= my then
			rig:Pose("rest", 0.3)
			return
		end
		g.where = "hand"
		SoundController.play("click", 0.3)
		rig:Pose("hold", 0.3)
		task.wait(0.15)
	end
	if not walkTo(Vector3.new(0, 0, -0.5), my) then
		return
	end
	if not faceTo(0, my) then
		return
	end
	rig:Pose("place", 0.25)
	task.wait(0.3)
	if job ~= my then
		return
	end
	g.where = "tray"
	g.spin = 0
	SoundController.play("pop", 0.25)
	rig:Pose("present", 0.3)
	face:Set("happy")
	task.wait(0.7)
	if job == my then
		rig:Pose("rest", 0.4)
		face:Set("smile")
		walkTo(Vector3.zero, my)
		faceTo(0, my)
	end
end

-- back to his trap door, empty-handed
local function goHome()
	job += 1
	local my = job
	for _, g in goods do
		sendHome(g)
	end
	rig:Pose("rest", 0.3)
	walkTo(Vector3.zero, my)
	faceTo(0, my)
end

local function stepGoods(dt, t)
	local hand = merchant and merchant:FindFirstChild("RightHand")
	local scene = state == "scene"
	for _, g in goods do
		local m = g.m
		if not m.Parent then
			continue
		end
		local want, cf = 1, g.home
		if g.where == "hand" and hand then
			want = HAND_SCALE
			local p = hand.Position - Vector3.new(0, g.h * g.scale * 0.45, 0)
			cf = CFrame.new(p) * root.CFrame.Rotation
		elseif g.where == "tray" and display then
			want = TRAY_SCALE
			g.spin += dt * 0.9
			cf = display.CFrame * CFrame.new(0, 0.06 + 0.05 * math.sin(t * 2.2), 0) * CFrame.Angles(0, math.sin(g.spin) * 0.9, 0)
		elseif g.where == "fly" and g.fly then
			local f = g.fly
			f.t = math.min(1, f.t + dt / 0.5)
			local e = f.t * f.t * (3 - 2 * f.t)
			local p = f.from.Position:Lerp(g.home.Position, e) + Vector3.new(0, math.sin(e * math.pi) * 1.4, 0)
			cf = CFrame.new(p) * f.from.Rotation:Lerp(g.home.Rotation, e)
			want = f.fromScale + (1 - f.fromScale) * e
			if f.t >= 1 then
				g.where, g.fly = "home", nil
				cf, want = g.home, 1
			end
		end
		if math.abs(want - g.scale) > 0.002 then
			g.scale += (want - g.scale) * (if g.where == "fly" then 1 else math.min(1, dt * 8))
			pcall(m.ScaleTo, m, g.scale * 1)
		end
		m:PivotTo(cf)
		if g.hl then
			local on = g.where == "tray" or g.where == "hand"
			g.hl.Enabled = scene
			g.hl.OutlineColor = if on then Color3.fromRGB(246, 210, 122) else Color3.fromRGB(255, 243, 214)
			g.hl.OutlineTransparency = if on then 0 else 0.35
		end
	end
	if sparkle then
		sparkle.Enabled = scene
	end
end

-- move and turn him along the step; the walk clip plays while his feet move
local function stepMerchant(dt)
	if not (state == "scene" or state == "up") then
		return
	end
	local d = mv.toPos - mv.pos
	local moving = d.Magnitude > 0.02
	if moving then
		mv.pos += d.Unit * math.min(d.Magnitude, WALK_SPEED * dt)
	end
	local dy = angleDiff(mv.yaw, mv.toYaw)
	mv.yaw += math.clamp(dy, -TURN_SPEED * dt, TURN_SPEED * dt)
	if moving ~= mv.walking then
		mv.walking = moving
		local w = tracks.walk
		if w then
			if moving then
				w:Play(0.15)
				w:AdjustSpeed(WALK_SPEED / 14)
			else
				w:Stop(0.2)
			end
		end
	end
	root.CFrame = shownCF * CFrame.new(mv.pos) * CFrame.Angles(0, mv.yaw, 0)
end

local function enterScene()
	state = "scene"
	setTab("Supplies", true)
	subTicket += 1
	sub.pill.Visible = false
	setHud(true)
	refresh()
	local cam = Workspace.CurrentCamera
	prevFov = cam.FieldOfView
	cam.CameraType = Enum.CameraType.Scriptable
	TweenService:Create(cam, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { FieldOfView = SCENE_FOV }):Play()
	bindKeys()
	local ok, err = pcall(function()
		local c = controls()
		if c then
			c:Disable()
		end
		local r = hrp()
		if r then
			r.AssemblyLinearVelocity = Vector3.zero
			local at = station.Position + Vector3.new(0, r.Position.Y - station.Position.Y, 0)
			r.CFrame = CFrame.lookAt(at, Vector3.new(shownCF.Position.X, at.Y, shownCF.Position.Z))
		end
		hideCharacter(true)
	end)
	if not ok then
		warn("[Shop] enterScene", err)
	end
	face:Set("happy")
	play("wave")
	say(Shop.line("greet"))
	local my = react
	task.delay(1.1, function()
		face:Set("smile")
		if state == "scene" and react == my then
			fetch(Shop.ITEMS[index].id)
		end
	end)
end

local leaving = false
local function leaveScene()
	ContextActionService:UnbindAction("ShopNav")
	SoundController.play("click", 0.45)
	setHud(false)
	hideCharacter(false)
	local cam = Workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	if prevFov then
		cam.FieldOfView = prevFov
	end
	local c = controls()
	if c then
		c:Enable()
	end
	state = "up"
	cooldownAway = true
	task.spawn(goHome)
	face:Set("happy")
	play("wave")
	shout(Shop.line("bye"))
end

function exitScene()
	if leaving or state ~= "scene" then
		return
	end
	if not Showroom.active() then
		leaveScene()
		return
	end
	leaving = true
	ContextActionService:UnbindAction("ShopNav")
	Showroom.fade(function()
		leaving = false
		Showroom.close()
		useActor(false)
		tab = "Supplies"
		ShopPanel.setTab(refs, "Supplies")
		OutfitController.show(nil)
		leaveScene()
	end)
end

function ShopController.buy()
	if tab ~= "Supplies" then
		return
	end
	local it = Shop.ITEMS[index]
	remotes.Shop:FireServer("buy", it.id)
end

local function onResult(id, ok, reason)
	if state ~= "scene" then
		return
	end
	react += 1
	local my = react
	if ok then
		SoundController.play("buy", 0.6)
		SoundController.play("coins", 0.5)
		face:Set("happy")
		play(if math.random() < 0.5 then "cheer" else "laugh")
		say(Shop.line("bought"))
	else
		SoundController.play("no", 0.7)
		face:Set(if reason == "poor" then "sad" else "surprise")
		say(Shop.line(if reason == "full" then "full" else "poor"))
	end
	task.delay(0.1, refresh)
	task.delay(1.7, function()
		if react == my and state == "scene" then
			face:Set("smile")
		end
	end)
end

local function addSparkle()
	if not display then
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "ShopSparkle"
	att.Position = Vector3.new(0, 1, 0)
	att.Parent = display
	local p = Instance.new("ParticleEmitter")
	p.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	p.Color = ColorSequence.new(Color3.fromRGB(255, 226, 140))
	p.LightEmission = 1
	p.Size = NumberSequence.new(0.16, 0)
	p.Lifetime = NumberRange.new(0.6, 1.1)
	p.Speed = NumberRange.new(0.2, 0.5)
	p.SpreadAngle = Vector2.new(180, 180)
	p.Rate = 3
	p.Enabled = false
	p.Parent = att
	sparkle = p
end

local clock = 0
local goodsLook = 0
local function step(dt)
	clock += dt
	goodsLook -= dt
	if goodsLook <= 0 then
		goodsLook = 2
		findGoods()
	end
	stepMerchant(dt)
	stepGoods(dt, clock)
	if homeFace then
		homeFace:Step(dt)
	end
	Showroom.step(dt)
	if state == "scene" then
		local cam = Workspace.CurrentCamera
		if cam.CameraType == Enum.CameraType.Scriptable then
			local want = if Showroom.active() then Showroom.camera(SCENE_FOV, freePart()) else sceneCF()
			cam.CFrame = cam.CFrame:Lerp(want, math.min(1, dt * 3))
		end
	end
	local r = hrp()
	if not r then
		return
	end
	local d = (r.Position - station.Position) * Vector3.new(1, 0, 1)
	local dist = d.Magnitude
	local dm = ((r.Position - shownCF.Position) * Vector3.new(1, 0, 1)).Magnitude
	if state == "hidden" and dm < Shop.POP_RANGE then
		task.spawn(rise)
	elseif state == "up" then
		if dm > Shop.POP_RANGE + 3 then
			job += 1
			for _, g in goods do
				sendHome(g)
			end
			task.spawn(lower)
		elseif cooldownAway then
			if dist > Shop.LEAVE_RANGE then
				cooldownAway = false
			end
		elseif dist < Shop.TALK_RANGE * 0.75 or (dm < 7.5 and (r.Position - shownCF.Position):Dot(station.Position - shownCF.Position) > 0) then
			enterScene()
		end
		-- at home and idle, he turns a little toward you while he waits
		if state == "up" and mv.pos.Magnitude < 0.05 and mv.toPos.Magnitude < 0.05 then
			local flat = Vector3.new(r.Position.X, shownCF.Position.Y, r.Position.Z)
			local want = CFrame.lookAt(shownCF.Position, flat)
			mv.toYaw = math.clamp(select(2, shownCF:ToObjectSpace(want):ToEulerAnglesYXZ()), -0.6, 0.6)
		end
	end
end

local function find()
	local lobby = Workspace:WaitForChild("Lobby", 30)
	if not lobby then
		return false
	end
	items = {}
	local deadline = os.clock() + 30
	while os.clock() < deadline do
		for _, d in lobby:GetDescendants() do
			if d.Name == "Merchant" and d:IsA("Model") then
				merchant = d
			elseif d:IsA("BasePart") then
				if d.Name == "ShopkeeperSpot" then
					spot = d
				elseif d.Name == "Station" and d:GetAttribute("Station") == "Shop" then
					station = d
				elseif d.Name == "ShopItem" then
					items[d:GetAttribute("Slot")] = d
				elseif d.Name == "ShopDisplay" then
					display = d
				end
			end
		end
		if merchant and spot and station and display and #items == #Shop.ITEMS then
			return true
		end
		task.wait(1)
	end
	return false
end

function ShopController.start()
	if Config.isJourney() then
		return
	end
	remotes = Net.client()
	task.spawn(function()
		if not find() then
			warn("[Shop] stall pieces not found (merchant/spot/station/items/display)")
			return
		end
		root = merchant:WaitForChild("HumanoidRootPart")
		hum = merchant:WaitForChild("Humanoid")
		local depth = merchant:GetAttribute("HideDepth") or 7
		hiddenCF = root.CFrame
		shownCF = hiddenCF * CFrame.new(0, depth, 0)
		face = MerchantFace.new(merchant:FindFirstChild("Head"))
		loadTracks()
		homeFace, homeTracks = face, tracks
		Showroom.init(merchant, ShopController.ANIMS)
		play("idle")
		rig = MerchantRig.new(merchant)
		addSparkle()
		buildGui()
		for i, t in refs.tiles do
			t.button.Activated:Connect(function()
				if i == index then
					return
				end
				showItem(i)
			end)
		end
		refs.close.Activated:Connect(function()
			exitScene()
		end)
		OutfitController.attach(refs.panel, UIS.TouchEnabled and not UIS.KeyboardEnabled, sayKind, function(e, picked)
			if Showroom.active() then
				Showroom.present(e)
				if picked then
					sayItem(e)
				end
			end
		end)
		ShopPanel.setTab(refs, "Supplies")
		for name, t in refs.tabs do
			t.button.Activated:Connect(function()
				setTab(name)
			end)
		end
		refs.buy.Activated:Connect(ShopController.buy)
		remotes.Shop.OnClientEvent:Connect(function(kind, id, ok, reason)
			if kind == "result" then
				onResult(id, ok, reason)
			end
		end)
		player:GetAttributeChangedSignal("Silver"):Connect(function()
			if state == "scene" then
				refresh()
			end
		end)
		RunService.PreRender:Connect(step)
	end)
end

ShopController._debug = function()
	return { goods = goods, mv = mv, state = function()
		return state
	end, fetch = function(id)
		return fetch(id)
	end, sceneCF = function()
		return sceneCF()
	end }
end

return ShopController
