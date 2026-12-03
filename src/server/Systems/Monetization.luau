-- Monetization: gamepass ownership cache + developer product receipts.
-- ProcessReceipt is idempotent: purchase ids are stored on the profile and the
-- profile is saved before PurchaseGranted is returned.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Signal = require(script.Parent.Parent.Lib.Signal)
local Net = require(script.Parent.Parent.Lib.Net)
local PlayerData = require(script.Parent.PlayerData)

local Monetization = {}
Monetization.PassGranted = Signal.new() -- (player, passKey)

local MAX_STORED_RECEIPTS = 100

local owned: { [Player]: { [string]: boolean } } = {}
local passKeyById: { [number]: string } = {}
local productById: { [number]: any } = {}

for _, pass in Config.GamePasses do
	if pass.id ~= 0 then
		passKeyById[pass.id] = pass.key
	end
end
for _, product in Config.Products do
	if product.id ~= 0 then
		productById[product.id] = product
	end
end

function Monetization.has(player: Player, passKey: string): boolean
	if Config.DebugGrantPassesInStudio and RunService:IsStudio() then
		return true
	end
	local passes = owned[player]
	return passes ~= nil and passes[passKey] == true
end

function Monetization.ownedList(player: Player): { [string]: boolean }
	local result = {}
	for _, pass in Config.GamePasses do
		result[pass.key] = Monetization.has(player, pass.key)
	end
	return result
end

function Monetization.boostActive(player: Player): boolean
	local profile = PlayerData.get(player)
	return profile ~= nil and profile.boostUntil > os.time()
end

local function grantPass(player: Player, key: string)
	owned[player] = owned[player] or {}
	if not owned[player][key] then
		owned[player][key] = true
		Monetization.PassGranted:Fire(player, key)
		PlayerData.markDirty(player)
	end
end

-- Admin testing: grant a pass for this session only (not saved, not a purchase).
function Monetization.debugGrant(player: Player, key: string)
	if Config.GamePassesByKey[key] then
		grantPass(player, key)
	end
end

local function loadPasses(player: Player)
	owned[player] = owned[player] or {}
	for _, pass in Config.GamePasses do
		if pass.id ~= 0 then
			local ok, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
			if ok and has then
				grantPass(player, pass.key)
			end
		end
	end
end

local function applyProduct(player: Player, profile, product)
	if product.cash then
		profile.cash += product.cash
		Net.notify(player, ("+%s added to your wallet!"):format(Format.money(product.cash)), "success")
	end
	if product.boostSeconds then
		profile.boostUntil = math.max(profile.boostUntil, os.time()) + product.boostSeconds
		Net.notify(player, "2x Cash Boost active!", "success")
	end
	if product.instantBuild then
		local finished = 0
		for _, building in profile.buildings do
			if building.readyAt then
				building.readyAt = 0 -- Economy completes it on the next tick
				finished += 1
			end
		end
		if profile.home.readyAt then
			profile.home.readyAt = 0
			finished += 1
		end
		if finished == 0 then
			-- nothing under construction: refund as a cash bonus so the purchase is never wasted
			local bonus = 5000
			profile.cash += bonus
			Net.notify(player, ("No upgrades in progress - here's %s instead!"):format(Format.money(bonus)), "info")
		else
			Net.notify(player, "Construction finished instantly!", "success")
		end
	end
	if product.petInventory then
		profile.petCapacity = math.min(Config.MaxPetInventory, profile.petCapacity + product.petInventory)
		Net.notify(player, ("Pet inventory expanded to %d!"):format(profile.petCapacity), "success")
	end
end

local function processReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local profile = player and PlayerData.get(player)
	if not player or not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = receipt.PurchaseId
	if table.find(profile.receipts, purchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local product = productById[receipt.ProductId]
	if not product then
		warn("[Monetization] unknown product id " .. tostring(receipt.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	applyProduct(player, profile, product)
	table.insert(profile.receipts, purchaseId)
	while #profile.receipts > MAX_STORED_RECEIPTS do
		table.remove(profile.receipts, 1)
	end
	PlayerData.markDirty(player)

	if not PlayerData.saveNow(player) then
		-- Roll back is unsafe (player may have spent it); keep it and let Roblox retry.
		-- The receipt id is recorded, so the retry will not double-grant once saved.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Monetization.init()
	MarketplaceService.ProcessReceipt = processReceipt
end

function Monetization.start()
	PlayerData.Loaded:Connect(function(player)
		loadPasses(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local key = passKeyById[passId]
		if purchased and key then
			grantPass(player, key)
			Net.notify(player, ("Thanks! %s unlocked."):format(Config.GamePassesByKey[key].name), "success")
		end
	end)
end

return Monetization
