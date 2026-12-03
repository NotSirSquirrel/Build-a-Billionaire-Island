-- Economy: income ticks, collecting, building upgrades (with build timers)
-- and zone unlocks. Every price and requirement is checked here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(script.Parent.Parent.Lib.Net)
local PlayerData = require(script.Parent.PlayerData)
local Monetization = require(script.Parent.Monetization)
local Island = require(script.Parent.Island)
local Pets = require(script.Parent.Pets)

local Economy = {}

-- Base income/sec of all finished buildings (no multipliers).
local function baseIncome(profile): number
	local total = 0
	for _, def in Config.Buildings do
		local state = profile.buildings[def.id]
		if state and state.level > 0 then
			total += Config.incomeAt(def, state.level)
		end
	end
	return total
end

function Economy.multiplier(player: Player): number
	local profile = PlayerData.get(player)
	if not profile then
		return 1
	end
	local mult = Pets.multiplier(player, profile)
	mult *= 1 + Config.estateBonus(profile.home)
	if Monetization.has(player, "DoubleCash") then
		mult *= 2
	end
	if Monetization.boostActive(player) then
		mult *= 2
	end
	return mult
end

function Economy.incomePerSecond(player: Player): number
	local profile = PlayerData.get(player)
	if not profile then
		return 0
	end
	return baseIncome(profile) * Economy.multiplier(player)
end

function Economy.collect(player: Player)
	local profile = PlayerData.get(player)
	if not profile or profile.uncollected < 1 then
		return
	end
	local amount = math.floor(profile.uncollected)
	profile.uncollected -= amount
	PlayerData.addCash(player, amount)
	Net.notify(player, "+" .. Format.money(amount), "cash")
	Economy.sendCash(player)
end

function Economy.upgrade(player: Player, buildingId: unknown)
	if typeof(buildingId) ~= "string" then
		return
	end
	local def = Config.BuildingsById[buildingId]
	local profile = PlayerData.get(player)
	if not def or not profile then
		return
	end
	local state = profile.buildings[def.id]
	if profile.zonesUnlocked < def.zone then
		Net.notify(player, "Unlock " .. Config.Zones[def.zone].name .. " first!", "error")
		return
	end
	if def.pass and not Monetization.has(player, def.pass) then
		Net.notify(player, "Requires the " .. Config.GamePassesByKey[def.pass].name .. " gamepass.", "error")
		return
	end
	if state.readyAt then
		Net.notify(player, def.name .. " is already being upgraded.", "error")
		return
	end
	if state.level >= Config.MaxBuildingLevel then
		Net.notify(player, def.name .. " is max level!", "info")
		return
	end
	local cost = Config.upgradeCost(def, state.level)
	if not PlayerData.spend(player, cost) then
		Net.notify(player, ("You need %s more."):format(Format.money(cost - profile.cash)), "error")
		return
	end
	profile.netWorth += cost
	if state.level == 0 then
		-- first purchase is instant so new players see results right away
		state.level = 1
		Net.notify(player, ("You built a %s!"):format(def.name), "success")
	else
		local seconds = Config.buildTime(state.level + 1, Monetization.has(player, "FastBuilder"))
		state.readyAt = os.time() + seconds
		Net.notify(player, ("Upgrading %s (%s)"):format(def.name, Format.time(seconds)), "info")
	end
	Island.refreshBuilding(player, def.id)
	PlayerData.markDirty(player)
end

local function announceUnlocks(player: Player, home, id: string)
	local unlocked = Config.estateNewlyUnlocked(home, id)
	if #unlocked == 0 then
		return
	end
	local names = {}
	for _, item in unlocked do
		table.insert(names, item.icon .. " " .. item.name)
	end
	task.delay(1.5, function()
		Net.notify(player, "🆕 New builds unlocked: " .. table.concat(names, ", "), "success")
	end)
end

local function bonusText(kind: string): string
	return ("+%d%% income"):format(math.floor(Config.EstateBonus[kind] * 100 + 0.5))
end

-- id = "House" for the next main-house level, otherwise an estate item id.
function Economy.buildEstate(player: Player, id: unknown)
	if typeof(id) ~= "string" then
		return
	end
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local home = profile.home
	local name, cost, seconds, icon
	if id == "House" then
		local nextLevel = Config.HouseLevels[home.level + 1]
		if not nextLevel then
			Net.notify(player, "Your Golden Palace is complete - you're a true billionaire!", "info")
			return
		end
		name, cost, seconds, icon = nextLevel.name, nextLevel.cost, nextLevel.time, "🏠"
	else
		local item = Config.EstateItemsById[id]
		if not item then
			return
		end
		local ok, reason = Config.estateCanBuild(home, item)
		if not ok then
			Net.notify(player, reason or "You can't build that yet", "error")
			return
		end
		name, cost, seconds, icon = item.name, item.cost, item.time or 0, item.icon
	end
	-- furniture is delivered instantly, so only construction is one-at-a-time
	if seconds > 0 and home.readyAt then
		local busy = if home.building == "House" then "your house" else (Config.EstateItemsById[home.building] or { name = "something" }).name
		Net.notify(player, ("Your builders are busy with %s!"):format(busy), "error")
		return
	end
	if not PlayerData.spend(player, cost) then
		Net.notify(player, ("You need %s more for the %s."):format(Format.money(cost - profile.cash), name), "error")
		return
	end
	profile.netWorth += cost
	if seconds > 0 and Monetization.has(player, "FastBuilder") then
		seconds = math.ceil(seconds / 2)
	end
	if seconds <= 0 then
		local item = Config.EstateItemsById[id]
		if id == "House" then
			home.level += 1
		else
			home.items[id] = true
		end
		Net.notify(player, ("%s %s added! %s"):format(icon, name, bonusText(if item then item.kind else "house")), "success")
		announceUnlocks(player, home, id)
		Island.refreshEstate(player, id)
	else
		home.building = id
		home.readyAt = os.time() + seconds
		Net.notify(player, ("%s Building %s (%s)"):format(icon, name, Format.time(seconds)), "info")
		Island.refreshEstate(player, id)
	end
	PlayerData.markDirty(player)
end

function Economy.unlockZone(player: Player, zoneId: unknown)
	if typeof(zoneId) ~= "number" then
		return
	end
	local profile = PlayerData.get(player)
	local zone = Config.Zones[zoneId]
	if not profile or not zone then
		return
	end
	if profile.zonesUnlocked >= zone.id then
		return
	end
	if profile.zonesUnlocked ~= zone.id - 1 then
		Net.notify(player, "Unlock the previous area first!", "error")
		return
	end
	if not PlayerData.spend(player, zone.cost) then
		Net.notify(player, ("You need %s more."):format(Format.money(zone.cost - profile.cash)), "error")
		return
	end
	profile.zonesUnlocked = zone.id
	profile.netWorth += zone.cost
	Net.notify(player, ("🏝️ %s unlocked!"):format(zone.name), "success")
	Island.refreshZones(player)
	PlayerData.markDirty(player)
end

function Economy.sendCash(player: Player)
	local profile = PlayerData.get(player)
	if profile then
		Net.fire(player, "Cash", profile.cash, profile.uncollected, Economy.incomePerSecond(player))
	end
end

local function tick(player: Player, profile, dt: number)
	-- finish construction
	local now = os.time()
	for id, state in profile.buildings do
		if state.readyAt and now >= state.readyAt then
			state.readyAt = nil
			state.level += 1
			local def = Config.BuildingsById[id]
			if def then
				Net.notify(player, ("%s reached level %d!"):format(def.name, state.level), "success")
				Island.refreshBuilding(player, id)
			end
			PlayerData.markDirty(player)
		end
	end

	local home = profile.home
	if home.readyAt and now >= home.readyAt then
		local id = home.building or "House"
		home.readyAt = nil
		home.building = nil
		if id == "House" then
			home.level = math.min(home.level + 1, #Config.HouseLevels)
			local level = Config.HouseLevels[home.level]
			Net.notify(player, ("🏠 %s finished! %s"):format(level.name, bonusText("house")), "success")
		else
			local item = Config.EstateItemsById[id]
			if item then
				home.items[id] = true
				Net.notify(player, ("%s %s finished! %s"):format(item.icon, item.name, bonusText(item.kind)), "success")
			end
		end
		announceUnlocks(player, home, id)
		Island.refreshEstate(player, id)
		PlayerData.markDirty(player)
	end

	local income = Economy.incomePerSecond(player) * dt
	if income <= 0 then
		return
	end
	if Monetization.has(player, "AutoCollect") then
		PlayerData.addCash(player, income + profile.uncollected)
		profile.uncollected = 0
	else
		local cap = math.max(Economy.incomePerSecond(player) * Config.UncollectedCapSeconds, 100)
		profile.uncollected = math.min(cap, profile.uncollected + income)
	end
end

function Economy.start()
	Net.on("Collect", 0.5, Economy.collect)
	Net.on("Upgrade", 0.2, Economy.upgrade)
	Net.on("UnlockZone", 0.5, Economy.unlockZone)
	Net.on("BuildHome", 0.3, Economy.buildEstate)
	Island.HouseTriggered:Connect(Economy.buildEstate)
	Island.PadTriggered:Connect(Economy.upgrade)
	Island.ZoneTriggered:Connect(Economy.unlockZone)
	Island.CollectTouched:Connect(Economy.collect)

	local last = os.clock()
	while true do
		task.wait(1)
		local now = os.clock()
		local dt = math.min(now - last, 5)
		last = now
		for _, player in Players:GetPlayers() do
			local profile = PlayerData.get(player)
			if profile then
				tick(player, profile, dt)
				Economy.sendCash(player)
			end
		end
	end
end

return Economy
