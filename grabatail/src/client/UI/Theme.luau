--!strict
local hex = Color3.fromHex

export type Paint = { Top: Color3, Face: Color3, Lip: Color3 }

local function paint(top: string, face: string, lip: string): Paint
	return { Top = hex(top), Face = hex(face), Lip = hex(lip) }
end

local Theme = {
	Title = Enum.Font.FredokaOne,
	Body = Enum.Font.BuilderSansExtraBold,
	Ink = hex("18122a"),
	Panel = hex("3a3450"),
	Deep = hex("2a2540"),
	Card = hex("4a4366"),
	Slot = hex("221d36"),
	White = hex("ffffff"),
	Soft = hex("cfc6ea"),
	Cash = hex("8dff3a"),
	Gold = hex("ffd23c"),
	Clover = hex("6dff5a"),
	Sky = hex("7fd6ff"),
	Bad = hex("ff6b62"),
	Paint = {
		Lime = paint("b4ff4e", "7ff20f", "3d8f05"),
		Blue = paint("7fd0ff", "2f9cff", "1259ad"),
		Orange = paint("ffc65a", "ff9417", "ad4f00"),
		Yellow = paint("fff07a", "ffcb1f", "b57700"),
		Pink = paint("ff9fd6", "ff4fae", "a51a68"),
		Purple = paint("d79bff", "a44dff", "5b1fa3"),
		Teal = paint("7ff5e4", "1fcfbd", "0b7a72"),
		Red = paint("ff8f7f", "f9343a", "980f1c"),
		Grey = paint("b9b3cc", "8f88a6", "565070"),
		Dark = paint("5f5780", "4a4366", "241e39"),
		White = paint("ffffff", "ece7f7", "9a92b4"),
	} :: { [string]: Paint },
}

return Theme
