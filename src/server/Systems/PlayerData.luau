-- PlayerData: loads, session-locks, autosaves and releases player profiles.
-- Other systems read/modify profiles through PlayerData.get(player) and then
-- call PlayerData.markDirty(player) so the client gets a fresh snapshot.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Signal = require(script.Parent.Parent.Lib.Signal)

local PlayerData = {}
PlayerData.Loaded = Signal.new() -- (player, profile)
PlayerData.Releasing = Signal.new() -- (player, profile) just before the final save

local STORE_NAME = "BillionaireIsland_PlayerData_v1"
local SCHEMA_VERSION = 1
local LOCK_EXPIRE_SECONDS = 30 * 60
local LOAD_ATTEMPTS = 6

local store: DataStore? = nil
local profiles: { [Player]: any } = {}
local dirty: { [Player]: boolean } = {}
local saving: { [Player]: boolean } = {}

local function defaultProfile()
	local buildings = {}
	for _, def in Config.Buildings do
		buildings[def.id] = { level = 0 }
	end
	return {
		schema = SCHEMA_VERSION,
		cash = Config.StartingCash,
		uncollected = 0,
		buildings = buildings,
		zonesUnlocked = 1,
		home = { level = 0, items = {} }, -- { level, items = {[id]=true}, building? = "House"|itemId, readyAt? }
		pets = {}, -- array of { uid = string, id = petId }
		equipped = {}, -- array of uids
		nextPetUid = 1,
		petCapacity = Config.BasePetInventory,
		boostUntil = 0,
		likes = 0,
		netWorth = 0, -- total cash invested in the island
		totalEarned = 0,
		receipts = {}, -- recent purchase ids, newest last (idempotent ProcessReceipt)
	}
end

-- Fill in anything missing from older saves. Bump SCHEMA_VERSION and add
-- explicit migration steps here when the shape changes.
local function reconcile(data)
	local template = defaultProfile()
	for key, value in template do
		if data[key] == nil then
			data[key] = value
		end
	end
	for id, building in template.buildings do
		if data.buildings[id] == nil then
			data.buildings[id] = building
		end
	end
	-- old saves had a single 12-stage house: turn it into the estate
	local home = data.home
	if home.stage ~= nil then
		local stage = home.stage + (if home.readyAt then 1 else 0)
		local levels = { 0, 1, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5 }
		local items = {}
		local function give(id: string, fromStage: number)
			if stage >= fromStage then
				items[id] = true
			end
		end
		give("Garden", 3)
		give("Garage", 5)
		give("Pool", 6)
		give("Fountain", 8)
		give("CarCollection", 9)
		give("Helipad", 11)
		give("Statue", 12)
		data.home = { level = levels[math.clamp(stage, 0, 12) + 1], items = items }
	end
	data.home.items = data.home.items or {}
	data.home.level = data.home.level or 0
	data.schema = SCHEMA_VERSION
	return data
end

local function keyFor(userId: number): string
	return "u_" .. userId
end

-- Returns (data | false-for-new-player) or nil + error
local function loadFromStore(userId: number)
	if not store then
		return false
	end
	local lastErr
	for attempt = 1, LOAD_ATTEMPTS do
		local result
		local ok, err = pcall(function()
			store:UpdateAsync(keyFor(userId), function(record)
				record = record or {}
				local lock = record.lock
				local lockedElsewhere = lock and lock.job ~= game.JobId and os.time() - lock.time < LOCK_EXPIRE_SECONDS
				if lockedElsewhere and attempt < LOAD_ATTEMPTS then
					result = "locked"
					return nil -- cancel write, try again shortly
				end
				record.lock = { job = game.JobId, time = os.time() }
				result = record.data or false
				return record
			end)
		end)
		if ok and result ~= "locked" then
			return result
		end
		lastErr = if ok then "session locked by another server" else err
		if not ok and RunService:IsStudio() then
			break -- Studio without API access: fail fast and use a temporary profile
		end
		task.wait(attempt * 2)
	end
	return nil, lastErr
end

local function saveToStore(player: Player, release: boolean): boolean
	local profile = profiles[player]
	if not store or not profile then
		return false
	end
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			store:UpdateAsync(keyFor(player.UserId), function(record)
				record = record or {}
				if record.lock and record.lock.job ~= game.JobId then
					return nil -- another server owns this profile now; never overwrite it
				end
				record.data = profile
				record.lock = if release then nil else { job = game.JobId, time = os.time() }
				return record
			end)
		end)
		if ok then
			return true
		end
		warn(("[PlayerData] save attempt %d failed for %s: %s"):format(attempt, player.Name, tostring(err)))
		task.wait(attempt)
	end
	return false
end

local function updateLeaderstats(player: Player, profile)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		return
	end
	stats["Net Worth"].Value = Format.money(profile.netWorth)
	stats.Likes.Value = profile.likes
end

local function onPlayerAdded(player: Player)
	local data, err = loadFromStore(player.UserId)
	if data == nil then
		if RunService:IsStudio() then
			warn("[PlayerData] DataStore unavailable in Studio, using a temporary profile: " .. tostring(err))
			data = false
			store = nil -- stop retrying saves for the rest of this Studio session
		else
			player:Kick("We couldn't load your island. Please rejoin in a moment!")
			return
		end
	end
	if not player.Parent then
		-- left while loading: release the lock we just took
		profiles[player] = reconcile(data or defaultProfile())
		saveToStore(player, true)
		profiles[player] = nil
		return
	end

	local profile = reconcile(data or defaultProfile())
	profiles[player] = profile

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local netWorth = Instance.new("StringValue")
	netWorth.Name = "Net Worth"
	netWorth.Parent = stats
	local likes = Instance.new("IntValue")
	likes.Name = "Likes"
	likes.Parent = stats
	stats.Parent = player
	updateLeaderstats(player, profile)

	PlayerData.Loaded:Fire(player, profile)
	dirty[player] = true
end

local function onPlayerRemoving(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	PlayerData.Releasing:Fire(player, profile)
	saving[player] = true
	saveToStore(player, true)
	saving[player] = nil
	profiles[player] = nil
	dirty[player] = nil
end

-- Wipe a profile back to a brand-new player (admin testing). Keeps purchase
-- receipts so Robux purchases can never be granted twice.
function PlayerData.reset(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	local receipts = profile.receipts
	table.clear(profile)
	for key, value in defaultProfile() do
		profile[key] = value
	end
	profile.receipts = receipts
	PlayerData.markDirty(player)
end

function PlayerData.get(player: Player)
	return profiles[player]
end

function PlayerData.all()
	return profiles
end

function PlayerData.markDirty(player: Player)
	if profiles[player] then
		dirty[player] = true
		updateLeaderstats(player, profiles[player])
	end
end

-- Returns and clears the dirty set (used by Sync).
function PlayerData.takeDirty(): { Player }
	local list = {}
	for player in dirty do
		table.insert(list, player)
	end
	table.clear(dirty)
	return list
end

-- Save immediately (used after Robux purchases so they are never lost).
function PlayerData.saveNow(player: Player): boolean
	if not store then
		return true -- Studio without DataStores: nothing to persist
	end
	return saveToStore(player, false)
end

function PlayerData.addCash(player: Player, amount: number)
	local profile = profiles[player]
	if profile and amount > 0 then
		profile.cash += amount
		profile.totalEarned += amount
	end
end

function PlayerData.spend(player: Player, amount: number): boolean
	local profile = profiles[player]
	if not profile or amount < 0 or profile.cash < amount then
		return false
	end
	profile.cash -= amount
	return true
end

function PlayerData.init()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[PlayerData] DataStores disabled: " .. tostring(result))
	end
end

function PlayerData.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	game:BindToClose(function()
		local pending = 0
		for player in profiles do
			if not saving[player] then
				pending += 1
				task.spawn(function()
					saveToStore(player, true)
					pending -= 1
				end)
			end
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.2)
		end
	end)

	while true do
		task.wait(Config.AutosaveInterval)
		for player in profiles do
			task.spawn(saveToStore, player, false)
		end
	end
end

return PlayerData
