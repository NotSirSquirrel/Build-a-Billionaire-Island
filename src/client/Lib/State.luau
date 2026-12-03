-- Client-side mirror of the server snapshot. Display only - never trusted.
local Remotes = require(script.Parent.Remotes)

local State = {}
State.data = nil :: any
State.clockOffset = 0 -- serverTime - os.time() at last snapshot

local changed = Instance.new("BindableEvent")
local cash = Instance.new("BindableEvent")
State.Changed = changed.Event -- fires with the full snapshot
State.CashChanged = cash.Event -- fires every second

Remotes.on("State", function(snapshot)
	State.data = snapshot
	State.clockOffset = snapshot.serverTime - os.time()
	changed:Fire(snapshot)
end)

Remotes.on("Cash", function(amount, uncollected, incomePerSecond)
	if State.data then
		State.data.cash = amount
		State.data.uncollected = uncollected
		State.data.incomePerSecond = incomePerSecond
	end
	cash:Fire(amount, uncollected, incomePerSecond)
end)

function State.serverNow(): number
	return os.time() + State.clockOffset
end

-- Calls handler now (if data exists) and on every change.
function State.observe(handler)
	if State.data then
		task.spawn(handler, State.data)
	end
	return State.Changed:Connect(handler)
end

return State
