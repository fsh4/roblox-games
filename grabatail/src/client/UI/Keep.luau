--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared.Sim)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Keep = { On = false }
local WIDE, HIGH, ART = 760, 136, 150
local STAY, SHOWS = 2.2, { 2, 1 }

local box = Kit.group("Keep", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 0), WIDE, HIGH)
box.Visible = false
local art = Kit.icon(box, "Pig:N", ART, UDim2.new(0, ART / 2, 0.5, 0), nil, 5)
local title = Kit.text(box, { Text = "", Size = 60, Rich = true, X = Enum.TextXAlignment.Left, At = UDim2.fromOffset(ART + 14, 4), Box = UDim2.fromOffset(WIDE - ART - 14, 64), Z = 5 })
local bar = Kit.bar(box, WIDE - ART - 40, 50, UDim2.fromOffset(ART + 14, 76), Theme.Tail)
local count = Kit.text(bar.Root, { Text = "", Size = 42, Z = 6 })

local shows, stay, face, held = 0, 0, "", 0

local function open(on: boolean)
	if Keep.On ~= on then
		Keep.On = on
		box.Visible = on
		if on then
			Kit.pop(box, 0.6, 0.3)
		end
	end
end

function Keep.reset()
	shows, stay, face, held = 0, 0, "", 0
	open(false)
end

local due = false

function Keep.won(sim: Sim.Sim)
	if not (Keep.On or due) or stay > 0 then
		return
	end
	if not Keep.On and sim.Mount then
		face = Icons.animal(sim.Mount.Name, sim.Mount.Variant)
		Icons.set(art, face)
		open(true)
	end
	due = false
	stay = STAY
	shows += 1
	title.Text = Theme.tint("It <g>follows you home</g>!")
	count.Text = if #sim.Cart >= sim.Room then sim.Room .. " of " .. sim.Room .. "  That's the max!" else #sim.Cart .. " of " .. sim.Room .. " animals"
	bar.Paint(Theme.Cash)
	bar.Fill.Visible = true
	bar.Set(1)
	Kit.pop(box, 1.2, 0.3)
end

function Keep.step(sim: Sim.Sim, runs: number, dt: number, y: number, wait: boolean)
	box.Position = UDim2.new(0.5, 0, 0, y)
	if stay > 0 then
		stay -= dt
		if stay <= 0 or sim.Phase == "Over" then
			stay = 0
			open(false)
		end
		return
	end
	due = wait and shows < (SHOWS[runs + 1] or 0)
	if wait then
		held = 0
		open(false)
		return
	end
	local mount = sim.Mount
	local most = SHOWS[runs + 1] or 0
	if shows >= most or not mount or mount.Tame or sim.Phase ~= "Drag" or #sim.Cart >= sim.Room then
		held += dt
		if held > 0.25 then
			open(false)
		end
		return
	end
	held = 0
	local key = Icons.animal(mount.Name, mount.Variant)
	if face ~= key or not Keep.On then
		face = key
		Icons.set(art, key)
		title.Text = Theme.tint("Hold its <p>tail</p> to <y>keep</y> it!")
		bar.Paint(Theme.Tail)
	end
	local share = math.clamp(mount.Age / mount.Hold, 0, 1)
	bar.Fill.Visible = share > 0.04
	bar.Set(share)
	count.Text = string.format("%.1f seconds", math.max(mount.Hold - mount.Age, 0))
	open(true)
end

return Keep
