-- camera helper for previews: lune run tools/journey/cam.luau <seed> <s> <lat> <height> <targetS> <targetLat> <targetY>
local process = require("@lune/process")
local Journey = require("../../src/shared/Journey")
local a = {}
for i = 1, 7 do a[i] = tonumber(process.args[i]) end
local sp = Journey.spine(a[1])
local p = Journey.at(sp, a[2], a[3])
local t = Journey.at(sp, a[5], a[6])
print(string.format('"pos":[%.1f,%.1f,%.1f],"target":[%.1f,%.1f,%.1f]', p.X, a[4], p.Z, t.X, a[7], t.Z))
