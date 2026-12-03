-- Config: every tunable number for Build a Billionaire Island lives here.
-- This module replicates to clients (UI reads it). The server is still the
-- only authority: it re-checks every price, level and requirement.

local Config = {}

Config.StartingCash = 250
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
	{ id = 4, name = "Billionaire Bay", cost = 500000000, center = Vector3.new(0, 0, -165), radius = 70 },
}

---------------------------------------------------------------------------
-- Buildings. offset is relative to the island centre.
-- style: "stand" = low hut, "shop" = 1-3 floor block, "tower" = skyscraper,
--        "mansion" = wide luxury villa
---------------------------------------------------------------------------
Config.Buildings = {
	{ id = "Lemonade", name = "Lemonade Stand", zone = 1, cost = 50, income = 5, style = "stand",
		color = Color3.fromRGB(255, 235, 90), accent = Color3.fromRGB(255, 120, 60), offset = Vector3.new(-50, 0, -35) },
	{ id = "SurfShack", name = "Surf Shack", zone = 1, cost = 300, income = 15, style = "stand",
		color = Color3.fromRGB(80, 200, 255), accent = Color3.fromRGB(255, 255, 255), offset = Vector3.new(-18, 0, -55) },
	{ id = "IceCream", name = "Ice Cream Parlor", zone = 1, cost = 1500, income = 40, style = "shop",
		color = Color3.fromRGB(255, 170, 210), accent = Color3.fromRGB(140, 90, 60), offset = Vector3.new(18, 0, -55) },
	{ id = "Cafe", name = "Beach Cafe", zone = 1, cost = 6000, income = 110, style = "shop",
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
	-- Billionaire Bay: the real billionaire lifestyle
	{ id = "Superyacht", name = "Superyacht", zone = 4, cost = 150000000, income = 180000, style = "yacht",
		color = Color3.fromRGB(250, 250, 255), accent = Color3.fromRGB(30, 50, 110), offset = Vector3.new(0, 0, -245) },
	{ id = "PrivateJet", name = "Private Jet Hangar", zone = 4, cost = 600000000, income = 550000, style = "jet",
		color = Color3.fromRGB(235, 235, 240), accent = Color3.fromRGB(255, 190, 40), offset = Vector3.new(-42, 0, -170) },
	{ id = "GoldMansion", name = "Gold Mega Mansion", zone = 4, cost = 2500000000, income = 1800000, style = "mansion",
		color = Color3.fromRGB(255, 215, 80), accent = Color3.fromRGB(255, 255, 255), offset = Vector3.new(42, 0, -175) },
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
-- Your house: built in stages in the middle of the starter island.
-- Every finished stage adds HomeBonusPerStage to all income.
---------------------------------------------------------------------------
Config.HomeBonusPerStage = 0.10
Config.HomeStages = {
	{ name = "Foundation", cost = 500, time = 0, description = "Clear the lot and pour the foundation" },
	{ name = "Beach Cabin", cost = 3000, time = 8, description = "A cozy log cabin with a porch" },
	{ name = "Front Garden", cost = 12000, time = 12, description = "Picket fence, flower beds, lanterns and palms" },
	{ name = "Family House", cost = 50000, time = 15, description = "A two-storey beach house with a balcony" },
	{ name = "Garage & Car", cost = 150000, time = 18, description = "A garage, driveway and your first sports car" },
	{ name = "Swimming Pool", cost = 400000, time = 20, description = "Pool, sun loungers and a diving board" },
	{ name = "Modern Villa", cost = 1500000, time = 25, description = "Glass walls, wood cladding and a roof terrace" },
	{ name = "Infinity Pool & Gardens", cost = 5000000, time = 30, description = "Glowing pool, hedges, topiary and a fountain" },
	{ name = "Supercar Collection", cost = 15000000, time = 35, description = "Three supercars on the driveway" },
	{ name = "Billionaire Palace", cost = 60000000, time = 40, description = "Marble palace with a golden dome and towers" },
	{ name = "Helipad & Helicopter", cost = 200000000, time = 45, description = "Your own helicopter on a raised helipad" },
	{ name = "Golden Statue", cost = 1000000000, time = 60, description = "A solid gold statue of you, plus fireworks" },
}

---------------------------------------------------------------------------
-- Guide: the "what do I do next?" goals shown at the top of the screen.
-- kind: "build" (building reaches level), "zone" (area unlocked), "pet" (own N pets)
---------------------------------------------------------------------------
Config.Guide = {
	{ kind = "build", id = "Lemonade", level = 1, text = "Build your Lemonade Stand" },
	{ kind = "collect", text = "Walk onto the gold pad to COLLECT your cash" },
	{ kind = "home", stage = 1, text = "Start your house! Build the Foundation" },
	{ kind = "build", id = "Lemonade", level = 3, text = "Upgrade the Lemonade Stand to level 3" },
	{ kind = "home", stage = 2, text = "Build your Beach Cabin" },
	{ kind = "build", id = "SurfShack", level = 1, text = "Build a Surf Shack" },
	{ kind = "build", id = "IceCream", level = 1, text = "Build an Ice Cream Parlor" },
	{ kind = "pet", count = 1, text = "Hatch a pet in the Pets menu (pets boost cash!)" },
	{ kind = "build", id = "Cafe", level = 1, text = "Build the Beach Cafe" },
	{ kind = "home", stage = 3, text = "Give your house a Front Garden" },
	{ kind = "home", stage = 4, text = "Upgrade to a Family House" },
	{ kind = "zone", id = 2, text = "Unlock Palm Bay" },
	{ kind = "build", id = "Souvenir", level = 1, text = "Build a Souvenir Shop" },
	{ kind = "build", id = "Seafood", level = 1, text = "Open a Seafood Restaurant" },
	{ kind = "build", id = "Hotel", level = 1, text = "Build the Boutique Hotel" },
	{ kind = "home", stage = 5, text = "Add a Garage & Car to your house" },
	{ kind = "home", stage = 6, text = "Build a Swimming Pool" },
	{ kind = "zone", id = 3, text = "Unlock Millionaire Cove" },
	{ kind = "home", stage = 7, text = "Upgrade to a Modern Villa" },
	{ kind = "build", id = "Marina", level = 1, text = "Build the Yacht Marina" },
	{ kind = "build", id = "Resort", level = 1, text = "Build the Luxury Resort" },
	{ kind = "build", id = "Mansion", level = 1, text = "Build your Billionaire Mansion" },
	{ kind = "home", stage = 8, text = "Add an Infinity Pool & Gardens" },
	{ kind = "home", stage = 9, text = "Buy a Supercar Collection" },
	{ kind = "home", stage = 10, text = "Upgrade to a Billionaire Palace" },
	{ kind = "zone", id = 4, text = "Unlock Billionaire Bay" },
	{ kind = "build", id = "Superyacht", level = 1, text = "Buy a Superyacht" },
	{ kind = "build", id = "PrivateJet", level = 1, text = "Buy a Private Jet" },
	{ kind = "home", stage = 11, text = "Land a Helicopter on your Helipad" },
	{ kind = "build", id = "GoldMansion", level = 1, text = "Build the Gold Mega Mansion" },
	{ kind = "home", stage = 12, text = "Build your Golden Statue" },
	{ kind = "build", id = "GoldMansion", level = 10, text = "Max out the Gold Mega Mansion - you're a BILLIONAIRE!" },
}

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
