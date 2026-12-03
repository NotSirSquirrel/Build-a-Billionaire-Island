-- Pets: egg hatching, inventory, equipping. Equipped pet ids are published as
-- a player attribute so every client can render followers without extra remotes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(script.Parent.Parent.Lib.Net)
local PlayerData = require(script.Parent.PlayerData)
local Monetization = require(script.Parent.Monetization)

local Pets = {}

local rng = Random.new()

local function findPet(profile, uid: string)
	for index, pet in profile.pets do
		if pet.uid == uid then
			return pet, index
		end
	end
	return nil, nil
end

function Pets.slots(player: Player): number
	return Config.BasePetSlots + (if Monetization.has(player, "ExtraPetSlots") then Config.ExtraPetSlots else 0)
end

-- Only the first `slots` equipped pets count, so losing a pass (or a slow
-- pass check on join) never deletes data - extra pets just go idle.
function Pets.equippedIds(player: Player, profile): { string }
	local ids = {}
	local slots = Pets.slots(player)
	for _, uid in profile.equipped do
		if #ids >= slots then
			break
		end
		local pet = findPet(profile, uid)
		if pet then
			table.insert(ids, pet.id)
		end
	end
	return ids
end

function Pets.multiplier(player: Player, profile): number
	return Config.petMultiplier(Pets.equippedIds(player, profile))
end

local function publish(player: Player)
	local profile = PlayerData.get(player)
	if profile then
		player:SetAttribute("EquippedPets", table.concat(Pets.equippedIds(player, profile), ","))
		PlayerData.markDirty(player)
	end
end

local function roll(egg): string
	local total = 0
	for _, entry in egg.pets do
		total += entry.weight
	end
	local pick = rng:NextNumber(0, total)
	for _, entry in egg.pets do
		pick -= entry.weight
		if pick <= 0 then
			return entry.id
		end
	end
	return egg.pets[#egg.pets].id
end

Pets.publish = publish

-- Give a pet directly (admin testing). Returns false if the inventory is full.
function Pets.give(player: Player, petId: string): boolean
	local profile = PlayerData.get(player)
	if not profile or not Config.PetsById[petId] or #profile.pets >= profile.petCapacity then
		return false
	end
	local uid = tostring(profile.nextPetUid)
	profile.nextPetUid += 1
	table.insert(profile.pets, { uid = uid, id = petId })
	if #profile.equipped < Pets.slots(player) then
		table.insert(profile.equipped, uid)
	end
	return true
end

function Pets.hatch(player: Player, eggId: unknown)
	if typeof(eggId) ~= "string" then
		return
	end
	local egg = Config.EggsById[eggId]
	local profile = PlayerData.get(player)
	if not egg or not profile then
		return
	end
	if #profile.pets >= profile.petCapacity then
		Net.notify(player, "Pet inventory full! Delete pets or expand your inventory.", "error")
		return
	end
	if not PlayerData.spend(player, egg.cost) then
		Net.notify(player, ("You need %s more."):format(Format.money(egg.cost - profile.cash)), "error")
		return
	end
	local petId = roll(egg)
	local uid = tostring(profile.nextPetUid)
	profile.nextPetUid += 1
	table.insert(profile.pets, { uid = uid, id = petId })

	-- auto-equip into a free slot, or swap out the weakest if this one is better
	local def = Config.PetsById[petId]
	if #profile.equipped < Pets.slots(player) then
		table.insert(profile.equipped, uid)
	else
		local weakestIndex, weakestBoost = nil, math.huge
		for index, equippedUid in profile.equipped do
			local pet = findPet(profile, equippedUid)
			local boost = pet and Config.PetsById[pet.id].boost or 0
			if boost < weakestBoost then
				weakestIndex, weakestBoost = index, boost
			end
		end
		if weakestIndex and def.boost > weakestBoost then
			profile.equipped[weakestIndex] = uid
		end
	end

	Net.fire(player, "PetHatched", petId, egg.id)
	publish(player)
end

function Pets.equip(player: Player, uid: unknown)
	local profile = PlayerData.get(player)
	if typeof(uid) ~= "string" or not profile or not findPet(profile, uid) then
		return
	end
	if table.find(profile.equipped, uid) then
		return
	end
	if #profile.equipped >= Pets.slots(player) then
		Net.notify(player, "All pet slots are full. Unequip one first!", "error")
		return
	end
	table.insert(profile.equipped, uid)
	publish(player)
end

function Pets.unequip(player: Player, uid: unknown)
	local profile = PlayerData.get(player)
	if typeof(uid) ~= "string" or not profile then
		return
	end
	local index = table.find(profile.equipped, uid)
	if index then
		table.remove(profile.equipped, index)
		publish(player)
	end
end

function Pets.delete(player: Player, uid: unknown)
	local profile = PlayerData.get(player)
	if typeof(uid) ~= "string" or not profile then
		return
	end
	local _, index = findPet(profile, uid)
	if not index then
		return
	end
	table.remove(profile.pets, index)
	local equippedIndex = table.find(profile.equipped, uid)
	if equippedIndex then
		table.remove(profile.equipped, equippedIndex)
	end
	publish(player)
end

function Pets.start()
	Net.on("HatchEgg", 0.4, Pets.hatch)
	Net.on("EquipPet", 0.1, Pets.equip)
	Net.on("UnequipPet", 0.1, Pets.unequip)
	Net.on("DeletePet", 0.1, Pets.delete)

	PlayerData.Loaded:Connect(publish)
	Monetization.PassGranted:Connect(function(player)
		publish(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		player:SetAttribute("EquippedPets", nil)
	end)
end

return Pets
