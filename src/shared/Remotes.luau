-- The single list of RemoteEvents. The server creates them at startup;
-- clients only ever wait for them.
return {
	-- server -> client
	"State", -- full player state snapshot
	"Cash", -- lightweight per-second cash tick
	"Notify", -- toast message
	"PetHatched", -- hatch reveal
	-- client -> server
	"Collect",
	"Upgrade", -- (buildingId)
	"UnlockZone", -- (zoneId)
	"BuildHome",
	"AdminCommand", -- (command, arg) - server checks the sender is an admin
	"HatchEgg", -- (eggId)
	"EquipPet", -- (uid)
	"UnequipPet", -- (uid)
	"DeletePet", -- (uid)
	"Visit", -- (userId)
	"GoHome",
	"Like", -- (userId)
}
