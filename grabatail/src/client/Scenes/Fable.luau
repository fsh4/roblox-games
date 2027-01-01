--!strict
local client = script.Parent.Parent
local Cosmos = require(client.Cosmos)
local D = require(script.Parent.Director)
local Glow = require(script.Parent.Glow)
local Pull = require(script.Parent.Pull)

export type Opening = {
	Long: number, Theme: string, Cues: { { any } }?, Slow: { { number } }?,
	Setup: ((s: any) -> ())?, Cam: (t: number, s: any) -> (Vector3, Vector3, number, number), Play: (s: any, t: number, dt: number) -> (),
}

local Fable = { Top = Vector3.new(0, 1500, 0), Gone = CFrame.new(0, -5000, 0) }

function Fable.film(row: Pull.Hero, open: Opening): D.Film
	local film = Pull.film(row) :: any
	local play, look, ready = film.Play, film.Cam, film.Setup
	local cut = open.Long
	local shift = cut - Pull.Line
	film.Long += shift
	film.From += shift
	film.Title += shift
	for index, when in film.Cuts do
		film.Cuts[index] = when + shift
	end
	film.Cues, film.Slow, film.Mist = open.Cues, open.Slow, "0c0a24"
	film.Setup = function(s: any)
		ready(s)
		s.Toys = {}
		s.Gentle = Vector3.new(0, 0, -s.R * 0.7)
		if open.Setup then
			open.Setup(s)
		end
	end
	film.Cam = function(t: number, s: any): (Vector3, Vector3, number, number)
		if t < cut then
			return open.Cam(t, s)
		end
		return look(t - shift, s)
	end
	film.Play = function(s: any, t: number, dt: number)
		if t < cut then
			if D.at(s, 0) then
				Cosmos.swap(open.Theme)
			end
			s.Kick = math.max(0, s.Kick - dt * 3)
			open.Play(s, t, dt)
			D.lines(0)
			Glow.sweep()
			return
		end
		if not s.Told then
			s.Told = true
			D.fold()
			Cosmos.swap("Warp")
			Cosmos.floor(nil)
			for _, rows in s.Toys do
				D.move(rows, Fable.Gone)
			end
			s.Giant:ink(nil)
			s.Giant:rim(nil)
			s.Giant:hide()
			D.tint(nil, 0, 0, 0)
		end
		local now, last = s.Now, s.Last
		s.Now, s.Last = now - shift, last - shift
		play(s, t - shift, dt)
		s.Now, s.Last = now, last
	end
	return film
end

return Fable
