local ok, roblox = pcall(require, "@lune/roblox")
if ok then
	return roblox
end
return {
	Instance = Instance,
	Vector3 = Vector3,
	CFrame = CFrame,
	Color3 = Color3,
	Enum = Enum,
	UDim2 = UDim2,
	UDim = UDim,
	BrickColor = BrickColor,
	Font = Font,
	NumberRange = NumberRange,
}
