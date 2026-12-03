-- Sync: sends each player a full state snapshot whenever their data changes
-- (batched per frame so many changes in one frame cost one remote call).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(script.Parent.Parent.Lib.Net)
local PlayerData = require(script.Parent.PlayerData)
local Monetization = require(script.Parent.Monetization)
local Economy = require(script.Parent.Economy)
local Pets = require(script.Parent.Pets)

local Sync = {}

local function snapshot(player: Player, profile)
	local buildings = {}
	for id, state in profile.buildings do
		buildings[id] = { level = state.level, readyAt = state.readyAt }
	end
	return {
		cash = profile.cash,
		uncollected = profile.uncollected,
		incomePerSecond = Economy.incomePerSecond(player),
		multiplier = Economy.multiplier(player),
		buildings = buildings,
		zonesUnlocked = profile.zonesUnlocked,
		home = { stage = profile.home.stage, readyAt = profile.home.readyAt },
		pets = profile.pets,
		equipped = profile.equipped,
		petSlots = Pets.slots(player),
		petCapacity = profile.petCapacity,
		passes = Monetization.ownedList(player),
		boostUntil = profile.boostUntil,
		likes = profile.likes,
		netWorth = profile.netWorth,
		totalEarned = profile.totalEarned,
		serverTime = os.time(),
		maxLevel = Config.MaxBuildingLevel,
	}
end

function Sync.start()
	RunService.Heartbeat:Connect(function()
		for _, player in PlayerData.takeDirty() do
			local profile = PlayerData.get(player)
			if profile and player.Parent then
				Net.fire(player, "State", snapshot(player, profile))
			end
		end
	end)
end

return Sync
