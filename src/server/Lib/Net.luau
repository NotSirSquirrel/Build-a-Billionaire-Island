-- Net: creates every RemoteEvent from Shared/Remotes and wraps handlers with
-- a per-player rate limit and error isolation. All handlers must still
-- validate their arguments - the client can send anything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local REMOTE_NAMES = require(ReplicatedStorage.Shared.Remotes)

local Net = {}

local folder = Instance.new("Folder")
folder.Name = "Remotes"
local remotes: { [string]: RemoteEvent } = {}
for _, name in REMOTE_NAMES do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	remotes[name] = remote
end
folder.Parent = ReplicatedStorage

local lastCall: { [Player]: { [string]: number } } = {}
Players.PlayerRemoving:Connect(function(player)
	lastCall[player] = nil
end)

local function get(name: string): RemoteEvent
	local remote = remotes[name]
	assert(remote, "Unknown remote " .. name)
	return remote
end

-- handler(player, ...) ; cooldown in seconds between accepted calls
function Net.on(name: string, cooldown: number, handler: (Player, ...any) -> ())
	get(name).OnServerEvent:Connect(function(player, ...)
		local calls = lastCall[player]
		if not calls then
			calls = {}
			lastCall[player] = calls
		end
		local now = os.clock()
		if calls[name] and now - calls[name] < cooldown then
			return
		end
		calls[name] = now
		local ok, err = pcall(handler, player, ...)
		if not ok then
			warn(("[Net] %s handler failed for %s: %s"):format(name, player.Name, tostring(err)))
		end
	end)
end

function Net.fire(player: Player, name: string, ...)
	get(name):FireClient(player, ...)
end

function Net.fireAll(name: string, ...)
	get(name):FireAllClients(...)
end

function Net.notify(player: Player, message: string, kind: string?)
	get("Notify"):FireClient(player, message, kind or "info")
end

return Net
