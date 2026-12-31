-- Builds everything you see out of parts. A model with the same name in
-- ServerStorage.Models replaces the placeholder (see art/README.md).
local ServerStorage = game:GetService("ServerStorage")

local World = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

World.Colors = {
	grass = rgb(126, 160, 92),
	stone = rgb(214, 196, 165),
	wood = rgb(143, 96, 62),
	pastry = rgb(214, 150, 62),
	pistachio = rgb(128, 164, 68),
	turquoise = rgb(46, 154, 160),
	red = rgb(176, 58, 46),
	white = rgb(245, 236, 220),
	gold = rgb(232, 184, 52),
	grey = rgb(122, 126, 134),
	dark = rgb(52, 44, 40),
	skin = rgb(224, 172, 128),
}

function World.part(parent, name, size, position, color, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	if shape then
		part.Shape = shape
	end
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

function World.label(part, text, height)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(10, 3)
	gui.StudsOffset = Vector3.new(0, height or 3, 0)
	gui.MaxDistance = 90
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = rgb(255, 255, 255)
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = gui
	gui.Parent = part
	return label
end

function World.prompt(part, action, object)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	return prompt
end

-- Returns a clone of an imported model placed at position, or nil.
function World.imported(parent, name, position)
	local folder = ServerStorage:FindFirstChild("Models")
	local source = folder and folder:FindFirstChild(name)
	if not source then
		return nil
	end
	local clone = source:Clone()
	local parts = clone:GetDescendants()
	if clone:IsA("BasePart") then
		table.insert(parts, clone)
	end
	for _, item in parts do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
		end
	end
	clone:PivotTo(CFrame.new(position) * clone:GetPivot().Rotation)
	clone.Parent = parent
	return clone
end

-- A simple round person: body, head and optional hair.
function World.person(parent, name, position, shirt, hair)
	local model = Instance.new("Model")
	model.Name = name
	World.part(model, "Body", Vector3.new(2.4, 3.2, 1.8), position + Vector3.new(0, 1.6, 0), shirt)
	local head = World.part(model, "Head", Vector3.new(2, 2, 2), position + Vector3.new(0, 4.1, 0), World.Colors.skin, Enum.PartType.Ball)
	if hair then
		World.part(model, "Hair", Vector3.new(2.1, 1.1, 2.1), position + Vector3.new(0, 5, 0), hair)
	end
	model.Parent = parent
	return model, head
end

function World.cat(parent, position)
	local existing = World.imported(parent, "Cat", position)
	if existing then
		local hitbox = World.part(parent, "CatHitbox", Vector3.new(3, 2, 3), position, World.Colors.pastry)
		hitbox.Transparency = 1
		hitbox.CanCollide = false
		return { existing, hitbox }, hitbox
	end
	local orange = rgb(222, 135, 56)
	local body = World.part(parent, "Cat", Vector3.new(3.2, 1.6, 2), position, orange)
	local head = World.part(parent, "CatHead", Vector3.new(1.8, 1.8, 1.8), position + Vector3.new(1.8, 0.5, 0), orange, Enum.PartType.Ball)
	local ear1 = World.part(parent, "CatEar", Vector3.new(0.5, 0.6, 0.4), position + Vector3.new(1.9, 1.5, 0.5), orange)
	local ear2 = World.part(parent, "CatEar", Vector3.new(0.5, 0.6, 0.4), position + Vector3.new(1.9, 1.5, -0.5), orange)
	return { body, head, ear1, ear2 }, body
end

function World.wolf(parent, position)
	local model = World.imported(parent, "Wolf", position + Vector3.new(0, 3, 0))
	if not model then
		model = Instance.new("Model")
		model.Name = "Wolf"
		local c = World.Colors
		local function puff(size, offset, color)
			World.part(model, "Fluff", Vector3.new(size, size, size), position + offset, color, Enum.PartType.Ball)
		end
		puff(5, Vector3.new(0, 2.5, 0), c.grey) -- haunches
		puff(3.5, Vector3.new(0, 4.5, -1), c.white) -- very fluffy chest
		puff(3, Vector3.new(0, 6.5, -1.4), c.grey) -- head
		puff(1.4, Vector3.new(0, 6.2, -3), c.white) -- snout
		puff(0.6, Vector3.new(0, 6.5, -3.7), c.dark) -- nose
		puff(1.2, Vector3.new(1, 8, -1.2), c.grey)
		puff(1.2, Vector3.new(-1, 8, -1.2), c.grey)
		puff(2.2, Vector3.new(0, 2.5, 3), c.white) -- tail
		model.Parent = parent
	end
	local anchor = World.part(parent, "WolfSign", Vector3.new(1, 1, 1), position + Vector3.new(0, 8, 0), World.Colors.grey)
	anchor.Transparency = 1
	anchor.CanCollide = false
	return World.label(anchor, "Kurt (Head of Morale)", 2)
end

function World.plot(parent, origin)
	local c = World.Colors
	local folder = Instance.new("Folder")
	folder.Name = "Plot"
	folder.Parent = parent
	local function at(x, y, z)
		return origin + Vector3.new(x, y, z)
	end
	World.part(folder, "Ground", Vector3.new(110, 2, 100), at(0, -1, 0), c.grass)
	World.part(folder, "Courtyard", Vector3.new(84, 0.4, 56), at(0, 0.2, 4), c.stone)
	World.part(folder, "Belt", Vector3.new(64, 1, 5), at(0, 1.5, -18), c.dark)
	World.part(folder, "Counter", Vector3.new(6, 4, 8), at(35, 2, -18), c.red)
	local register = World.part(folder, "Register", Vector3.new(3, 2, 3), at(35, 5, -18), c.gold)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 0.4, 8)
	spawn.Position = at(0, 0.6, 24)
	spawn.Color = c.turquoise
	spawn.Neutral = true
	spawn.Parent = folder
	World.label(World.part(folder, "Sign", Vector3.new(14, 2, 1), at(0, 10, -30), c.turquoise), "TURKISH TYCOON", 3)
	return folder, at, register
end

-- Scenery that appears when an upgrade is bought. Returns a part to hang prompts on.
function World.decorate(folder, at, upgrade)
	local c = World.Colors
	local model = Instance.new("Model")
	model.Name = upgrade.id
	model.Parent = folder
	local anchor
	if upgrade.kind == "dropper" then
		World.part(model, "Post", Vector3.new(1, 7, 1), at(upgrade.x, 3.5, -22.5), c.wood)
		local color = if upgrade.id == "clinic" then c.white elseif upgrade.id == "oven" then c.red else c.turquoise
		anchor = World.part(model, "Spout", Vector3.new(6, 3, 6), at(upgrade.x, 8, -19), color)
		World.label(anchor, upgrade.name, 2.5)
		if upgrade.baklava then
			World.imported(model, "BaklavaTray", at(upgrade.x, 10, -19))
		end
	elseif upgrade.id == "tea" then
		anchor = World.part(model, "Table", Vector3.new(6, 2.5, 4), at(-30, 1.6, 16), c.wood)
		if not World.imported(model, "TeaGlass", at(-30, 4, 16)) then
			World.part(model, "Glass", Vector3.new(0.8, 1.4, 0.8), at(-30, 3.6, 16), c.red)
		end
		World.person(model, "Auntie", at(-34, 0.4, 16), c.pistachio, c.grey)
		World.label(anchor, "Auntie's Tea (refusing is impossible)", 6)
	elseif upgrade.id == "shop" then
		World.part(model, "BackWall", Vector3.new(60, 16, 1), at(0, 8, -31), c.white)
		World.part(model, "Roof", Vector3.new(64, 1, 12), at(0, 16.5, -27), c.red)
		for x = -28, 28, 8 do
			World.part(model, "Stripe", Vector3.new(4, 1.2, 12.2), at(x, 16.5, -27), c.white)
		end
		anchor = model
	elseif upgrade.id == "pistachio" or upgrade.id == "pistachio2" then
		local x = if upgrade.id == "pistachio" then -38 else -46
		World.part(model, "Sack", Vector3.new(5, 5, 5), at(x, 2.5, -14), c.wood, Enum.PartType.Ball)
		anchor = World.part(model, "Nuts", Vector3.new(3.5, 3.5, 3.5), at(x, 5, -14), c.pistachio, Enum.PartType.Ball)
		World.label(anchor, "Pistachio Reserve", 3)
	elseif upgrade.id == "dondurma" then
		anchor = World.part(model, "Cart", Vector3.new(7, 4, 4), at(32, 2.2, 16), c.red)
		World.person(model, "Vendor", at(32, 0.4, 20), c.white, c.dark)
		World.part(model, "Fez", Vector3.new(1.4, 1.2, 1.4), at(32, 6.2, 20), c.red)
		World.label(anchor, "DONDURMA (free!*)", 6)
	elseif upgrade.id == "statue" then
		World.part(model, "Plinth", Vector3.new(10, 3, 10), at(-18, 1.5, 36), c.stone)
		for layer = 0, 4 do
			World.part(model, "GoldLayer", Vector3.new(8 - layer, 1.2, 8 - layer), at(-18, 3.6 + layer * 1.4, 36), c.gold)
		end
		anchor = World.part(model, "Pistachio", Vector3.new(2, 2, 2), at(-18, 11, 36), c.pistachio, Enum.PartType.Ball)
		World.label(anchor, "THE GOLDEN BAKLAVA", 3)
	end
	return anchor
end

return World
