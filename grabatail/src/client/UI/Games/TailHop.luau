--!strict
local Audio = require(script.Parent.Parent.Parent.Sound)
local Kit = require(script.Parent.Parent.Kit)
local Theme = require(script.Parent.Parent.Theme)

type Thing = { Root: Frame, X: number, W: number, H: number, Done: boolean }

local TailHop = { Key = "Hop", Name = "Tail Hop", Icon = "GameHop", Unit = " m" }
local GROUND, SPOT, SIZE = 170, 104, 128
local JUMP, FALL = 1130, 3000
local SLOW, FAST, GAIN = 330, 640, 6.2
local FAIR = 26

local function thing(screen: Frame, high: number, y: number): Thing
	local kind = math.random(1, 3)
	local w, h = if kind == 1 then 76 else 92, if kind == 1 then 62 elseif kind == 2 then 84 else 58
	local root = Kit.new("Frame", { Name = "Block", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(high, y), ZIndex = 4, Parent = screen })
	if kind == 1 then
		Kit.card(root, Color3.fromHex("9a5f34"), 14, 4, { Size = UDim2.fromScale(1, 1), ZIndex = 4 })
		Kit.card(root, Color3.fromHex("f0c98a"), 20, 0, { Size = UDim2.fromOffset(38, 38), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 5 })
	elseif kind == 2 then
		for _, at in { 0.3, 0.68 } do
			Kit.card(root, Theme.White, 6, 4, { Size = UDim2.new(1, 0, 0, 17), Position = UDim2.fromScale(0, at), ZIndex = 4 })
		end
		for _, at in { 0.06, 0.4, 0.74 } do
			Kit.card(root, Theme.White, 6, 4, { Size = UDim2.new(0, 19, 1, 0), Position = UDim2.fromScale(at, 0), ZIndex = 5 })
		end
	else
		Kit.card(root, Color3.fromHex("ffc83d"), 12, 4, { Size = UDim2.fromScale(1, 1), ZIndex = 4 })
		Kit.card(root, Color3.fromHex("e09a1e"), 0, 0, { Size = UDim2.new(0, 12, 1, 0), Position = UDim2.fromScale(0.25, 0), ZIndex = 5 })
		Kit.card(root, Color3.fromHex("e09a1e"), 0, 0, { Size = UDim2.new(0, 12, 1, 0), Position = UDim2.fromScale(0.63, 0), ZIndex = 5 })
	end
	return { Root = root, X = high, W = w, H = h, Done = false }
end

function TailHop.new(screen: Frame, wide: number, high: number, pets: { string })
	Kit.fade(screen, Color3.fromHex("6fd0ff"), Color3.fromHex("d6f4ff"))
	local floor = high - GROUND
	local clouds, hills = {}, {}
	for index = 1, 3 do
		clouds[index] = Kit.card(screen, Theme.White, 22, 0, { Size = UDim2.fromOffset(110 + index * 16, 44), Position = UDim2.fromOffset(index * 190, 60 + index * 62), ZIndex = 2 })
		hills[index] = Kit.card(screen, Color3.fromHex(if index % 2 == 0 then "7fdc62" else "94e673"), 26, 0, { Size = UDim2.fromOffset(250, 130 + index * 26), Position = UDim2.fromOffset(index * 230, floor + 14), AnchorPoint = Vector2.new(0, 1), ZIndex = 2 })
	end
	local dirt = Kit.card(screen, Color3.fromHex("a9683a"), 0, 0, { Size = UDim2.fromOffset(wide, GROUND), Position = UDim2.fromOffset(0, floor), ZIndex = 3 })
	local grass = Kit.card(dirt, Color3.fromHex("58c93e"), 0, 0, { Size = UDim2.new(1, 0, 0, 44), ClipsDescendants = true, ZIndex = 3 })
	local studs = Kit.studs(grass, 44, 0.72, 4)
	studs.Size = UDim2.new(1, 88, 1, 0)
	local pet = Kit.icon(screen, pets[1], SIZE, UDim2.fromOffset(SPOT, floor), Vector2.new(0.5, 0.94), 6)
	pet.ImageRectOffset += Vector2.new(pet.ImageRectSize.X, 0)
	pet.ImageRectSize *= Vector2.new(-1, 1)
	local game = { Score = 0, Over = false }
	local y, speed, up, rush, travelled, wait, ago = 0, 0, false, SLOW, 0, 0.9, 1
	local row: { Thing } = {}
	local wish = -1

	function game.Tap()
		wish = 0.12
	end

	function game.Step(dt: number)
		if game.Over then
			y = math.max(y - dt * 500, 0)
			pet.Position = UDim2.fromOffset(SPOT, floor - y)
			return
		end
		wish -= dt
		if wish > 0 and not up then
			up, speed, wish = true, JUMP, -1
			Audio.play("Leap", 1.25, 0.45)
		end
		if up then
			speed -= FALL * dt
			y += speed * dt
			if y <= 0 then
				y, up, ago = 0, false, 0
			end
		end
		ago += dt
		rush = math.min(rush + GAIN * dt, FAST)
		travelled += rush * dt
		game.Score = math.floor(travelled / 100)
		wait -= dt
		if wait <= 0 then
			table.insert(row, thing(screen, wide + 20, floor + 6))
			wait = 0.98 + math.random() * 0.75 - (rush - SLOW) / (FAST - SLOW) * 0.16
		end
		for index = #row, 1, -1 do
			local item = row[index]
			item.X -= rush * dt
			item.Root.Position = UDim2.fromOffset(item.X, floor + 6)
			if item.X + item.W < -20 then
				item.Root:Destroy()
				table.remove(row, index)
			elseif item.X + FAIR < SPOT + SIZE * 0.3 and item.X + item.W - FAIR > SPOT - SIZE * 0.3 and y < item.H - FAIR then
				game.Over = true
				Audio.play("Bonk", 1.2, 0.5)
				Kit.pop(pet, 0.6, 0.3)
				pet.Rotation = -24
				return
			end
		end
		for index, cloud in clouds do
			cloud.Position = UDim2.fromOffset((index * 190 - travelled * 0.08) % (wide + 180) - 160, 60 + index * 62)
			hills[index].Position = UDim2.fromOffset((index * 230 - travelled * 0.25) % (wide + 290) - 270, floor + 14)
		end
		studs.Position = UDim2.fromOffset(-(travelled % 44), 0)
		pet.Position = UDim2.fromOffset(SPOT, floor - y - (if up then 0 else math.abs(math.sin(travelled / 46)) * 8))
		pet.Rotation = if up then math.clamp(-speed / 70, -13, 13) else math.sin(travelled / 46) * 4
		local flat = if ago < 0.12 then 0.86 else 1
		pet.Size = UDim2.fromOffset(SIZE / flat, SIZE * flat)
	end

	return game
end


return TailHop
