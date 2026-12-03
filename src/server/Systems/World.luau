-- World: ocean, sky, lighting and the central hub island with the global
-- leaderboard board. Player islands are built by Island.luau.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Parent.Lib.Build)

local World = {}

local function buildOcean()
	local terrain = workspace.Terrain
	terrain.WaterColor = Color3.fromRGB(40, 170, 220)
	terrain.WaterTransparency = 0.6
	terrain.WaterReflectance = 0.6
	terrain.WaterWaveSize = 0.15
	terrain.WaterWaveSpeed = 8
	local extent = (Config.PlotRingRadius + 300) * 2
	local depth = 24
	-- sea floor + water
	terrain:FillBlock(CFrame.new(0, Config.WaterLevel - depth - 4, 0), Vector3.new(extent, 8, extent), Enum.Material.Sand)
	terrain:FillBlock(CFrame.new(0, Config.WaterLevel - depth / 2, 0), Vector3.new(extent, depth, extent), Enum.Material.Water)
end

local function buildLighting()
	Lighting.ClockTime = 13.5
	Lighting.Brightness = 3
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.25
		atmosphere.Haze = 1
		atmosphere.Color = Color3.fromRGB(200, 230, 255)
		atmosphere.Decay = Color3.fromRGB(120, 180, 230)
		atmosphere.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("Sky") then
		Instance.new("Sky").Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("BloomEffect") then
		local bloom = Instance.new("BloomEffect")
		bloom.Intensity = 0.4
		bloom.Threshold = 1.5
		bloom.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("ColorCorrectionEffect") then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Saturation = 0.15
		cc.Contrast = 0.05
		cc.Parent = Lighting
	end
end

local function buildHub()
	local hub = Instance.new("Model")
	hub.Name = "Hub"
	local top = CFrame.new(0, Config.LandHeight, 0)
	Build.disc(hub, top * CFrame.new(0, -3, 0), 82, 24, Color3.fromRGB(240, 220, 160), Enum.Material.Sand)
	Build.disc(hub, top, 70, 10, Color3.fromRGB(90, 200, 90), Enum.Material.Grass)
	Build.disc(hub, top * CFrame.new(0, 0.2, 0), 26, 0.4, Color3.fromRGB(220, 215, 205), Enum.Material.Concrete)

	-- fountain
	Build.disc(hub, top * CFrame.new(0, 2, 0), 9, 2, Color3.fromRGB(200, 200, 205), Enum.Material.Marble)
	Build.disc(hub, top * CFrame.new(0, 2.1, 0), 8, 0.3, Color3.fromRGB(70, 190, 255), Enum.Material.Glass)
	Build.disc(hub, top * CFrame.new(0, 6, 0), 2, 4, Color3.fromRGB(220, 220, 225), Enum.Material.Marble)
	local spout = Build.part({ Size = Vector3.new(1, 1, 1), CFrame = top * CFrame.new(0, 7, 0), Transparency = 1, CanCollide = false, Parent = hub })
	local water = Instance.new("ParticleEmitter")
	water.Color = ColorSequence.new(Color3.fromRGB(180, 230, 255))
	water.Speed = NumberRange.new(12, 16)
	water.SpreadAngle = Vector2.new(15, 15)
	water.Acceleration = Vector3.new(0, -30, 0)
	water.Lifetime = NumberRange.new(0.8, 1.1)
	water.Rate = 60
	water.Size = NumberSequence.new(0.6, 0.2)
	water.Parent = spout

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = top * CFrame.new(0, 0.5, 30)
	spawn.Color = Color3.fromRGB(255, 220, 90)
	spawn.Material = Enum.Material.Neon
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = hub

	-- global leaderboard board
	local board = Build.part({
		Name = "Leaderboard",
		Size = Vector3.new(26, 32, 1.5),
		CFrame = top * CFrame.new(0, 18, -40),
		Color = Color3.fromRGB(30, 40, 70),
		Parent = hub,
	})
	for _, x in { -12, 12 } do
		Build.part({ Size = Vector3.new(1.5, 34, 1.5), CFrame = top * CFrame.new(x, 17, -40.5), Color = Color3.fromRGB(255, 200, 60), Material = Enum.Material.Metal, Parent = hub })
	end

	local title = Build.part({ Size = Vector3.new(1, 1, 1), CFrame = top * CFrame.new(0, 48, -40), Transparency = 1, CanCollide = false, Parent = hub })
	Build.billboard(title, "🌴 BUILD A BILLIONAIRE ISLAND 🌴", Color3.fromRGB(255, 220, 70), UDim2.fromOffset(700, 110), Vector3.zero, 800)

	for i = 1, 14 do
		local angle = i / 14 * math.pi * 2
		Build.palmTree(hub, top * CFrame.new(math.cos(angle) * 62, 0, math.sin(angle) * 62))
	end
	for i = 1, 8 do
		local angle = i / 8 * math.pi * 2 + 0.2
		Build.umbrella(hub, top * CFrame.new(math.cos(angle) * 76, -2.5, math.sin(angle) * 76), if i % 2 == 0 then Color3.fromRGB(255, 80, 80) else Color3.fromRGB(80, 160, 255))
	end
	hub.Parent = workspace
end

function World.init()
	buildLighting()
	buildHub()
	task.spawn(buildOcean)
end

return World
