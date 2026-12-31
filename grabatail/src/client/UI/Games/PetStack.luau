--!strict
local Audio = require(script.Parent.Parent.Parent.Sound)
local Kit = require(script.Parent.Parent.Kit)
local Theme = require(script.Parent.Parent.Theme)

type Pet = { Root: Frame, X: number, Row: number }

local PetStack = { Key = "Stack", Name = "Pet Stack", Icon = "GameStack", Unit = "" }
local W, H, BASE = 138, 104, 150
local HANG, FALL = 150, 2600
local SLOW, FAST = 1.75, 0.86
local MISS, NICE = 74, 12
local COLORS = { "ff8f8f", "ffc45c", "8fe07a", "74c8ff", "c79bff", "ff9fd2" }

function PetStack.new(screen: Frame, wide: number, high: number, pets: { string })
	Kit.fade(screen, Color3.fromHex("8a7bff"), Color3.fromHex("ffc4e6"))
	local world = Kit.new("Frame", { Name = "World", Size = UDim2.fromOffset(wide, high), BackgroundTransparency = 1, ZIndex = 2, Parent = screen })
	local ground = Kit.card(world, Color3.fromHex("58c93e"), 0, 0, { Size = UDim2.fromOffset(wide * 5, BASE + 40), Position = UDim2.fromOffset(-wide * 2, high - BASE), ZIndex = 2 })
	Kit.studs(ground, 44, 0.72, 3)
	local shadow = Kit.card(world, Theme.Ink, 6, 0, { Size = UDim2.fromOffset(W, 8), BackgroundTransparency = 0.7, AnchorPoint = Vector2.new(0.5, 0), ZIndex = 5 })
	local praise = Kit.text(screen, { Text = "", Size = 62, Color = Theme.Gold, At = UDim2.fromOffset(0, 236), Box = UDim2.new(1, 0, 0, 70), Z = 8 })
	local game = { Score = 0, Over = false }
	local clock, look, side, told, turn = 0, 0, 0, 0, 0
	local pile: { Pet } = {}
	local held: Pet
	local drop: number?, speed = nil, 0

	local function floor(row: number): number
		return high - BASE + 8 - (row - 1) * H
	end

	local function make(): Pet
		local row = #pile + 1
		local root = Kit.card(world, Color3.fromHex(COLORS[row % #COLORS + 1]), 18, 5, { Name = "Pet", Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 1), ZIndex = 4 })
		Kit.studs(root, 34, 0.8, 4)
		Kit.icon(root, pets[(row - 1) % #pets + 1], 104, UDim2.fromScale(0.5, 0.5), nil, 5)
		clock = 0
		return { Root = root, X = 0, Row = row }
	end
	held = make()

	local function top(): number
		return if #pile > 0 then pile[#pile].X else wide / 2
	end

	function game.Tap()
		if not drop and not game.Over then
			drop, speed = held.Root.Position.Y.Offset, 200
			Audio.play("Swoosh", 1.2, 0.3)
		end
	end

	local function land()
		local gap = held.X - top()
		if #pile > 0 and math.abs(gap) > MISS then
			game.Over = true
			turn = if gap > 0 then 1 else -1
			speed = 100
			Audio.play("Bonk", 1.1, 0.5)
			return
		end
		if #pile > 0 and math.abs(gap) <= NICE then
			held.X = top()
			praise.Text = "Perfect!"
			told = 0.7
			Kit.pop(praise, 0.5, 0.25)
			Audio.play("Perfect", 1 + math.min(#pile, 12) * 0.03, 0.5)
		else
			Audio.play("Put", 1, 0.6)
		end
		held.Root.Position = UDim2.fromOffset(held.X, floor(held.Row))
		Kit.pop(held.Root, 1.12, 0.2)
		table.insert(pile, held)
		game.Score = #pile
		drop = nil
		if #pile > 9 then
			pile[#pile - 9].Root:Destroy()
		end
		held = make()
	end

	function game.Step(dt: number)
		told -= dt
		if told < 0 and praise.Text ~= "" then
			praise.Text = ""
		end
		local goal = math.max(#pile - 3, 0) * H
		look += (goal - look) * math.min(dt * 7, 1)
		side += (wide / 2 - top() - side) * math.min(dt * 5, 1)
		world.Position = UDim2.fromOffset(side, look)
		local rest = floor(#pile + 1)
		if game.Over then
			if held.Root.Rotation * turn < 170 then
				speed += FALL * dt
				held.X += turn * 190 * dt
				held.Root.Rotation += turn * 260 * dt
				held.Root.Position = held.Root.Position + UDim2.fromOffset(turn * 190 * dt, speed * dt)
			end
			return
		end
		if drop then
			speed += FALL * dt
			drop = (drop :: number) + speed * dt
			if drop >= rest then
				land()
				return
			end
			held.Root.Position = UDim2.fromOffset(held.X, drop)
		else
			clock += dt
			local beat = math.max(SLOW - #pile * 0.045, FAST)
			local swing = math.sin((clock / beat) * math.pi * 2 + (if #pile % 2 == 0 then 0 else math.pi) - math.pi / 2)
			held.X = wide / 2 - side + swing * (wide / 2 - W / 2 - 6)
			held.Root.Position = UDim2.fromOffset(held.X, HANG + H - look)
		end
		shadow.Position = UDim2.fromOffset(held.X, rest - 10)
	end

	return game
end

return PetStack
