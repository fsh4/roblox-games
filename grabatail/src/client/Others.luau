--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Config = require(Shared.Config)
local Curio = require(Shared.Curio)
local Road = require(Shared.Road)
local Avatar = require(script.Parent.Avatar)
local Beast = require(script.Parent.Beast)
local Crew = require(script.Parent.Crew)
local Net = require(script.Parent.Net)
local Rider = require(script.Parent.Rider)

local Others = {}
local PHASES = { "Wake", "Drag", "Leap", "Tumble", "Over", "Aim" }
Others.Phases = PHASES

type Sample = { T: number, D: { number } }
type Row = { Rider: Rider.Rider, List: { Sample }, Shift: number?, Name: string, Variant: number, Size: number, Home: CFrame?, Shown: { number }, From: number? }
local rows: { [number]: Row } = {}
Others.Guests = {} :: { [number]: { number } }
Others.Mine = nil :: Rider.Rider?
Others.Views = {} :: { [number]: Rider.View }

local folder = Instance.new("Folder")
folder.Name = "Riders"
folder.Parent = Workspace

local function row(id: number): Row
	local found: any = rows[id]
	if not found then
		local player = Players:GetPlayerByUserId(id)
		local character = player and player.Character
		found = { Rider = Rider.new(folder), List = {}, Name = "", Variant = 0, Size = 1, Home = if character then character:GetPivot() else nil, Shown = {} }
		rows[id] = found
	end
	return found
end

local function guest(id: number): { Set: (CFrame, any) -> () }
	return {
		Set = function(cf, pose)
			local player = Players:GetPlayerByUserId(id)
			local character = player and player.Character
			if character then
				local at, look = Crew.seat(id, cf, pose)
				if at then
					Avatar.set(character, at, look, look == pose)
				end
			end
		end,
	}
end

local function crowd(lead: number)
	local list = {}
	for _, id in Others.Guests[lead] or {} do
		table.insert(list, guest(id))
	end
	if rows[lead] then
		rows[lead].Rider.Guests = list
	end
	if lead == Players.LocalPlayer.UserId and Others.Mine then
		Others.Mine.Guests = list
	end
end
Others.crowd = crowd

local function stop(id: number)
	local r = rows[id]
	local player = Players:GetPlayerByUserId(id)
	if r then
		rows[id] = nil
		Others.Views[id] = nil
		r.Rider:free()
		if player and player.Character then
			Avatar.clear(player.Character)
			if r.Home then
				player.Character:PivotTo(r.Home)
			end
		end
	end
	Others.Guests[id] = nil
	Others.part(id)
end

function Others.part(id: number)
	Crew.clear(id)
	local player = Players:GetPlayerByUserId(id)
	for lead, list in Others.Guests do
		local index = table.find(list, id)
		if index then
			table.remove(list, index)
			crowd(lead)
			if player and player.Character and player ~= Players.LocalPlayer then
				Avatar.clear(player.Character)
			end
		end
	end
end

function Others.start()
	Net.on("Go", function(id)
		row(id)
	end)
	Net.on("Stop", stop)
	Net.on("Join", function(id, lead, place, _at, fresh)
		if fresh then
			Crew.join(id, place)
		end
		local list = Others.Guests[lead] or {}
		Others.Guests[lead] = list
		if not table.find(list, id) then
			table.insert(list, id)
		end
		crowd(lead)
	end)
	Net.on("Throw", Crew.throw)
	Crew.Where = function(id): CFrame?
		local mine = Others.Mine :: Rider.Rider?
		if id == Players.LocalPlayer.UserId and mine then
			return mine.Root
		elseif rows[id] then
			return rows[id].Rider.Root
		end
		local player = Players:GetPlayerByUserId(id)
		return if player and player.Character then player.Character:GetPivot() else nil
	end
	Players.PlayerRemoving:Connect(function(player)
		stop(player.UserId)
	end)
	Net.Remote = function(id, data)
		if id == Players.LocalPlayer.UserId or type(data) ~= "table" then
			return
		end
		local r = row(id)
		local now = os.clock()
		table.insert(r.List, { T = now, D = data } :: Sample)
		if #r.List > 12 then
			table.remove(r.List, 1)
		end
		if #r.Rider.Guests ~= #(Others.Guests[id] or {}) then
			crowd(id)
		end
	end
end

local SIDES = { -9.5, 9.5, -16, 16, -22, 22 }
local function lane(id: number, gone: number): number
	local player = Players:GetPlayerByUserId(id)
	local pen = player and player:GetAttribute("Pen")
	local side = SIDES[if type(pen) == "number" then pen else 1] or 9.5
	local k = math.clamp((gone - 8) / 130, 0, 1)
	return side * (1 - k * k * (3 - 2 * k))
end

function Others.step(road: Road.Road, focus: number, dt: number)
	local now = os.clock() - 0.16
	for id, r in rows do
		local list = r.List
		local a: any, b: any = nil, nil
		for index = 1, #list - 1 do
			if list[index].T <= now and list[index + 1].T > now then
				a, b = list[index], list[index + 1]
			end
		end
		if not a or not b then
			a = list[#list] :: any
			b = a
		end
		if a and b then
			local k = if b.T > a.T then math.clamp((now - a.T) / (b.T - a.T), 0, 1) else 0
			local x, y = a.D, b.D
			local function mix(i: number): number
				return x[i] + (y[i] - x[i]) * k
			end
			local phase = PHASES[y[4]] or "Drag"
			local info = Animals.List[y[5]]
			local variant = y[6]
			local size = math.clamp(y[18] or 1, 1, 5)
			local s = mix(1)
			if #list == 1 or now > list[#list].T then
				s += math.min(now - list[#list].T, 0.4) * (if #list > 1 then (y[1] - list[#list - 1].D[1]) / math.max(b.T - list[#list - 1].T, 0.05) else 0)
			end
			local speed = if b.T > a.T then (y[1] - x[1]) / (b.T - a.T) else 50
			local near = math.abs(s - focus) < 700
			if not r.From then
				r.From = if phase == "Aim" or phase == "Wake" then s else -1e6
			end
			local shift = lane(id, s - (r.From :: number))
			local mount = nil
			if near and info and (phase == "Wake" or phase == "Drag") then
				if r.Name ~= info.Name or r.Variant ~= variant or r.Size ~= size or not r.Rider.Beast then
					local old = r.Rider.Beast
					r.Rider:mount(Beast.new(info.Name, variant, folder, Curio.of(info.Name, size)))
					if old then
						old:free()
					end
					r.Name, r.Variant, r.Size = info.Name, variant, size
				end
				local ms = if x[5] == y[5] and x[4] == y[4] then mix(7) else y[7]
				mount = { S = ms + (s - mix(1)), U = mix(8) + shift, Y = mix(9), V = speed, VU = 0, Mad = y[10] > 0, Name = info.Name, Variant = variant, Hot = 0 }
			elseif r.Rider.Beast then
				local old = r.Rider.Beast
				r.Rider:mount(nil)
				old:free()
				r.Name = ""
			end
			local hitch = {}
			for index = 1, if near then y[12] else 0 do
				hitch[index] = (id + index * 5) % 12 + 1
			end
			r.Rider:crew(hitch, true)
			local carts = {}
			for _, index in { 13, 14, 15, 17 } do
				local code = y[index] or 0
				local skin = code % Config.Cart.Code
				local load = Animals.List[code // Config.Cart.Code]
				if near and load and Animals.Variants[skin] then
					table.insert(carts, { K = code, Name = load.Name, Variant = skin })
				end
			end
			local view: Rider.View = { S = s, U = mix(2) + shift, Y = mix(3), VS = speed, VU = 0, Phase = phase, T = 1, LeapT = if x[11] <= y[11] then mix(11) else y[11], Mount = mount, Hitch = hitch, Cart = carts, Share = (y[16] or 0) / 100 }
			Others.Views[id] = view
			if near or Others.Guests[id] then
				r.Rider:step(road, view, dt)
				local player = Players:GetPlayerByUserId(id)
				if player and player.Character then
					Avatar.set(player.Character, r.Rider.Root, r.Rider.Pose, r.Rider.Hold)
				end
			end
		end
	end
	Crew.step(dt)
end

function Others.rider(id: number): Rider.Rider?
	local r = rows[id]
	return if r then r.Rider else nil
end

export type Lead = { Id: number, S: number, Crew: number }
function Others.riders(): { Lead }
	local list: { Lead } = {}
	for id, view in Others.Views do
		if view.Phase ~= "Over" then
			table.insert(list, { Id = id, S = view.S, Crew = #(Others.Guests[id] or {}) })
		end
	end
	table.sort(list, function(a: Lead, b: Lead)
		return a.S > b.S
	end)
	return list
end

function Others.best(): number?
	local best, found = -math.huge, nil
	for id, view in Others.Views do
		if view.Phase ~= "Over" and view.S > best then
			best, found = view.S, id
		end
	end
	return found
end

return Others
