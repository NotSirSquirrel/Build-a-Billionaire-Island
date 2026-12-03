-- Admin: testing powers for the game's owner (and anyone in ADMIN_USER_IDS).
-- Lives in ServerScriptService, so clients can't read or change the admin list,
-- and every command re-checks the sender on the server.
--
-- Who is an admin:
--   * the game's owner (if the game is owned by a user, not a group)
--   * every user id in ADMIN_USER_IDS below
--   * everyone while testing in Roblox Studio
--
-- Chat commands (admins only):  ;cash 1m   ;setcash 500k   ;max   ;zones   ;finish
--   ;house 3   ;estate   ;item Pool   ;pets   ;pet Shark   ;passes   ;boost   ;reset
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(script.Parent.Parent.Lib.Net)
local PlayerData = require(script.Parent.PlayerData)
local Monetization = require(script.Parent.Monetization)
local Island = require(script.Parent.Island)
local Pets = require(script.Parent.Pets)

-- Add Roblox user ids here to make friends / co-developers admins in live games.
-- (Find a user id in the URL of their profile: roblox.com/users/<id>/profile)
local ADMIN_USER_IDS: { number } = {}

local MAX_CASH = 1e15

local Admin = {}

function Admin.isAdmin(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then
		return true
	end
	return table.find(ADMIN_USER_IDS, player.UserId) ~= nil
end

-- "1.5m" -> 1500000, "250k" -> 250000, "3b", "2t"
local function parseAmount(value: unknown): number?
	if typeof(value) == "number" then
		return value
	end
	if typeof(value) ~= "string" then
		return nil
	end
	local number, suffix = string.match(string.lower(value), "^%s*([%d%.]+)%s*([kmbt]?)%s*$")
	local n = tonumber(number)
	if not n then
		return nil
	end
	local scale = ({ k = 1e3, m = 1e6, b = 1e9, t = 1e12 })[suffix] or 1
	return n * scale
end

local COMMANDS: { [string]: (Player, any, any) -> string? } = {}

function COMMANDS.cash(player, profile, arg)
	local amount = parseAmount(arg)
	if not amount or amount <= 0 then
		return "Usage: ;cash 1m"
	end
	profile.cash = math.min(MAX_CASH, profile.cash + amount)
	return "+" .. Format.money(amount)
end

function COMMANDS.setcash(player, profile, arg)
	local amount = parseAmount(arg)
	if not amount or amount < 0 then
		return "Usage: ;setcash 500k"
	end
	profile.cash = math.min(MAX_CASH, amount)
	return "Cash set to " .. Format.money(profile.cash)
end

function COMMANDS.zones(player, profile)
	profile.zonesUnlocked = #Config.Zones
	Island.refreshZones(player)
	return "All areas unlocked"
end

function COMMANDS.max(player, profile)
	profile.zonesUnlocked = #Config.Zones
	for _, state in profile.buildings do
		state.level = Config.MaxBuildingLevel
		state.readyAt = nil
	end
	Island.refreshZones(player)
	return "Every business is max level"
end

function COMMANDS.finish(player, profile)
	for _, state in profile.buildings do
		if state.readyAt then
			state.readyAt = 0
		end
	end
	if profile.home.readyAt then
		profile.home.readyAt = 0
	end
	return "Finishing all construction"
end

function COMMANDS.house(player, profile, arg)
	local level = tonumber(arg)
	if not level then
		return "Usage: ;house 0-" .. #Config.HouseLevels
	end
	profile.home.level = math.clamp(math.floor(level), 0, #Config.HouseLevels)
	if profile.home.building == "House" then
		profile.home.building = nil
		profile.home.readyAt = nil
	end
	Island.refreshEstate(player)
	return "House set to level " .. profile.home.level
end

-- the whole estate: max house, every outdoor build and every piece of furniture
function COMMANDS.estate(player, profile)
	local home = profile.home
	home.level = #Config.HouseLevels
	home.building = nil
	home.readyAt = nil
	for _, item in Config.EstateItems do
		home.items[item.id] = true
	end
	Island.refreshEstate(player)
	return "Your whole estate is built!"
end

-- builds/removes one estate item by id or name: ;item Pool
function COMMANDS.item(player, profile, arg)
	if typeof(arg) ~= "string" then
		return "Usage: ;item Pool"
	end
	for _, item in Config.EstateItems do
		if string.lower(item.id) == string.lower(arg) or string.lower(item.name) == string.lower(arg) then
			local home = profile.home
			home.items[item.id] = if home.items[item.id] then nil else true
			Island.refreshEstate(player, item.id)
			return ("%s %s"):format(item.name, if home.items[item.id] then "added" else "removed")
		end
	end
	return "No estate item called " .. arg
end

function COMMANDS.pet(player, profile, arg)
	if typeof(arg) ~= "string" then
		return "Usage: ;pet Shark"
	end
	-- accept ids or names, any capitalisation
	for _, def in Config.Pets do
		if string.lower(def.id) == string.lower(arg) or string.lower(def.name) == string.lower(arg) then
			if Pets.give(player, def.id) then
				Pets.publish(player)
				Net.fire(player, "PetHatched", def.id, "Golden")
				return nil
			end
			return "Pet inventory is full"
		end
	end
	return "No pet called " .. arg
end

function COMMANDS.pets(player, profile)
	local given = 0
	for _, def in Config.Pets do
		if Pets.give(player, def.id) then
			given += 1
		end
	end
	Pets.publish(player)
	return ("Gave %d pets"):format(given)
end

function COMMANDS.passes(player)
	for _, pass in Config.GamePasses do
		Monetization.debugGrant(player, pass.key)
	end
	Pets.publish(player)
	return "All gamepasses on (this session only)"
end

function COMMANDS.boost(player, profile)
	profile.boostUntil = math.max(profile.boostUntil, os.time()) + 15 * 60
	return "+15 min 2x boost"
end

function COMMANDS.reset(player)
	PlayerData.reset(player)
	Island.refreshZones(player)
	Island.refreshEstate(player)
	Pets.publish(player)
	return "Your data was reset"
end

local function run(player: Player, command: unknown, arg: unknown)
	if not Admin.isAdmin(player) then
		return -- silently ignore: non-admins never see the panel
	end
	if typeof(command) ~= "string" then
		return
	end
	local handler = COMMANDS[string.lower(command)]
	local profile = PlayerData.get(player)
	if not handler or not profile then
		Net.notify(player, "Unknown admin command: " .. command, "error")
		return
	end
	local message = handler(player, profile, arg)
	PlayerData.markDirty(player)
	if message then
		Net.notify(player, "🛠 " .. message, "success")
	end
end

function Admin.start()
	Net.on("AdminCommand", 0.1, run)

	local function onPlayer(player: Player)
		player:SetAttribute("IsAdmin", Admin.isAdmin(player))
		player.Chatted:Connect(function(message)
			local prefix = string.sub(message, 1, 1)
			if prefix ~= ";" and prefix ~= "/" then
				return
			end
			local command, arg = string.match(string.sub(message, 2), "^(%S+)%s*(.*)$")
			if command and COMMANDS[string.lower(command)] then
				run(player, command, if arg ~= "" then arg else nil)
			end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
end

return Admin
