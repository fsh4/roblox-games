-- Writes every combat clip (tools/anim/CombatClips.luau) as a KeyframeSequence .rbxm for Open Cloud upload.
-- lune run tools/anim/build_combat.luau <outDir>
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")
local Clip = require("./Clip")
local Clips = require("./CombatClips")

local out = process.args[1] or "build/anim"
fs.writeDir(out)
for _, key in Clips.ORDER do
	local ks = Clip.build(roblox, Clips[key])
	fs.writeFile(out .. "/" .. ks.Name .. ".rbxm", roblox.serializeModel({ ks }))
	print(key .. " " .. out .. "/" .. ks.Name .. ".rbxm")
end
