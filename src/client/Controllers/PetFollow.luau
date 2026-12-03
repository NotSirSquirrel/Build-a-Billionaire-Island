-- PetFollow: renders every player's equipped pets as bobbing companions that
-- follow behind them. Purely visual and local, so it costs no server work.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local PetFollow = {}

type Follower = { model: Model, root: BasePart, index: number, count: number }

local folder = Instance.new("Folder")
folder.Name = "PetVisuals"
folder.Parent = workspace

local followers: { [Player]: { Follower } } = {}

local function makePet(def): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = def.id
	local body = Instance.new("Part")
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.new(2.4, 2.4, 2.4)
	body.Color = def.color
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	body.CastShadow = false
	body.TopSurface = Enum.SurfaceType.Smooth
	body.BottomSurface = Enum.SurfaceType.Smooth
	body.Parent = model
	for _, side in { -1, 1 } do
		local eye = Instance.new("Part")
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.new(0.6, 0.6, 0.6)
		eye.Color = Color3.fromRGB(20, 20, 20)
		eye.Anchored = true
		eye.CanCollide = false
		eye.CanQuery = false
		eye.Name = "Eye"
		eye:SetAttribute("Offset", Vector3.new(side * 0.5, 0.35, -1.0))
		eye.Parent = model
	end
	local rarity = Config.Rarities[def.rarity]
	if rarity and rarity.order >= 4 then
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Color = ColorSequence.new(rarity.color)
		sparkle.LightEmission = 1
		sparkle.Size = NumberSequence.new(0.3, 0)
		sparkle.Lifetime = NumberRange.new(0.6)
		sparkle.Rate = 10
		sparkle.Speed = NumberRange.new(1, 2)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Parent = body
	end
	model.PrimaryPart = body
	model.Parent = folder
	return model, body
end

local function clear(player: Player)
	for _, follower in followers[player] or {} do
		follower.model:Destroy()
	end
	followers[player] = nil
end

local function rebuild(player: Player)
	clear(player)
	local raw = player:GetAttribute("EquippedPets")
	if typeof(raw) ~= "string" or raw == "" then
		return
	end
	local list = {}
	local ids = string.split(raw, ",")
	for index, id in ids do
		local def = Config.PetsById[id]
		if def then
			local model, root = makePet(def)
			table.insert(list, { model = model, root = root, index = index, count = #ids })
		end
	end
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
		local alpha = 1 - math.exp(-10 * dt)
		for player, list in followers do
			local character = player.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp then
				for _, follower in list do
					-- fan out in an arc behind the player
					local spread = (follower.index - (follower.count + 1) / 2) * 3.5
					local bob = math.sin(t * 3 + follower.index) * 0.4
					local goal = hrp.CFrame * CFrame.new(spread, -1 + bob, 5 + math.abs(spread) * 0.3)
					local current = follower.root.CFrame
					local position = current.Position:Lerp(goal.Position, alpha)
					local look = hrp.CFrame.LookVector
					local cf = CFrame.lookAt(position, position + Vector3.new(look.X, 0, look.Z))
					follower.root.CFrame = cf
					for _, part in follower.model:GetChildren() do
						local offset = part:GetAttribute("Offset")
						if offset then
							(part :: BasePart).CFrame = cf * CFrame.new(offset)
						end
					end
				end
			end
		end
	end)
end

return PetFollow
