-- Items ride from progress 0 to 1. A cat at `block` makes them queue up behind it.
local Belt = {}

function Belt.new()
	return { items = {} } -- oldest first
end

function Belt.add(belt, config, start, value, tag)
	if #belt.items >= config.MaxBeltItems then
		return nil
	end
	local item = { progress = start, value = value, tag = tag }
	table.insert(belt.items, item)
	return item
end

-- Advances every item and returns the ones that reached the counter.
function Belt.step(belt, config, dt, block)
	local sold = {}
	local queueHead = block
	table.sort(belt.items, function(a, b)
		return a.progress > b.progress
	end)
	for _, item in belt.items do
		local target = item.progress + dt / config.BeltSeconds
		if block and item.progress <= block then
			target = math.max(item.progress, math.min(target, queueHead))
			queueHead = target - config.BeltSpacing
		end
		item.progress = target
	end
	for index = #belt.items, 1, -1 do
		if belt.items[index].progress >= 1 then
			table.insert(sold, table.remove(belt.items, index))
		end
	end
	return sold
end

return Belt
