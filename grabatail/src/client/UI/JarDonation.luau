--!nonstrict
local Players=game:GetService("Players")
local PPS=game:GetService("ProximityPromptService")
local Kit=require(script.Parent.Kit)
local Theme=require(script.Parent.Theme)
local Modal=require(script.Parent.Modal)
local Net=require(script.Parent.Parent.Net)
local Store=require(script.Parent.Parent.Store)
local me=Players.LocalPlayer
local Jar={}
local panel=Modal.new("PawJar","Community Jar","CoinPile",940,692)
local body=panel.Body
local V=UDim2.fromOffset
local function label(name,y,h,size,color)
	local o=Kit.text(body,{Name=name,Text="",Box=V(860,h),At=V(12,y),Size=size,Z=6,Color=color})
	o.Font=Enum.Font.Arcade
	o.TextScaled=true
	local max=Instance.new("UITextSizeConstraint")
	max.MaxTextSize=size
	max.MinTextSize=10
	max.Parent=o
	return o
end
local function num(n)
	local x=tostring(math.floor(n))
	return (x:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function amount(text)
	local d,s=text:upper():gsub("[,%s]",""):match("^(%d+%.?%d*)([KMBT]?)$")
	local n=tonumber(d)
	if n then
		local x=n*(({K=1000,M=1e6,B=1e9,T=1e12})[s] or 1)
		if x>=1 and x<=1e12 and x%1==0 then return x end
	end
	return nil
end
local balance=label("Balance",0,46,34,Theme.Cash)
local bar=Kit.card(body,Theme.Slot,5,4,{Name="Pot",Position=V(20,54),Size=V(844,56),ZIndex=4})
local fill=Kit.new("Frame",{Name="Fill",BackgroundColor3=Color3.fromHex("eda119"),BorderSizePixel=0,Size=UDim2.fromScale(0,1),Parent=bar,ZIndex=5})
local total=label("Amount",54,56,31,Theme.White)
local title=label("Question",124,44,32,Theme.White)
title.Text="How many coins do you want to donate?"
local box=Kit.input(body,"Coins","Enter coins, e.g. 25K or 1M",844,86,V(20,180),40)
box.Font=Enum.Font.Arcade
local note=label("Details",373,47,26,Theme.Gold)
local bottom=label("Split",540,44,23,Theme.Soft)
bottom.Text="Shared by the server when full or time runs out."
local seq=0
local eventId
local sent=0
local function limits()
	return math.max(0,math.floor(Store.coins())),math.max(0,(workspace:GetAttribute("JarCap") or 0)-(workspace:GetAttribute("JarTotal") or 0))
end
local function refresh()
	local cash,room=limits()
	local cap=workspace:GetAttribute("JarCap") or 1
	local left=math.max(0,math.ceil((workspace:GetAttribute("JarEnds") or 0)-workspace:GetServerTimeNow()))
	balance.Text="Your coins  "..num(cash)
	total.Text=num(cap-room).." / "..num(cap).."   "..string.format("%d:%02d",left//60,left%60)
	fill.Size=UDim2.fromScale(math.clamp(1-room/cap,0,1),1)
	local value=amount(box.Text)
	if box.Text=="" then note.Text=num(room).." coins of space left"
	elseif not value then note.Text="Enter a positive whole number"
	elseif value>cash then note.Text="You don't have enough coins"
	elseif value>room then note.Text="Only "..num(room).." coins fit"
	else note.Text="You will give "..num(value).." of your own coins" end
end
for i,fraction in {.01,.05,.1,.25} do
	Kit.button(body,{Name="Choice"..i,Text=math.round(fraction*100).."%",TextSize=39,W=198,H=76,At=V(20+(i-1)*215,284),Paint="Blue",Radius=6,Z=5},function()
		local cash,room=limits()
		box.Text=tostring(math.min(room,math.floor(cash*fraction)))
	end)
end
local give=Kit.button(body,{Name="Donate",W=844,H=94,At=V(20,428),Text="DONATE",TextSize=46,Paint="Lime",Radius=8,Z=5},function()
	local cash,room=limits()
	local n=amount(box.Text)
	if not panel.Shown or os.clock()<sent or not n or n>cash or n>room or eventId~=workspace:GetAttribute("JarId") then return end
	sent=os.clock()+.8
	Net.send("JarGive",eventId,seq+1,n)
	panel.Close()
end)
panel.First=give.Root
box:GetPropertyChangedSignal("Text"):Connect(refresh)
function Jar.near()
	local stand=workspace:FindFirstChild("JarStand")
	local root=me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	return panel.Shown or (root and stand and (root.Position-stand.Position).Magnitude<=14)
end
function Jar.start()
	PPS.PromptTriggered:Connect(function(prompt,p)
		if prompt.Name~="JarDonate" or (p and p~=me) or me:GetAttribute("Running") or me:GetAttribute("JarThrow") or me:GetAttribute("PetThrow") then return end
		local id=workspace:GetAttribute("JarId")
		if not id or workspace:GetAttribute("JarLaunch") then return end
		if me:GetAttribute("NoSave") then
			require(script.Parent.Toast).say("Donations need an active save.",true)
			return
		end
		if eventId~=id then seq=0; eventId=id end
		box.Text=""
		refresh()
		panel.Open()
	end)
	Net.on("JarReceipt",function(id,index,n)
		if id==eventId then seq=math.max(seq,index) end
	end)
	task.spawn(function()
		while true do
			task.wait(.2)
			if not panel.Shown then continue end
			local r=me.Character and me.Character:FindFirstChild("HumanoidRootPart")
			local stand=workspace:FindFirstChild("JarStand")
			if not r or not stand or (r.Position-stand.Position).Magnitude>15 or workspace:GetAttribute("JarLaunch") or eventId~=workspace:GetAttribute("JarId") then
				panel.Close()
			else refresh() end
		end
	end)
end
return Jar