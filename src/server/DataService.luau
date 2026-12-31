local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local SaveData = require(ReplicatedStorage.Shared.SaveData)

local DataService = {}

local function store()
	return DataStoreService:GetDataStore(Config.DataStoreName)
end

-- Returns (data, canSave). A failed load must never overwrite the real save.
function DataService.load(player)
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return store():GetAsync("player_" .. player.UserId)
		end)
		if ok then
			return SaveData.clean(Config, result), true
		end
		warn("Load failed", attempt, result)
		task.wait(1)
	end
	return SaveData.clean(Config, nil), false
end

function DataService.save(player, data)
	local ok, err = pcall(function()
		store():SetAsync("player_" .. player.UserId, data)
	end)
	if not ok then
		warn("Save failed", err)
	end
	return ok
end

return DataService
