-- Cleans whatever comes out of storage into a safe shape.
local SaveData = {}

local function amount(value, max)
	if type(value) ~= "number" or value ~= value or value < 0 then
		return 0
	end
	return math.floor(math.min(value, max))
end

function SaveData.clean(config, raw)
	local data = { version = 1, lira = 0, till = 0, owned = {} }
	if type(raw) ~= "table" then
		return data
	end
	data.lira = amount(raw.lira, config.MaxLira)
	data.till = amount(raw.till, config.MaxLira)
	if type(raw.owned) == "table" then
		-- Keep only an unbroken run from the start, matching how buying works.
		for _, upgrade in config.Upgrades do
			if raw.owned[upgrade.id] ~= true then
				break
			end
			data.owned[upgrade.id] = true
		end
	end
	return data
end

return SaveData
