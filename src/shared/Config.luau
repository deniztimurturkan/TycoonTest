-- All tuning numbers live here.
local Config = {
	DataStoreName = "TurkishTycoon_v1",
	AutosaveSeconds = 60,
	MaxLira = 1e12,
	BeltSeconds = 8, -- time for one item to ride the whole belt
	BeltSpacing = 0.06, -- gap between queued items, as a fraction of the belt
	MaxBeltItems = 30,
	HaggleMin = 1.0,
	HaggleMax = 1.5,
	Cat = { minSeconds = 40, maxSeconds = 80, spot = 0.9, tipSeconds = 5 },
	Tea = { everySeconds = 45, boostSeconds = 10, boostSpeed = 26, walkSpeed = 16 },
	Dondurma = { fakes = 3, cooldownSeconds = 60, reward = 600 },

	-- Plot origins. Add a second entry (and raise the server size) for two players.
	PlotOrigins = { { 0, 0, 0 } },
}

-- Bought in this order. kind: dropper (makes money), multiplier, or feature.
Config.Upgrades = {
	{ id = "tray1", name = "Baklava Tray", cost = 0, kind = "dropper", value = 5, every = 2, x = -24, baklava = true,
		line = "Your empire begins. It is one tray." },
	{ id = "tray2", name = "Second Tray", cost = 50, kind = "dropper", value = 5, every = 2, x = -14, baklava = true,
		line = "Two trays! The neighbours are talking." },
	{ id = "tea", name = "Auntie's Tea Stand", cost = 120, kind = "feature",
		line = "Auntie has arrived. You WILL drink tea." },
	{ id = "pistachio", name = "More Pistachio", cost = 250, kind = "multiplier", factor = 2,
		line = "Baklava is now worth double. It is mostly green." },
	{ id = "shop", name = "Baklava Shop", cost = 500, kind = "feature", line = "A real roof. Your mother is almost proud." },
	{ id = "oven", name = "Stone Oven", cost = 900, kind = "dropper", value = 25, every = 2.5, x = -2, baklava = true,
		line = "Grandpa's oven. Do not ask how old." },
	{ id = "dondurma", name = "Dondurma Cart", cost = 2000, kind = "feature",
		line = "Free ice cream! (He will not simply give it to you.)" },
	{ id = "factory", name = "Baklava Factory", cost = 4000, kind = "dropper", value = 80, every = 2, x = 10, baklava = true,
		line = "Industrial syrup. Scientists are concerned." },
	{ id = "clinic", name = "Hair Transplant Clinic", cost = 10000, kind = "dropper", value = 200, every = 4, x = 20,
		baklava = false, line = "They arrive shiny. They leave glorious." },
	{ id = "pistachio2", name = "Illegal Amounts of Pistachio", cost = 20000, kind = "multiplier", factor = 2,
		line = "There is no baklava left. Only pistachio." },
	{ id = "statue", name = "Golden Baklava Statue", cost = 50000, kind = "feature",
		line = "You did it. Tourists weep. The wolf howls." },
}

return Config
