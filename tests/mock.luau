-- A small stand-in for Roblox, enough to boot the real scripts. It cannot check looks or physics.
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local Mock = {}

local function signal()
	local handlers = {}
	return {
		Connect = function(_, fn)
			table.insert(handlers, fn)
			return { Disconnect = function() end }
		end,
		Fire = function(_, ...)
			for _, fn in table.clone(handlers) do
				fn(...)
			end
		end,
	}
end

local EVENTS = {
	Touched = true, Triggered = true, Changed = true, CharacterAdded = true,
	PlayerAdded = true, PlayerRemoving = true, Heartbeat = true, OnClientEvent = true,
}

local vmeta = {}
local function vec(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, vmeta)
end
vmeta.__add = function(a, b)
	return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
vmeta.__sub = function(a, b)
	return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end

local methods = {}
local meta = {}

local function new(className, name, parent)
	local object = setmetatable({}, meta)
	rawset(object, "props", { ClassName = className, Name = name or className })
	rawset(object, "children", {})
	rawset(object, "attributes", {})
	rawset(object, "signals", {})
	if parent then
		object.Parent = parent
	end
	return object
end
Mock.new = new

meta.__index = function(self, key)
	if methods[key] then
		return methods[key]
	end
	local props = rawget(self, "props")
	if props[key] ~= nil then
		return props[key]
	end
	if EVENTS[key] then
		local signals = rawget(self, "signals")
		signals[key] = signals[key] or signal()
		return signals[key]
	end
	return self:FindFirstChild(key)
end

meta.__newindex = function(self, key, value)
	local props = rawget(self, "props")
	if key == "Parent" then
		if props.Parent then
			local siblings = rawget(props.Parent, "children")
			local index = table.find(siblings, self)
			if index then
				table.remove(siblings, index)
			end
		end
		if value then
			table.insert(rawget(value, "children"), self)
		end
	end
	props[key] = value
	if key == "Value" then
		self.Changed:Fire(value)
	end
end

function methods:FindFirstChild(name)
	for _, child in rawget(self, "children") do
		if rawget(child, "props").Name == name then
			return child
		end
	end
	return nil
end
function methods:WaitForChild(name)
	return assert(self:FindFirstChild(name), "missing child " .. name)
end
function methods:FindFirstChildOfClass(className)
	for _, child in rawget(self, "children") do
		if child.ClassName == className then
			return child
		end
	end
	return nil
end
function methods:GetDescendants()
	local out = {}
	local function walk(node)
		for _, child in rawget(node, "children") do
			table.insert(out, child)
			walk(child)
		end
	end
	walk(self)
	return out
end
function methods:IsDescendantOf(other)
	local node = self.Parent
	while node do
		if node == other then
			return true
		end
		node = node.Parent
	end
	return false
end
function methods:IsA(className)
	return self.ClassName == className or (className == "BasePart" and self.ClassName == "Part")
end
function methods:Destroy()
	self.Parent = nil
end
function methods:SetAttribute(key, value)
	rawget(self, "attributes")[key] = value
	self:GetAttributeChangedSignal(key):Fire()
end
function methods:GetAttribute(key)
	return rawget(self, "attributes")[key]
end
function methods:GetAttributeChangedSignal(key)
	local signals = rawget(self, "signals")
	signals["attr_" .. key] = signals["attr_" .. key] or signal()
	return signals["attr_" .. key]
end
function methods:PivotTo() end
function methods:Kick()
	self.kicked = true
end

-- Builds one fresh "server + client". `storage` survives between worlds like a real DataStore.
function Mock.world(storage)
	local world = { delayed = {}, messages = {}, failLoads = false, roll = 0.5 }
	local game = new("DataModel", "Game")
	local services = {}
	local function service(name)
		if not services[name] then
			services[name] = new(name, name, game)
		end
		return services[name]
	end
	rawget(game, "props").GetService = nil

	local players = service("Players")
	rawget(players, "props").GetPlayers = function()
		return {}
	end
	rawget(players, "props").GetPlayerFromCharacter = function(_, character)
		for _, child in rawget(players, "children") do
			if child.Character == character then
				return child
			end
		end
		return nil
	end

	local dataStores = service("DataStoreService")
	rawget(dataStores, "props").GetDataStore = function()
		return {
			GetAsync = function(_, key)
				assert(not world.failLoads, "simulated outage")
				return storage[key]
			end,
			SetAsync = function(_, key, value)
				storage[key] = table.clone(value)
				storage[key].owned = table.clone(value.owned)
			end,
		}
	end

	local closers = {}
	local gameProxy = {
		GetService = function(_, name)
			return service(name)
		end,
		BindToClose = function(_, fn)
			table.insert(closers, fn)
		end,
	}

	local cache = {}
	local env
	local function run(instance)
		if cache[instance] == nil then
			local own = table.clone(env)
			own.script = instance
			local chunk = luau.load(fs.readFile(instance.path), { debugName = instance.path, environment = own })
			cache[instance] = chunk() or true
		end
		return cache[instance]
	end

	local anything
	anything = setmetatable({}, {
		__index = function(t, key)
			local child = setmetatable({}, getmetatable(t))
			rawset(t, key, child)
			return child
		end,
	})

	local workspaceNode = service("Workspace")
	env = {
		game = gameProxy,
		workspace = workspaceNode,
		require = run,
		Instance = {
			new = function(className)
				local object = new(className)
				if className == "RemoteEvent" then
					rawget(object, "props").FireClient = function(_, _, text)
						table.insert(world.messages, text)
						object.OnClientEvent:Fire(text)
					end
				end
				return object
			end,
		},
		Vector3 = { new = vec },
		Vector2 = { new = vec },
		CFrame = { new = vec },
		Color3 = { fromRGB = vec },
		UDim = { new = vec },
		UDim2 = { fromScale = vec },
		Enum = anything,
		Random = {
			new = function()
				return {
					NextNumber = function(_, a, b)
						return (a or 0) + ((b or 1) - (a or 0)) * world.roll
					end,
				}
			end,
		},
		task = {
			spawn = function(fn, ...)
				fn(...)
			end,
			defer = function(fn, ...)
				fn(...)
			end,
			delay = function(_, fn)
				table.insert(world.delayed, fn)
			end,
			wait = function() end,
		},
		warn = function() end,
	}

	local function folder(serviceName, name, directory)
		local node = new("Folder", name, service(serviceName))
		for _, file in fs.readDir(directory) do
			local module = new("ModuleScript", (string.match(file, "^[^%.]+")), node)
			module.path = directory .. "/" .. file
		end
		return node
	end
	local shared = folder("ReplicatedStorage", "Shared", "src/shared")
	local server = folder("ServerScriptService", "Server", "src/server")
	local client = folder("StarterPlayer", "Client", "src/client")
	service("ServerStorage")

	world.shared, world.run = shared, run
	world.players = players
	function world.boot()
		run(server.Main)
	end
	function world.join(userId)
		local player = new("Player", "Tester")
		player.UserId = userId
		local character = new("Model", "Character", workspaceNode)
		new("Humanoid", "Humanoid", character)
		new("Part", "HumanoidRootPart", character)
		player.Character = character
		new("PlayerGui", "PlayerGui", player)
		player.Parent = players
		players.PlayerAdded:Fire(player)
		return player
	end
	function world.startClient(player)
		rawget(players, "props").LocalPlayer = player
		run(client.Hud)
	end
	function world.leave(player)
		players.PlayerRemoving:Fire(player)
		player.Parent = nil
	end
	function world.step(dt)
		service("RunService").Heartbeat:Fire(dt)
	end
	function world.find(name)
		for _, item in workspaceNode:GetDescendants() do
			if item.Name == name then
				return item
			end
		end
		return nil
	end
	return world
end

return Mock
