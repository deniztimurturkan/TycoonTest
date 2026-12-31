-- lune run tests/run
local process = require("@lune/process")
local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Economy")
local SaveData = require("../src/shared/SaveData")
local Belt = require("../src/shared/Belt")

local failed = 0
local function check(name, condition)
	print((if condition then "ok   " else "FAIL ") .. name)
	if not condition then
		failed += 1
	end
end

local owned = {}
local ok, lira = Economy.buy(Config, owned, 0, "tray1")
check("first tray is free", ok and lira == 0)
check("cannot skip ahead", not Economy.buy(Config, owned, 1e9, "oven"))
check("cannot buy without money", not Economy.buy(Config, owned, 49, "tray2"))
check("cannot buy twice", not Economy.buy(Config, owned, 1e9, "tray1"))
check("haggling never loses money", Economy.haggle(Config, 100, 0) == 100 and Economy.haggle(Config, 100, 1) == 150)

local dirty = SaveData.clean(Config, { lira = -5, till = 0 / 0, owned = { tray1 = true, statue = true } })
check("bad numbers become zero", dirty.lira == 0 and dirty.till == 0)
check("gaps in upgrades are dropped", dirty.owned.tray1 and not dirty.owned.statue)
check("junk save is safe", SaveData.clean(Config, "junk").lira == 0)

local belt = Belt.new()
Belt.add(belt, Config, 0.2, 5)
Belt.add(belt, Config, 0.1, 5)
for _ = 1, 200 do
	Belt.step(belt, Config, 0.1, 0.9)
end
check("cat blocks the belt", #belt.items == 2 and belt.items[1].progress <= 0.9 and belt.items[2].progress < 0.9)
local sold = 0
for _ = 1, 200 do
	sold += #Belt.step(belt, Config, 0.1, nil)
end
check("items sell once the cat leaves", sold == 2)

process.exit(if failed == 0 then 0 else 1)
