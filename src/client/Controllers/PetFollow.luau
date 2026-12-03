-- PetFollow: renders every player's equipped pets as animated companions.
-- Pets hop while their owner walks, float and bob while idle, and flap / wag /
-- wiggle the whole time. Purely visual and local.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetModels = require(ReplicatedStorage.Shared.PetModels)

local PetFollow = {}

type Follower = { model: Model, index: number, count: number, position: Vector3, phase: number }

local folder = Instance.new("Folder")
folder.Name = "PetVisuals"
folder.Parent = workspace

local followers: { [Player]: { Follower } } = {}

local function clear(player: Player)
	for _, follower in followers[player] or {} do
		follower.model:Destroy()
	end
	followers[player] = nil
end

local function rebuild(player: Player)
	local old = followers[player]
	local raw = player:GetAttribute("EquippedPets")
	local list = {}
	if typeof(raw) == "string" and raw ~= "" then
		local ids = string.split(raw, ",")
		for index, id in ids do
			local model = PetModels.build(id)
			model.Parent = folder
			-- spawn new pets where the old ones were (or at the player)
			local start = if old and old[index] then old[index].position else nil
			if not start then
				local character = player.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				start = if hrp then hrp.Position else Vector3.zero
			end
			table.insert(list, { model = model, index = index, count = #ids, position = start, phase = index * 1.3 })
		end
	end
	clear(player)
	followers[player] = list
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("EquippedPets"):Connect(function()
		rebuild(player)
	end)
	rebuild(player)
end

function PetFollow.start()
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(clear)
	for _, player in Players:GetPlayers() do
		watch(player)
	end

	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		t += dt
		local alpha = 1 - math.exp(-8 * dt)
		for player, list in followers do
			local character = player.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp then
				local moving = hrp.AssemblyLinearVelocity.Magnitude > 2
				for _, f in list do
					-- fan out in an arc behind the player
					local spread = (f.index - (f.count + 1) / 2) * 3.6
					local goal = (hrp.CFrame * CFrame.new(spread, -1.2, 5 + math.abs(spread) * 0.3)).Position
					f.position = f.position:Lerp(goal, alpha)
					local lift
					if moving then
						lift = math.abs(math.sin(t * 9 + f.phase)) * 1.4 -- hop
					else
						lift = 0.8 + math.sin(t * 2.5 + f.phase) * 0.35 -- float
					end
					local look = hrp.CFrame.LookVector
					local position = f.position + Vector3.new(0, lift, 0)
					-- models face -Z and lookAt points -Z at the target, so pets face where the player faces
					local face = CFrame.lookAt(position, position + Vector3.new(look.X, 0, look.Z))
					local tilt = if moving then CFrame.Angles(math.sin(t * 9 + f.phase) * 0.15, 0, 0) else CFrame.identity
					PetModels.pose(f.model, face * tilt, t + f.phase, moving)
				end
			end
		end
	end)
end

return PetFollow
