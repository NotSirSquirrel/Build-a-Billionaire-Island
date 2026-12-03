local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:WaitForChild("Remotes")

local Remotes = {}

function Remotes.get(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

function Remotes.fire(name: string, ...)
	Remotes.get(name):FireServer(...)
end

function Remotes.on(name: string, handler)
	return Remotes.get(name).OnClientEvent:Connect(handler)
end

return Remotes
