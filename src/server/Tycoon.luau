-- One player's empire. Everything is decided here, on the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Belt = require(ReplicatedStorage.Shared.Belt)
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local World = require(script.Parent.World)

local Tycoon = {}
Tycoon.__index = Tycoon

function Tycoon.new(player, origin, data, remote)
	local self = setmetatable({
		player = player,
		data = data,
		remote = remote,
		belt = Belt.new(),
		timers = {},
		clock = 0,
		rng = Random.new(),
		fakes = 0,
		dondurmaReady = 0,
		boostUntil = 0,
		padLock = 0,
		nextTea = Config.Tea.everySeconds,
		cat = nil,
	}, Tycoon)

	self.folder, self.at, self.register = World.plot(workspace, origin)
	self.wolfLabel = World.wolf(self.folder, self.at(14, 0.4, 34))
	self.wolfUntil = 0
	self.nextCat = self.rng:NextNumber(Config.Cat.minSeconds, Config.Cat.maxSeconds)

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	self.liraValue = Instance.new("NumberValue")
	self.liraValue.Name = "Lira"
	self.liraValue.Parent = stats
	stats.Parent = player

	local prompt = World.prompt(self.register, "Haggle & Collect", "Cash Register")
	self.tillLabel = World.label(self.register, "Till: 0", 4)
	prompt.Triggered:Connect(function(who)
		if who == player then
			self:collect(self.rng:NextNumber())
		end
	end)

	for _, upgrade in Config.Upgrades do
		if data.owned[upgrade.id] then
			self:build(upgrade)
		end
	end
	self:refresh()
	self:showButton()
	return self
end

function Tycoon:say(text)
	self.remote:FireClient(self.player, text)
end

function Tycoon:howl(text)
	self.wolfLabel.Text = text
	self.wolfUntil = self.clock + 4
end

function Tycoon:refresh()
	local data = self.data
	self.liraValue.Value = data.lira
	self.tillLabel.Text = "Till: " .. data.till
	local nextOne = Economy.nextUpgrade(Config, data.owned)
	self.player:SetAttribute("Till", data.till)
	self.player:SetAttribute("Income", Economy.incomePerSecond(Config, data.owned))
	self.player:SetAttribute("Goal", if nextOne then nextOne.name .. " - " .. nextOne.cost else "Empire complete!")
end

function Tycoon:showButton()
	if self.button then
		self.button:Destroy()
		self.button = nil
	end
	local upgrade = Economy.nextUpgrade(Config, self.data.owned)
	if not upgrade then
		return
	end
	local pad = World.part(self.folder, "BuyPad", Vector3.new(7, 0.6, 7), self.at(0, 0.7, 2), World.Colors.gold)
	pad.CanCollide = false
	local price = if upgrade.cost == 0 then "FREE" else upgrade.cost .. " lira"
	World.label(pad, upgrade.name .. "\n" .. price, 4)
	self.button = pad
	pad.Touched:Connect(function(hit)
		local character = self.player.Character
		if character and hit:IsDescendantOf(character) and Players:GetPlayerFromCharacter(character) == self.player and self.clock >= self.padLock then
			self:buy(upgrade.id)
		end
	end)
end

function Tycoon:buy(id)
	local ok, lira = Economy.buy(Config, self.data.owned, self.data.lira, id)
	if not ok then
		return false
	end
	self.data.lira = lira
	self.padLock = self.clock + 1 -- no chain-buying while stood on the pad
	local upgrade = Economy.find(Config, id)
	self:build(upgrade)
	self:say(upgrade.line)
	self:howl("AWOOOOO!")
	self:refresh()
	self:showButton()
	return true
end

function Tycoon:build(upgrade)
	local anchor = World.decorate(self.folder, self.at, upgrade)
	if upgrade.kind == "dropper" then
		self.timers[upgrade.id] = 0
	elseif upgrade.id == "dondurma" then
		local prompt = World.prompt(anchor, "Take ice cream", "Dondurma Man")
		prompt.Triggered:Connect(function(who)
			if who == self.player then
				self:dondurma()
			end
		end)
	end
end

function Tycoon:earn(amount)
	self.data.lira = math.min(self.data.lira + amount, Config.MaxLira)
end

function Tycoon:collect(roll)
	if self.data.till <= 0 then
		self:say("The till is empty. Even haggling cannot help.")
		return 0
	end
	local total, factor = Economy.haggle(Config, self.data.till, roll)
	self.data.till = 0
	self:earn(total)
	self:say(string.format("Special price for you, my friend! x%.2f = %d lira", factor, total))
	self:refresh()
	return total
end

local DONDURMA_FAKES = {
	"He hands you the cone... and takes it back.",
	"The cone flips upside down. It is gone.",
	"You are holding only a napkin. He rings his bell.",
}

function Tycoon:dondurma()
	if self.clock < self.dondurmaReady then
		self:say("The dondurma man is resting his wrists.")
		return
	end
	if self.fakes < Config.Dondurma.fakes then
		self.fakes += 1
		self:say(DONDURMA_FAKES[(self.fakes - 1) % #DONDURMA_FAKES + 1])
		return
	end
	self.fakes = 0
	self.dondurmaReady = self.clock + Config.Dondurma.cooldownSeconds
	self:earn(Config.Dondurma.reward)
	self:say("You got the ice cream! Tourists tip you " .. Config.Dondurma.reward .. " lira for surviving.")
	self:refresh()
end

function Tycoon:spawnCat()
	local position = self.at(-32 + 64 * Config.Cat.spot, 3, -18)
	local parts, hitbox = World.cat(self.folder, position)
	self.cat = { parts = parts }
	World.label(hitbox, "Zzz (Management)", 3)
	local prompt = World.prompt(hitbox, "Politely move", "Street Cat")
	prompt.Triggered:Connect(function(who)
		if who == self.player then
			self:shooCat()
		end
	end)
	self:say("A cat is napping on your belt. Production has stopped out of respect.")
end

function Tycoon:shooCat()
	if not self.cat then
		return
	end
	for _, part in self.cat.parts do
		part:Destroy()
	end
	self.cat = nil
	self.nextCat = self.clock + self.rng:NextNumber(Config.Cat.minSeconds, Config.Cat.maxSeconds)
	local tip = math.floor(Economy.incomePerSecond(Config, self.data.owned) * Config.Cat.tipSeconds)
	self:earn(tip)
	self:say("The cat forgives you. +" .. tip .. " lira")
	self:refresh()
end

function Tycoon:setSpeed(speed)
	local character = self.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = speed
	end
end

function Tycoon:dropItem(upgrade)
	local value = Economy.itemValue(Config, self.data.owned, upgrade)
	local start = (upgrade.x + 32) / 64
	local item = Belt.add(self.belt, Config, start, value, nil)
	if not item then
		return
	end
	local color = if upgrade.baklava then World.Colors.pastry else World.Colors.skin
	local shape = if upgrade.baklava then nil else Enum.PartType.Ball
	local part = World.part(self.folder, "Item", Vector3.new(2, 1.2, 2), self.at(upgrade.x, 2.6, -18), color, shape)
	part.CanCollide = false
	part.CanTouch = false
	local topColor = if upgrade.baklava then World.Colors.pistachio else World.Colors.dark
	local top = World.part(part, "Top", Vector3.new(1.4, 0.4, 1.4), part.Position + Vector3.new(0, 0.8, 0), topColor)
	top.CanCollide = false
	top.CanTouch = false
	item.tag = { part = part, top = top }
end

function Tycoon:step(dt)
	self.clock += dt
	local data = self.data

	for _, upgrade in Config.Upgrades do
		if upgrade.kind == "dropper" and data.owned[upgrade.id] then
			self.timers[upgrade.id] += dt
			if self.timers[upgrade.id] >= upgrade.every then
				self.timers[upgrade.id] -= upgrade.every
				self:dropItem(upgrade)
			end
		end
	end

	local sold = Belt.step(self.belt, Config, dt, if self.cat then Config.Cat.spot else nil)
	for _, item in sold do
		data.till = math.min(data.till + item.value, Config.MaxLira)
		item.tag.part:Destroy()
	end
	for _, item in self.belt.items do
		local position = self.at(-32 + 64 * item.progress, 2.6, -18)
		item.tag.part.Position = position
		item.tag.top.Position = position + Vector3.new(0, 0.8, 0)
	end
	if #sold > 0 then
		self:refresh()
	end

	if not self.cat and data.owned.tray2 and self.clock >= self.nextCat then
		self:spawnCat()
	end

	if data.owned.tea and self.clock >= self.nextTea then
		self.nextTea = self.clock + Config.Tea.everySeconds
		self.boostUntil = self.clock + Config.Tea.boostSeconds
		self:setSpeed(Config.Tea.boostSpeed)
		self:say("Auntie refilled your tea. You said no. You are now VERY fast.")
	elseif self.boostUntil > 0 and self.clock >= self.boostUntil then
		self.boostUntil = 0
		self:setSpeed(Config.Tea.walkSpeed)
	end

	if self.wolfUntil > 0 and self.clock >= self.wolfUntil then
		self.wolfUntil = 0
		self.wolfLabel.Text = "Kurt (Head of Morale)"
	end
end

function Tycoon:destroy()
	self.folder:Destroy()
end

return Tycoon
