--!strict
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

export type Verdict = "Commit" | "Abort"

local Ledger = {}
local NAME, TRIES = "Trades_v1", 5

function Ledger.id(): string
	return HttpService:GenerateGUID(false)
end

function Ledger.tag(): string
	return string.sub(string.gsub(HttpService:GenerateGUID(false), "-", ""), 1, 16)
end

function Ledger.decide(id: string, wish: Verdict, note: { [string]: any }?): Verdict?
	for try = 1, TRIES do
		local ok, row = pcall(function()
			return DataStoreService:GetDataStore(NAME):UpdateAsync(id, function(old: any)
				if type(old) == "table" and (old.State == "Commit" or old.State == "Abort") then
					return old
				end
				local new: { [string]: any } = note or {}
				new.State, new.At = wish, os.time()
				return new
			end)
		end)
		if ok and type(row) == "table" then
			return (row :: any).State
		end
		task.wait(try)
	end
	return nil
end

return Ledger
