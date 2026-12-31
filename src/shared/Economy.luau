-- Plain rules: no engine types, so they can be tested outside Roblox.
local Economy = {}

function Economy.find(config, id)
	for index, upgrade in config.Upgrades do
		if upgrade.id == id then
			return upgrade, index
		end
	end
	return nil
end

function Economy.nextUpgrade(config, owned)
	for _, upgrade in config.Upgrades do
		if not owned[upgrade.id] then
			return upgrade
		end
	end
	return nil
end

function Economy.multiplier(config, owned)
	local total = 1
	for _, upgrade in config.Upgrades do
		if upgrade.kind == "multiplier" and owned[upgrade.id] then
			total *= upgrade.factor
		end
	end
	return total
end

function Economy.itemValue(config, owned, dropper)
	if dropper.baklava then
		return dropper.value * Economy.multiplier(config, owned)
	end
	return dropper.value
end

function Economy.incomePerSecond(config, owned)
	local total = 0
	for _, upgrade in config.Upgrades do
		if upgrade.kind == "dropper" and owned[upgrade.id] then
			total += Economy.itemValue(config, owned, upgrade) / upgrade.every
		end
	end
	return total
end

-- Returns (ok, newBalance). Only the next upgrade in line can be bought.
function Economy.buy(config, owned, lira, id)
	local nextOne = Economy.nextUpgrade(config, owned)
	if not nextOne or nextOne.id ~= id or lira < nextOne.cost then
		return false, lira
	end
	owned[id] = true
	return true, lira - nextOne.cost
end

-- roll is a number from 0 to 1. Haggling never loses money.
function Economy.haggle(config, till, roll)
	local factor = config.HaggleMin + (config.HaggleMax - config.HaggleMin) * math.clamp(roll, 0, 1)
	return math.floor(till * factor), factor
end

return Economy
