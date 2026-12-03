-- Social: visiting other islands and liking them (one like per visitor per
-- island per server, so it can't be farmed by spamming).
local Players = game:GetService("Players")

local Net = require(script.Parent.Parent.Lib.Net)
local PlayerData = require(script.Parent.PlayerData)
local Island = require(script.Parent.Island)

local Social = {}

local likedBy: { [Player]: { [number]: boolean } } = {}

local function targetFrom(userId: unknown): Player?
	if typeof(userId) ~= "number" then
		return nil
	end
	return Players:GetPlayerByUserId(userId)
end

function Social.start()
	Net.on("Visit", 1, function(player, userId)
		local target = targetFrom(userId)
		if target and Island.teleport(player, target) and target ~= player then
			Net.notify(player, ("Welcome to %s's island! Leave a like ❤️"):format(target.DisplayName), "info")
			Net.notify(target, ("%s is visiting your island!"):format(player.DisplayName), "info")
		end
	end)

	Net.on("GoHome", 1, function(player)
		Island.teleport(player, player)
	end)

	Net.on("Like", 1, function(player, userId)
		local target = targetFrom(userId)
		local profile = target and PlayerData.get(target)
		if not target or not profile then
			return
		end
		if target == player then
			Net.notify(player, "You can't like your own island!", "error")
			return
		end
		likedBy[player] = likedBy[player] or {}
		if likedBy[player][target.UserId] then
			Net.notify(player, "You already liked this island.", "info")
			return
		end
		likedBy[player][target.UserId] = true
		profile.likes += 1
		PlayerData.markDirty(target)
		Net.notify(player, ("You liked %s's island!"):format(target.DisplayName), "success")
		Net.notify(target, ("❤️ %s liked your island!"):format(player.DisplayName), "success")
	end)

	Players.PlayerRemoving:Connect(function(player)
		likedBy[player] = nil
	end)
end

return Social
