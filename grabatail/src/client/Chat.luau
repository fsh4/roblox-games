--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animals = require(Shared.Animals)
local Catch = require(Shared.Catch)
local Rarity = require(Shared.Rarity)
local Util = require(Shared.Util)

local Chat = {}
local SAFE: { [string]: string } = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }

local function clean(text: string): string
	return (string.gsub(text, "[&<>\"']", SAFE))
end

local function ink(text: string, hex: string): string
	return '<font color="#' .. hex .. '"><b>' .. text .. "</b></font>"
end

function Chat.say(text: string)
	local channels = TextChatService:FindFirstChild("TextChannels")
	local channel = channels and channels:FindFirstChild("RBXGeneral")
	if channel and channel:IsA("TextChannel") then
		pcall(function()
			channel:DisplaySystemMessage(text)
		end)
	end
end

function Chat.catch(name: string, pet: Catch.Pet, far: boolean)
	local tone = if pet.Variant > 1 then Animals.Variants[pet.Variant].Color else Rarity.List[Animals.ByName[pet.Name].Rarity].Top
	Chat.say(ink(if far then "[GLOBAL]" else "[SERVER]", if far then "ff7fe0" else "4dff6a") .. " " .. ink(clean(name), "ffffff") .. " caught a " .. ink(Catch.title(pet), tone) .. "! " .. ink("1 in " .. Util.short(pet.Odds), "ffd21f"))
end

function Chat.start()
	TextChatService.OnIncomingMessage = function(message: TextChatMessage): TextChatMessageProperties?
		local source = message.TextSource
		local player = if source then Players:GetPlayerByUserId(source.UserId) else nil
		if not player or player:GetAttribute("Vip") ~= true then
			return nil
		end
		local look = Instance.new("TextChatMessageProperties")
		look.PrefixText = ink("[VIP]", "ffd21f") .. " " .. message.PrefixText
		return look
	end
end

return Chat
