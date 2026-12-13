-- Roblox globals, or the Lune equivalents when the UI is built offline for preview renders
if script then
	return {
		Instance = Instance,
		UDim = UDim,
		UDim2 = UDim2,
		Vector2 = Vector2,
		Color3 = Color3,
		ColorSequence = ColorSequence,
		ColorSequenceKeypoint = ColorSequenceKeypoint,
		NumberSequence = NumberSequence,
		Font = Font,
		Enum = Enum,
	}
end
local r = require("@lune/roblox")
return {
	Instance = r.Instance,
	UDim = r.UDim,
	UDim2 = r.UDim2,
	Vector2 = r.Vector2,
	Color3 = r.Color3,
	ColorSequence = r.ColorSequence,
	ColorSequenceKeypoint = r.ColorSequenceKeypoint,
	NumberSequence = r.NumberSequence,
	Font = r.Font,
	Enum = r.Enum,
}
