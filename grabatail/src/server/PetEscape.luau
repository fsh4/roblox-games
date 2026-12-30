--!nonstrict
-- All movement, hold validation, exclusivity and payouts are owned by this server.
local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local Data = require(script.Parent.Data)
local Money = require(script.Parent.Money)
local Tell = require(script.Parent.Tell)
local Escape = {}
local rng = Random.new()
local HOLD, RANGE, COUNT = 2, 8, 18
local pets, pending, busy, cooldown, attempts = {}, {}, {}, {}, {}
local folder, map
local function active()
	return workspace:GetAttribute("WildKind") == 8 and (workspace:GetAttribute("WildTill") or 0) > workspace:GetServerTimeNow()
end
local function flat(p)
	return Vector3.new(p.X,0,p.Z)
end
local function clear(a,b)
	return (a-b).Magnitude < 0.05 or not workspace:Raycast(a,b-a,map)
end
local function safe(v)
	if math.abs(v.X)>98 or v.Z<49 or v.Z>181 or (v-Vector3.new(-38,0,70)).Magnitude<10 then return false end
	for _,d in {Vector3.xAxis, Vector3.zAxis, -Vector3.xAxis, -Vector3.zAxis} do
		if not clear(v+Vector3.yAxis*1.3,v+Vector3.yAxis*1.3+d*2) then return false end
	end
	return true
end
local function root(p)
	local c=p.Character
	local h=c and c:FindFirstChildOfClass("Humanoid")
	local r=c and c:FindFirstChild("HumanoidRootPart")
	if h and h.Health>0 and not p:GetAttribute("JarThrow") and not h.Sit and r and not r.Anchored and not p:GetAttribute("Running") and not p:GetAttribute("Training") then return r end
	return nil
end
local function ready(p)
	return Data.live(p) or (RS:IsStudio() and Data.get(p)~=nil)
end
local function valid(p,t)
	local r=root(p)
	if not r or busy[p] or t.user or not active() or not t.part.Parent or not t.prompt.Enabled or (cooldown[p] or 0)>os.clock() then return false end
	return (r.Position-t.part.Position).Magnitude<=RANGE+.6 and clear(r.Position,t.part.Position) and ready(p)
end
local function cancel(p)
	local a=pending[p]
	if a then
		a.pet.holds-=1
		pending[p]=nil
	end
end
local function release(t)
	local p=t.user
	if p and busy[p]==t then
		busy[p]=nil
		p:SetAttribute("PetThrow",nil)
		if t.root and t.root.Parent and not p:GetAttribute("Running") then
			t.root.Anchored=false
		end
	end
end
local function reset(t)
	for p,a in pending do if a.pet==t then cancel(p) end end
	release(t)
	t.user=nil
	local v
	for i=1,35 do
		v=Vector3.new(rng:NextNumber(-87,87),0,rng:NextNumber(54,172))
		if safe(v) then break end
		v=Vector3.new(0,0,83)
	end
	t.pos=v
	t.dir=Vector3.new(1,0,0)
	t.turn=0
	t.part.CFrame=CFrame.lookAt(v+Vector3.yAxis*1.25,v+Vector3.yAxis*1.25+t.dir)
	t.part:SetAttribute("Generation",(t.part:GetAttribute("Generation") or -1)+1)
	t.part:SetAttribute("Start",nil)
	t.part:SetAttribute("Thrower",nil)
	t.prompt.Enabled=true
end
local function commit(p,a)
	if pending[p]~=a then return end
	local t=a.pet
	if not valid(p,t) or root(p)~=a.root or os.clock()-a.at<HOLD then cancel(p); return end
	for other,b in pending do if b.pet==t then cancel(other) end end
	local r=a.root
	t.user=p
	busy[p]=t
	t.root=r
	t.at=workspace:GetServerTimeNow()
	t.paid=false
	t.prompt.Enabled=false
	cooldown[p]=os.clock()+9
	p:SetAttribute("PetThrow",true)
	r.Anchored=true
	local target=Vector3.new(0,r.Position.Y,7)
	r.CFrame=CFrame.lookAt(r.Position,target)
	t.part:SetAttribute("Origin",r.CFrame)
	t.part:SetAttribute("Thrower",p.UserId)
	t.part:SetAttribute("Start",t.at)
end
local function make(i)
	local part=Instance.new("Part")
	part.Name="EscapeFox"..i
	part.Size=Vector3.one
	part.Transparency=1
	part.Anchored=true
	part.CanCollide=false
	part.CanTouch=false
	part.CanQuery=false
	part.CastShadow=false
	local prompt=Instance.new("ProximityPrompt")
	prompt.Name="PetEscapeThrow"
	prompt.ActionText="Throw"
	prompt.ObjectText="Escaped Pet"
	prompt.HoldDuration=HOLD
	prompt.MaxActivationDistance=RANGE
	prompt.RequiresLineOfSight=false
	prompt.KeyboardKeyCode=Enum.KeyCode.E
	prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
	prompt.Parent=part
	local t={part=part,prompt=prompt,holds=0}
	reset(t)
	prompt.PromptButtonHoldBegan:Connect(function(p)
		local now=os.clock()
		if now<(attempts[p] or 0) then return end
		attempts[p]=now+.16
		if valid(p,t) then
			cancel(p)
			pending[p]={pet=t,at=now,root=root(p)}
			t.holds+=1
		end
	end)
	prompt.PromptButtonHoldEnded:Connect(function(p)
		local a=pending[p]
		if a and a.pet==t and not a.done then
			if os.clock()-a.at<1.85 then cancel(p) else a.ended=os.clock() end
		end
	end)
	prompt.Triggered:Connect(function(p)
		local a=pending[p]
		if not a or a.pet~=t or a.done then return end
		local left=HOLD-(os.clock()-a.at)
		if left>.15 or not valid(p,t) then cancel(p); return end
		a.done=true
		task.delay(math.max(0,left),commit,p,a)
	end)
	part.Parent=folder
	table.insert(pets,t)
end
local function update(t,dt,players)
	if t.user then
		local p=t.user
		local age=workspace:GetServerTimeNow()-t.at
		if not t.paid and (p.Character~=t.root.Parent or not t.root.Parent or not t.root.Anchored or p:GetAttribute("Running") or not ready(p) or not p.Character:FindFirstChildOfClass("Humanoid") or p.Character:FindFirstChildOfClass("Humanoid").Health<=0) then reset(t); return end
		if age>=94/30 and not t.paid then
			t.paid=true
			if Data.live(p) then
				local amount=math.max(25,math.floor(Money.rate(p)*5))
				Money.add(p,amount,"PetEscape")
				Money.tell(p)
				Tell.to(p,"Toast","Pet Escape! +"..amount.." coins")
			else
				Tell.to(p,"Toast","Pet Escape! Studio preview • no data saved")
			end
		end
		if age>=5.5 then release(t) end
		if age>=5.6 then reset(t) end
		return
	end
	if t.holds>0 then return end
	local closest,away=17,nil
	for _,p in players do
		local r=root(p)
		if r then
			local delta=t.pos-flat(r.Position)
			if delta.Magnitude<closest and delta.Magnitude>.01 then closest=delta.Magnitude; away=delta.Unit end
		end
	end
	t.turn-=dt
	if t.turn<=0 then
		local a=rng:NextNumber(0,2*math.pi)
		t.dir=Vector3.new(math.sin(a),0,math.cos(a))
		t.turn=rng:NextNumber(1.3,3.8)
	end
	if away and not t.bounce then t.dir=away end
	local v=t.pos+t.dir*dt*(if away then 8.5 else 4.5)
	if safe(v) and clear(t.part.Position,v+Vector3.yAxis*1.25) then
		t.pos=v
		local point=v+Vector3.yAxis*1.25
		t.part.CFrame=CFrame.lookAt(point,point+t.dir)
		if t.bounce and os.clock()>t.bounce then t.bounce=nil end
	else
		t.dir=(Vector3.new(0,0,109)-t.pos+Vector3.new(rng:NextNumber(-24,24),0,0)).Unit
		t.bounce=os.clock()+.7
		t.turn=1
	end
end
function Escape.start()
	map=RaycastParams.new()
	map.FilterType=Enum.RaycastFilterType.Include
	map.FilterDescendantsInstances={workspace:WaitForChild("Walk")}
	map.RespectCanCollide=true
	Players.PlayerRemoving:Connect(function(p)
		cancel(p)
		if busy[p] then reset(busy[p]) end
		attempts[p],cooldown[p]=nil,nil
	end)
	local dt=0
	RS.Heartbeat:Connect(function(step)
		dt+=step
		if dt<.1 then return end
		local delta=math.min(dt,.2)
		dt=0
		if not active() then
			if folder then
				for p in pending do cancel(p) end
				for _,t in pets do release(t) end
				folder:Destroy()
				folder=nil
				table.clear(pets)
			end
			return
		end
		if not folder then
			folder=Instance.new("Folder")
			folder.Name="PetEscape"
			folder.Parent=workspace
			for i=1,COUNT do make(i) end
		end
		for p,a in pending do
			if os.clock()-a.at>3 or (a.ended and not a.done and os.clock()-a.ended>.14) or root(p)~=a.root or not valid(p,a.pet) then cancel(p) end
		end
		local players=Players:GetPlayers()
		for _,t in pets do update(t,delta,players) end
	end)
end
return Escape