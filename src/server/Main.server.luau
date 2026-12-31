local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)
local Tycoon = require(script.Parent.Tycoon)

-- Server -> client only. The server never listens to it.
local remote = Instance.new("RemoteEvent")
remote.Name = "Toast"
remote.Parent = ReplicatedStorage

local sessions = {} -- [player] = { tycoon, slot, canSave }
local slots = {}

local function freeSlot()
	for index in Config.PlotOrigins do
		if not slots[index] then
			return index
		end
	end
	return nil
end

local function join(player)
	local slot = freeSlot()
	if not slot then
		player:Kick("This empire only has room for one tycoon (for now).")
		return
	end
	slots[slot] = player
	local data, canSave = DataService.load(player)
	if player.Parent ~= Players then
		slots[slot] = nil
		return
	end
	local o = Config.PlotOrigins[slot]
	local tycoon = Tycoon.new(player, Vector3.new(o[1], o[2], o[3]), data, remote)
	sessions[player] = { tycoon = tycoon, slot = slot, canSave = canSave }

	local function place(character)
		task.defer(function()
			character:PivotTo(CFrame.new(tycoon.at(0, 5, 24)))
		end)
	end
	player.CharacterAdded:Connect(place)
	if player.Character then
		place(player.Character)
	end
	if not canSave then
		task.delay(3, function()
			tycoon:say("Could not load your save. Progress will NOT be saved this session.")
		end)
	end
end

local function save(player)
	local session = sessions[player]
	if session and session.canSave then
		DataService.save(player, session.tycoon.data)
	end
end

local function leave(player)
	save(player)
	local session = sessions[player]
	if session then
		session.tycoon:destroy()
		slots[session.slot] = nil
		sessions[player] = nil
	end
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

local sinceSave = 0
RunService.Heartbeat:Connect(function(dt)
	for _, session in sessions do
		session.tycoon:step(dt)
	end
	sinceSave += dt
	if sinceSave >= Config.AutosaveSeconds then
		sinceSave = 0
		for player in sessions do
			task.spawn(save, player)
		end
	end
end)

game:BindToClose(function()
	for player in sessions do
		save(player)
	end
end)
