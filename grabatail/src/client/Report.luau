--!strict
local Players = game:GetService("Players")
local ScriptContext = game:GetService("ScriptContext")

local Guard = require(script.Parent.Guard)
local Net = require(script.Parent.Net)

local Report = {}
local MOST = 8
local sent = 0
local told: { [string]: boolean } = {}

local function send(text: string)
	local short = string.sub(string.gsub(text, Players.LocalPlayer.Name, "me"), 1, 280)
	if sent < MOST and not told[short] then
		told[short] = true
		sent += 1
		Net.send("Fault", short)
	end
end

function Report.start()
	Guard.Tell = send
	ScriptContext.Error:Connect(function(message, trace)
		send("Loose: " .. message .. " | " .. string.sub(trace, 1, 120))
	end)
end

return Report
