--!nonstrict
-- One server-owned pot. Pending debits and payout eligibility are saved in
-- each profile before a single immutable event decision can authorize credits.
local Players=game:GetService("Players")
local Http=game:GetService("HttpService")
local Data=require(script.Parent.Data)
local Money=require(script.Parent.Money)
local Tell=require(script.Parent.Tell)
local book=game:GetService("DataStoreService"):GetDataStore("PawJarDecisions_v1")
local Jar={}
local SITE=Vector3.new(0,0,72)
local active
local locks={}
local function now() return workspace:GetServerTimeNow() end
local function say(p,line)
	if p.Parent==Players then Tell.to(p,"Toast",line) end
end
local function mark(p,id,deadline)
	local profile=Data.get(p)
	profile.JarPending=profile.JarPending or {}
	local entry=profile.JarPending[id]
	if not entry then
		entry={Debit=0,Deadline=deadline}
		profile.JarPending[id]=entry
	end
	return entry
end
local function verdict(id,wish)
	local ok,res=pcall(function()
		return book:UpdateAsync(id,function(old)
			if old then return old end
			return wish
		end)
	end)
	return if ok then res else nil
end
local function apply(p,id,result)
	if not Data.live(p) then return end
	local profile=Data.get(p)
	local pending=profile.JarPending
	local entry=pending and pending[id]
	if not entry or not result then return end
	local amount=if result.Refund then entry.Debit else (result.Shares[tostring(p.UserId)] or 0)
	-- Credit and removal are part of the same profile revision. No yield here.
	pending[id]=nil
	if amount>0 then
		profile.Coins+=amount
		Money.tell(p)
		say(p,(if result.Refund then "Jar refund: +" else "Jar share: +")..amount.." coins")
	end
	task.spawn(Data.save,p)
end
local function recover(p)
	if not Data.live(p) then return end
	local profile=Data.get(p)
	for id,entry in table.clone(profile.JarPending or {}) do
		if active and active.id==id then continue end
		local decision
		if os.time()>entry.Deadline then
			decision=verdict(id,{Refund=true})
		else
			local ok,value=pcall(function() return book:GetAsync(id) end)
			if ok then decision=value end
		end
		apply(p,id,decision)
	end
end
local function unlock(p,r)
	if locks[p]~=r then return end
	locks[p]=nil
	p:SetAttribute("JarThrow",nil)
	if r.Parent and not p:GetAttribute("Running") and not p:GetAttribute("PetThrow") then r.Anchored=false end
end
local function ready(p)
	local c=p.Character
	local r=c and c:FindFirstChild("HumanoidRootPart")
	local h=c and c:FindFirstChildOfClass("Humanoid")
	if not r or not h or h.Health<=0 or h.Sit or r.Anchored or locks[p] or p:GetAttribute("PetThrow") or p:GetAttribute("Running") or p:GetAttribute("Training") then return end
	local offset=r.Position-SITE
	if Vector3.new(offset.X,0,offset.Z).Magnitude>14.5 or math.abs(offset.Y-3)>4 then return end
	if not Data.live(p) then return end
	return r
end
local function request(p,id,seq,amount)
	local e=active
	if not e or e.closed or e.id~=id or now()>=e.ends or e.bad then return end
	if type(seq)~="number" or seq~=(e.seq[p] or 0)+1 then return end
	if type(amount)~="number" or not (amount>=1 and amount<=e.cap and amount%1==0) then return end
	local r=ready(p)
	if not r or e.saving[p] or now()<(e.next[p] or 0) then return end
	if amount>e.cap-e.total then say(p,"That won't fit. Check the remaining space."); return end
	local profile=Data.get(p)
	Money.settle(p)
	if not (profile.Coins>=amount) or profile.Coins-(profile.Coins-amount)~=amount then say(p,"Check your available coins."); return end
	local entry=mark(p,id,e.deadline)
	if not Money.take(p,amount,"Jar") then return end
	entry.Debit+=amount
	e.seq[p]=seq
	e.next[p]=now()+2.6
	e.total+=amount
	e.saving[p]=true
	e.last=now()
	if e.total>=e.cap then e.closed=true end
	task.spawn(function()
		local ok,saved=pcall(Data.save,p)
		if not ok or not saved then e.bad=true; e.closed=true end
		e.saving[p]=nil
	end)
	locks[p]=r
	r.Anchored=true
	local target=Vector3.new(SITE.X,r.Position.Y,SITE.Z)
	local delta=r.Position-target
	if delta.Magnitude<5.8 then
		local out=if delta.Magnitude<.1 then Vector3.zAxis else delta.Unit
		r.CFrame=CFrame.lookAt(target+out*6,target)
	else
		r.CFrame=CFrame.lookAt(r.Position,target)
	end
	p:SetAttribute("JarThrow",true)
	task.delay(2.2,unlock,p,r)
	workspace:SetAttribute("JarTotal",e.total)
	Money.tell(p)
	Tell.to(p,"JarReceipt",id,seq,amount)
	Tell.all("JarToss",id,p.UserId,r.CFrame,e.last,amount,e.total)
end
local function allocate(total,people)
	local shares={}
	if #people==0 then return shares end
	local each=math.floor(total/#people)
	local extra=total%#people
	for i,p in people do
		shares[tostring(p.UserId)]=each+(if i<=extra then 1 else 0)
	end
	return shares
end
local function settle(e,people)
	while next(e.saving) do task.wait(.1) end
	if #people==0 then e.bad=true end
	local count=0
	if not e.bad then
		for _,p in people do
			if not Data.live(p) then e.bad=true; break end
			mark(p,e.id,e.deadline)
			count+=1
			task.spawn(function()
				local ok,saved=pcall(Data.save,p)
				if not ok or not saved then e.bad=true end
				count-=1
			end)
		end
	end
	while count>0 do task.wait(.1) end
	local wish=if e.bad then {Refund=true} else {Shares=allocate(e.total,people)}
	local result
	for attempt=1,5 do
		result=verdict(e.id,wish)
		if result then break end
		task.wait(attempt)
	end
	if result then
		for _,p in Players:GetPlayers() do apply(p,e.id,result) end
	else
		Tell.all("Toast","Jar saves delayed. Pending balances will be checked again.")
	end
end
local function finish(e)
	if e.finishing then return end
	e.finishing=true
	e.closed=true
	e.prompt:Destroy()
	if workspace:GetAttribute("WildKind")==9 then workspace:SetAttribute("WildTill",nil) end
	local people={}
	for _,p in Players:GetPlayers() do
		if Data.live(p) then table.insert(people,p) end
	end
	-- Randomize only who receives the indivisible remainder.
	for i=#people,2,-1 do local j=math.random(i); people[i],people[j]=people[j],people[i] end
	local launch=math.max(now()+.15,e.last+2.18)
	workspace:SetAttribute("JarLaunch",launch)
	if e.total>0 then task.spawn(settle,e,people) end
	task.delay(launch-now()+16.5,function()
		if active~=e then return end
		if workspace:GetAttribute("WildKind")==9 then workspace:SetAttribute("WildTill",nil) end
		workspace:SetAttribute("JarId",nil)
		for _,key in {"JarTotal","JarCap","JarEnds","JarLaunch"} do workspace:SetAttribute(key,nil) end
		active=nil
	end)
end
function Jar.open(span,cap)
	if active or type(span)~="number" or type(cap)~="number" or not (span>=5 and span<=1800 and span%1==0 and cap>=1 and cap<=1000000000000 and cap%1==0) then return nil end
	local e={id=Http:GenerateGUID(false),seq={},next={},saving={},total=0,cap=cap,ends=now()+span,deadline=os.time()+span+180,last=0}
	active=e
	local part=Instance.new("Part")
	part.Name="JarStand"
	part.Size=Vector3.one
	part.CFrame=CFrame.new(SITE+Vector3.yAxis*4)
	part.Transparency=1
	part.Anchored=true
	part.CanCollide=false
	part.CanTouch=false
	part.CanQuery=false
	local prompt=Instance.new("ProximityPrompt")
	prompt.Name="JarDonate"
	prompt.ActionText="Donate"
	prompt.ObjectText="Community Jar"
	prompt.RequiresLineOfSight=false
	prompt.MaxActivationDistance=14
	prompt.Parent=part
	e.prompt=part
	workspace:SetAttribute("JarTotal",0)
	workspace:SetAttribute("JarCap",cap)
	workspace:SetAttribute("JarEnds",e.ends)
	workspace:SetAttribute("WildKind",9)
	workspace:SetAttribute("WildTill",e.ends)
	workspace:SetAttribute("JarId",e.id)
	part.Parent=workspace
	task.spawn(function()
		while not e.closed and now()<e.ends and workspace:GetAttribute("WildKind")==9 and workspace:GetAttribute("WildTill")==e.ends do task.wait(.1) end
		finish(e)
	end)
	return "Jar • "..cap.." coins for "..span.."s"
end
function Jar.stop()
	if active then finish(active) end
end
function Jar.start()
	Tell.on("JarGive",request)
	Players.PlayerRemoving:Connect(function(p)
		if locks[p] then unlock(p,locks[p]) end
	end)
	task.spawn(function()
		while true do
			task.wait(15)
			for _,p in Players:GetPlayers() do
				local profile=Data.get(p)
				if profile and profile.JarPending and next(profile.JarPending) then task.spawn(recover,p) end
			end
		end
	end)
	game:BindToClose(function()
		local e=active
		if e and e.total>0 and not e.finishing then
			e.closed=true
			verdict(e.id,{Refund=true})
		end
	end)
end
return Jar