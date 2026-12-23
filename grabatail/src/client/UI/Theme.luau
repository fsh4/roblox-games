--!strict
local hex = Color3.fromHex
local FAMILY = "rbxasset://fonts/families/Montserrat.json"

export type Paint = { Top: Color3, Face: Color3, Lip: Color3 }

local function paint(top: string, face: string, lip: string): Paint
	return { Top = hex(top), Face = hex(face), Lip = hex(lip) }
end

local Theme = {
	Title = Font.new(FAMILY, Enum.FontWeight.Heavy),
	Body = Font.new(FAMILY, Enum.FontWeight.ExtraBold),
	Ink = hex("000000"),
	Sheet = hex("ffffff"),
	Slot = hex("2b2b38"),
	Empty = hex("d4d6e0"),
	White = hex("ffffff"),
	Soft = hex("e3e6f2"),
	Cash = hex("7dff2a"),
	Gold = hex("ffd21f"),
	Clover = hex("4dff6a"),
	Sky = hex("3fc4ff"),
	Tail = hex("ff9a3d"),
	Hand = hex("ff86c3"),
	Bad = hex("ff5c5c"),
	Paint = {
		Lime = paint("91f630", "31dd22", "089417"),
		Blue = paint("4fd0ff", "1b8cff", "0a4fb4"),
		Orange = paint("ffc13d", "ff860f", "b94f00"),
		Yellow = paint("ffee45", "ffb900", "bd7400"),
		Pink = paint("ff8fd0", "f7379f", "a8115f"),
		Purple = paint("cf5cff", "9a16ea", "5d07a0"),
		Teal = paint("58f5dd", "12bfb6", "077a76"),
		Red = paint("ff4a55", "d9101a", "960408"),
		Grey = paint("d5d7e2", "9a9dae", "666a7c"),
		Dark = paint("5c5f78", "3c3e54", "20212f"),
		White = paint("ffffff", "e6e8f2", "a9adbf"),
	} :: { [string]: Paint },
}

local INKS: { [string]: string } = { y = "ffd21f", g = "7dff2a", p = "ff86c3", b = "5fd0ff" }
function Theme.tint(text: string): string
	return (string.gsub(string.gsub(text, "<(%l)>", function(key: string)
		return '<font color="#' .. INKS[key] .. '">'
	end), "</%l>", "</font>"))
end

return Theme
