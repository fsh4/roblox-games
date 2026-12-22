-- v54: camels stand under the canopy, the fountain holds its water, its streams leave a rim and land in a bowl.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local results, failed = {}, 0
local function check(name, ok, detail)
	if not ok then
		failed += 1
	end
	table.insert(results, (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" -> " .. tostring(detail)) or ""))
end

local Fountain = require(ReplicatedStorage.Shared.Fountain)
local lobby = Workspace.Lobby

-- the same ray CamelService.groundY casts
local params = RaycastParams.new()
for _, a in lobby:GetDescendants() do
	if a.Name == "LobbyCamel" then
		local hit = Workspace:Raycast(a.Position + Vector3.new(0, 20, 0), Vector3.new(0, -80, 0), params)
		check("a lobby camel (" .. a:GetAttribute("Mode") .. ") stands on the ground", hit ~= nil and hit.Position.Y < 1.5, hit and string.format("%.2f %s", hit.Position.Y, hit.Instance:GetFullName()))
	end
end

local core = lobby:FindFirstChild("FountainCore", true)
check("the fountain has its core", core ~= nil)
local model = core.Parent
local outer, discs = 0, 0
for _, p in model:GetDescendants() do
	if p:IsA("BasePart") and p.Name == "FountainWater" then
		discs += 1
		check("water is a round disc lying flat, " .. p.Size.Y, p.Shape == Enum.PartType.Cylinder and p.CFrame.RightVector.Y > 0.99 and not p.CanCollide)
	elseif p:IsA("BasePart") and p ~= core then
		outer = math.max(outer, Vector2.new(p.Position.X - core.Position.X, p.Position.Z - core.Position.Z).Magnitude)
	end
end
check("three waters", discs == 3, discs)
-- no water outside the rim: look down on the pool's edge all the way round
local over = OverlapParams.new()
for _, name in { "POOL", "LOWER", "UPPER" } do
	local w = (Fountain :: any)[name]
	local under = 0
	for i = 0, 63 do
		local a = i / 64 * math.pi * 2
		local at = core.Position + Vector3.new(math.cos(a) * w.r, w.y - 0.06, math.sin(a) * w.r)
		local stone = false
		for _, p in Workspace:GetPartBoundsInBox(CFrame.new(at), Vector3.new(0.02, 0.02, 0.02), over) do
			stone = stone or (p.Name ~= "FountainWater" and p:IsDescendantOf(model))
		end
		under += if stone then 1 else 0
	end
	check("the rim hides the water's edge all the way round: " .. name, under == 64, under)
end
for i, s in Fountain.STREAMS do
	local bowl = (Fountain :: any)[s.into]
	local r, y = Fountain.at(s, 1)
	check("stream " .. i .. " lands in its bowl", r < bowl.r - 0.4 and math.abs(y - bowl.y) < 0.12, r .. " " .. y)
	if i > 1 then
		local from = if i == 2 then Fountain.UPPER else Fountain.LOWER
		check("stream " .. i .. " clears the rim it leaves", s.from[1] > from.rim and s.from[2] > from.y)
	end
end

local FC = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.FountainController)
local holder = Instance.new("Part")
holder.Anchored = true
holder.Parent = Workspace
local set = { center = Vector3.zero, beams = {}, emitters = {}, sheets = {}, on = true }
local A, B, Q = Vector3.new(4, 6.4, 0), Vector3.new(5.7, 1.8, 0), Vector3.new(5.1, 6.4, 0)
local beam = FC.stream(set, holder, A, B, Q, 0.5, 4)
local c1 = beam.Attachment0.WorldPosition + beam.Attachment0.WorldAxis * beam.CurveSize0
local c2 = beam.Attachment1.WorldPosition - beam.Attachment1.WorldAxis * beam.CurveSize1
local mid = (A + 3 * c1 + 3 * c2 + B) / 8
check("the beam follows the thrown-water curve", (mid - (A + 2 * Q + B) / 4).Magnitude < 0.02, mid)
holder:Destroy()

for _, r in results do
	print(r)
end
print(string.format("STEP34 %d checks, %d failed", #results, failed))
return { failed = failed, results = results }
