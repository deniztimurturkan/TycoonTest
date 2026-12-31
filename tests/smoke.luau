-- lune run tests/smoke : boots the real scripts and plays a whole game.
local process = require("@lune/process")
local Mock = require("./mock")

local storage = {}
local world = Mock.world(storage)
world.boot()
local player = world.join(1)
world.startClient(player)
local Config = world.run(world.shared.Config)
local Economy = world.run(world.shared.Economy)

local seconds, dt = 0, 0.1
local bought = {}
while not bought.statue and seconds < 3600 do
	world.step(dt)
	seconds += dt
	if math.floor(seconds * 10) % 30 == 0 then
		local register = world.find("Register")
		register.ProximityPrompt.Triggered:Fire(player)
		local hitbox = world.find("Cat")
		if hitbox and hitbox:FindFirstChild("ProximityPrompt") then
			hitbox.ProximityPrompt.Triggered:Fire(player)
		end
		local cart = world.find("Cart")
		if cart then
			cart.ProximityPrompt.Triggered:Fire(player)
		end
	end
	local pad = world.find("BuyPad")
	if pad then
		local lira = player.leaderstats.Lira.Value
		for _, upgrade in Config.Upgrades do
			if not bought[upgrade.id] then
				if lira >= upgrade.cost then
					pad.Touched:Fire(player.Character.HumanoidRootPart)
					if player.leaderstats.Lira.Value == lira - upgrade.cost and world.find(upgrade.id) then
						bought[upgrade.id] = true
						print(string.format("%5.0fs bought %s", seconds, upgrade.id))
					end
				end
				break
			end
		end
	end
end
assert(bought.statue, "could not finish the game")
assert(world.find("BuyPad") == nil, "buy pad should be gone at the end")
assert(player:GetAttribute("Goal") == "Empire complete!")

world.leave(player)
assert(storage.player_1 and storage.player_1.owned.statue, "progress was not saved")

local again = Mock.world(storage)
again.boot()
local returning = again.join(1)
assert(again.find("statue"), "saved buildings did not come back")
assert(returning:GetAttribute("Goal") == "Empire complete!")

local broken = Mock.world(storage)
broken.failLoads = true
broken.boot()
local before = storage.player_1.lira
local unlucky = broken.join(1)
broken.step(61)
broken.leave(unlucky)
assert(storage.player_1.owned.statue and storage.player_1.lira == before, "failed load overwrote the save")

print(string.format("smoke test passed: finished in %.1f minutes of game time (walking not counted)", seconds / 60))
process.exit(0)
