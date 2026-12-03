-- Config: every tunable number for Build a Billionaire Island lives here.
-- This module replicates to clients (UI reads it). The server is still the
-- only authority: it re-checks every price, level and requirement.

local Config = {}

Config.StartingCash = 100
Config.MaxBuildingLevel = 10
Config.UpgradeCostGrowth = 1.65 -- cost multiplier per level
Config.IncomeGrowth = 1.5 -- income multiplier per level
Config.UncollectedCapSeconds = 600 -- uncollected pool stops filling after 10 min of income
Config.AutosaveInterval = 120
Config.LeaderboardRefresh = 60

-- Set true to pretend every gamepass is owned while testing in Studio.
Config.DebugGrantPassesInStudio = false

---------------------------------------------------------------------------
-- Island zones (unlockable areas)
---------------------------------------------------------------------------
Config.Zones = {
	{ id = 1, name = "Starter Beach", cost = 0, center = Vector3.new(0, 0, 0), radius = 95 },
	{ id = 2, name = "Palm Bay", cost = 25000, center = Vector3.new(165, 0, 0), radius = 70 },
	{ id = 3, name = "Millionaire Cove", cost = 1500000, center = Vector3.new(-165, 0, 0), radius = 70 },
}

---------------------------------------------------------------------------
-- Buildings. offset is relative to the island centre.
-- style: "stand" = low hut, "shop" = 1-3 floor block, "tower" = skyscraper,
--        "mansion" = wide luxury villa
---------------------------------------------------------------------------
Config.Buildings = {
	{ id = "Lemonade", name = "Lemonade Stand", zone = 1, cost = 50, income = 2, style = "stand",
		color = Color3.fromRGB(255, 235, 90), accent = Color3.fromRGB(255, 120, 60), offset = Vector3.new(-50, 0, -35) },
	{ id = "SurfShack", name = "Surf Shack", zone = 1, cost = 400, income = 8, style = "stand",
		color = Color3.fromRGB(80, 200, 255), accent = Color3.fromRGB(255, 255, 255), offset = Vector3.new(-18, 0, -55) },
	{ id = "IceCream", name = "Ice Cream Parlor", zone = 1, cost = 2000, income = 25, style = "shop",
		color = Color3.fromRGB(255, 170, 210), accent = Color3.fromRGB(140, 90, 60), offset = Vector3.new(18, 0, -55) },
	{ id = "Cafe", name = "Beach Cafe", zone = 1, cost = 8000, income = 70, style = "shop",
		color = Color3.fromRGB(255, 180, 80), accent = Color3.fromRGB(120, 70, 40), offset = Vector3.new(50, 0, -35) },
	{ id = "Souvenir", name = "Souvenir Shop", zone = 2, cost = 30000, income = 200, style = "shop",
		color = Color3.fromRGB(120, 230, 160), accent = Color3.fromRGB(30, 120, 90), offset = Vector3.new(140, 0, -35) },
	{ id = "Seafood", name = "Seafood Restaurant", zone = 2, cost = 120000, income = 600, style = "shop",
		color = Color3.fromRGB(80, 140, 255), accent = Color3.fromRGB(255, 255, 255), offset = Vector3.new(195, 0, -5) },
	{ id = "Hotel", name = "Boutique Hotel", zone = 2, cost = 500000, income = 1800, style = "tower",
		color = Color3.fromRGB(240, 240, 250), accent = Color3.fromRGB(60, 90, 220), offset = Vector3.new(150, 0, 35) },
	{ id = "Marina", name = "Yacht Marina", zone = 3, cost = 2000000, income = 5500, style = "shop",
		color = Color3.fromRGB(250, 250, 255), accent = Color3.fromRGB(20, 60, 140), offset = Vector3.new(-140, 0, -35) },
	{ id = "Resort", name = "Luxury Resort", zone = 3, cost = 8000000, income = 16000, style = "tower",
		color = Color3.fromRGB(255, 200, 120), accent = Color3.fromRGB(200, 90, 40), offset = Vector3.new(-195, 0, -5) },
	{ id = "Mansion", name = "Billionaire Mansion", zone = 3, cost = 35000000, income = 50000, style = "mansion",
		color = Color3.fromRGB(255, 255, 255), accent = Color3.fromRGB(255, 200, 40), offset = Vector3.new(-150, 0, 35) },
	-- Exclusive buildings (need a gamepass)
	{ id = "Casino", name = "Golden Casino", zone = 1, cost = 250000, income = 1500, style = "tower", pass = "PremiumBuildings",
		color = Color3.fromRGB(255, 210, 60), accent = Color3.fromRGB(160, 40, 40), offset = Vector3.new(-60, 0, 20) },
	{ id = "SkyLounge", name = "VIP Sky Lounge", zone = 1, cost = 50000, income = 400, style = "tower", pass = "VIP",
		color = Color3.fromRGB(170, 80, 255), accent = Color3.fromRGB(255, 220, 255), offset = Vector3.new(60, 0, 20) },
}

Config.BuildingsById = {}
for index, def in Config.Buildings do
	def.order = index
	Config.BuildingsById[def.id] = def
end

function Config.upgradeCost(def, currentLevel: number): number
	return math.floor(def.cost * Config.UpgradeCostGrowth ^ currentLevel)
end

function Config.incomeAt(def, level: number): number
	if level <= 0 then
		return 0
	end
	return def.income * Config.IncomeGrowth ^ (level - 1)
end

function Config.buildTime(targetLevel: number, fastBuilder: boolean): number
	local seconds = 2 + targetLevel * 2
	if fastBuilder then
		seconds = math.ceil(seconds / 2)
	end
	return seconds
end

---------------------------------------------------------------------------
-- Pets
---------------------------------------------------------------------------
Config.Rarities = {
	Common = { order = 1, color = Color3.fromRGB(200, 200, 200) },
	Uncommon = { order = 2, color = Color3.fromRGB(90, 220, 90) },
	Rare = { order = 3, color = Color3.fromRGB(70, 150, 255) },
	Epic = { order = 4, color = Color3.fromRGB(190, 80, 255) },
	Legendary = { order = 5, color = Color3.fromRGB(255, 190, 30) },
}

Config.Pets = {
	{ id = "Crab", name = "Crab", rarity = "Common", boost = 1.10, color = Color3.fromRGB(240, 80, 60) },
	{ id = "Seagull", name = "Seagull", rarity = "Common", boost = 1.10, color = Color3.fromRGB(245, 245, 245) },
	{ id = "Starfish", name = "Starfish", rarity = "Common", boost = 1.15, color = Color3.fromRGB(255, 150, 80) },
	{ id = "Turtle", name = "Sea Turtle", rarity = "Uncommon", boost = 1.25, color = Color3.fromRGB(60, 170, 90) },
	{ id = "Parrot", name = "Parrot", rarity = "Uncommon", boost = 1.30, color = Color3.fromRGB(40, 200, 80) },
	{ id = "Dolphin", name = "Dolphin", rarity = "Rare", boost = 1.50, color = Color3.fromRGB(100, 160, 230) },
	{ id = "Toucan", name = "Toucan", rarity = "Uncommon", boost = 1.40, color = Color3.fromRGB(30, 30, 30) },
	{ id = "Monkey", name = "Monkey", rarity = "Rare", boost = 1.60, color = Color3.fromRGB(140, 90, 50) },
	{ id = "Flamingo", name = "Flamingo", rarity = "Rare", boost = 1.75, color = Color3.fromRGB(255, 120, 180) },
	{ id = "Jaguar", name = "Jaguar", rarity = "Epic", boost = 2.20, color = Color3.fromRGB(230, 170, 50) },
	{ id = "Octopus", name = "Octopus", rarity = "Epic", boost = 2.40, color = Color3.fromRGB(170, 60, 200) },
	{ id = "GoldenRetriever", name = "Golden Retriever", rarity = "Rare", boost = 2.50, color = Color3.fromRGB(230, 190, 100) },
	{ id = "Shark", name = "Shark", rarity = "Epic", boost = 3.00, color = Color3.fromRGB(120, 130, 150) },
	{ id = "GoldenLion", name = "Golden Lion", rarity = "Legendary", boost = 4.50, color = Color3.fromRGB(255, 200, 40) },
	{ id = "MoneyDragon", name = "Money Dragon", rarity = "Legendary", boost = 6.00, color = Color3.fromRGB(60, 220, 120) },
}

Config.PetsById = {}
for _, pet in Config.Pets do
	Config.PetsById[pet.id] = pet
end

-- weights are relative chances inside each egg
Config.Eggs = {
	{ id = "Beach", name = "Beach Egg", cost = 1000, color = Color3.fromRGB(255, 230, 160), pets = {
		{ id = "Crab", weight = 35 }, { id = "Seagull", weight = 30 }, { id = "Starfish", weight = 20 },
		{ id = "Turtle", weight = 9 }, { id = "Parrot", weight = 5 }, { id = "Dolphin", weight = 1 },
	} },
	{ id = "Tropical", name = "Tropical Egg", cost = 100000, color = Color3.fromRGB(120, 230, 140), pets = {
		{ id = "Toucan", weight = 45 }, { id = "Monkey", weight = 30 }, { id = "Flamingo", weight = 18 },
		{ id = "Jaguar", weight = 5 }, { id = "Octopus", weight = 2 },
	} },
	{ id = "Golden", name = "Golden Egg", cost = 10000000, color = Color3.fromRGB(255, 205, 50), pets = {
		{ id = "GoldenRetriever", weight = 60 }, { id = "Shark", weight = 30 }, { id = "GoldenLion", weight = 8 },
		{ id = "MoneyDragon", weight = 2 },
	} },
}

Config.EggsById = {}
for _, egg in Config.Eggs do
	Config.EggsById[egg.id] = egg
end

Config.BasePetSlots = 3
Config.ExtraPetSlots = 3 -- from the Extra Pet Slots gamepass
Config.BasePetInventory = 30
Config.PetInventoryExpansion = 30 -- per developer product purchase
Config.MaxPetInventory = 300

-- Pet boosts are additive: two 1.5x pets = 2.0x total, not 2.25x.
function Config.petMultiplier(petIds: { string }): number
	local total = 1
	for _, petId in petIds do
		local def = Config.PetsById[petId]
		if def then
			total += def.boost - 1
		end
	end
	return total
end

---------------------------------------------------------------------------
-- Monetization. Replace the 0 ids with your real ids from the Creator Hub.
---------------------------------------------------------------------------
Config.GamePasses = {
	{ key = "VIP", name = "VIP Island", price = 399, id = 0,
		description = "Unlocks the VIP Sky Lounge, a VIP chat tag and a gold name sign." },
	{ key = "DoubleCash", name = "2x Cash", price = 249, id = 0, description = "Double all business earnings forever." },
	{ key = "AutoCollect", name = "Auto Collect", price = 149, id = 0,
		description = "Income goes straight into your wallet." },
	{ key = "PremiumBuildings", name = "Premium Buildings", price = 299, id = 0,
		description = "Unlocks the exclusive Golden Casino." },
	{ key = "ExtraPetSlots", name = "Extra Pet Slots", price = 99, id = 0, description = "Equip 3 more pets." },
	{ key = "FastBuilder", name = "Fast Builder", price = 199, id = 0, description = "Building upgrades finish 2x faster." },
}

Config.Products = {
	{ key = "Cash5k", name = "5,000 Cash", price = 29, id = 0, cash = 5000 },
	{ key = "Cash25k", name = "25,000 Cash", price = 99, id = 0, cash = 25000 },
	{ key = "Cash100k", name = "100,000 Cash", price = 249, id = 0, cash = 100000 },
	{ key = "Boost15", name = "15-min 2x Cash Boost", price = 49, id = 0, boostSeconds = 15 * 60 },
	{ key = "InstantBuild", name = "Instant Building Upgrade", price = 39, id = 0, instantBuild = true },
	{ key = "PetInventory", name = "Pet Inventory Expansion", price = 79, id = 0, petInventory = 30 },
}

Config.GamePassesByKey = {}
for _, pass in Config.GamePasses do
	Config.GamePassesByKey[pass.key] = pass
end
Config.ProductsByKey = {}
for _, product in Config.Products do
	Config.ProductsByKey[product.key] = product
end

---------------------------------------------------------------------------
-- World layout
---------------------------------------------------------------------------
Config.MaxPlots = 8
Config.PlotRingRadius = 640
Config.WaterLevel = 0
Config.LandHeight = 6 -- top of the grass above sea level

return Config
