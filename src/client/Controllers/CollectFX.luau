-- CollectFX: makes your collect pad irresistible - a giant spinning gold coin,
-- a live "$X READY!" counter, a pulsing ring, cash raining down while money is
-- waiting, and a burst of coins + floating "+$X" when you collect.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Format = require(ReplicatedStorage.Shared.Format)
local State = require(script.Parent.Parent.Lib.State)

local CollectFX = {}

local player = Players.LocalPlayer
local GOLD = Color3.fromRGB(255, 200, 40)

local function findPad(): BasePart?
	for _, child in workspace:GetChildren() do
		if child:IsA("Model") and child:GetAttribute("OwnerUserId") == player.UserId then
			return child:FindFirstChild("CollectPad", true) :: BasePart?
		end
	end
	return nil
end

local function makeCoin(): BasePart
	local coin = Instance.new("Part")
	coin.Name = "BigCoin"
	coin.Shape = Enum.PartType.Cylinder
	coin.Size = Vector3.new(0.8, 6, 6)
	coin.Color = GOLD
	coin.Material = Enum.Material.Metal
	coin.Reflectance = 0.25
	coin.Anchored = true
	coin.CanCollide = false
	coin.CanQuery = false
	coin.CanTouch = false
	for _, face in { Enum.NormalId.Right, Enum.NormalId.Left } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0.3
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.Text = "$"
		label.TextColor3 = Color3.fromRGB(190, 110, 0)
		label.Parent = gui
		gui.Parent = coin
	end
	local rim = Instance.new("Part")
	rim.Name = "Rim"
	rim.Shape = Enum.PartType.Cylinder
	rim.Size = Vector3.new(0.6, 6.4, 6.4)
	rim.Color = Color3.fromRGB(255, 230, 120)
	rim.Material = Enum.Material.Neon
	rim.Anchored = true
	rim.CanCollide = false
	rim.CanQuery = false
	rim.CanTouch = false
	rim.Parent = coin

	local glow = Instance.new("PointLight")
	glow.Color = GOLD
	glow.Range = 16
	glow.Brightness = 2
	glow.Parent = coin

	-- cash rain while money is waiting
	local rain = Instance.new("ParticleEmitter")
	rain.Name = "Rain"
	rain.Color = ColorSequence.new(Color3.fromRGB(90, 220, 110), Color3.fromRGB(150, 255, 150))
	rain.Size = NumberSequence.new(0.7)
	rain.Lifetime = NumberRange.new(1.2, 1.6)
	rain.Speed = NumberRange.new(4, 8)
	rain.SpreadAngle = Vector2.new(60, 60)
	rain.Acceleration = Vector3.new(0, -18, 0)
	rain.RotSpeed = NumberRange.new(-200, 200)
	rain.Rotation = NumberRange.new(0, 360)
	rain.Rate = 0
	rain.Parent = coin

	-- burst when you collect
	local burst = Instance.new("ParticleEmitter")
	burst.Name = "Burst"
	burst.Color = ColorSequence.new(GOLD, Color3.fromRGB(255, 240, 150))
	burst.LightEmission = 0.6
	burst.Size = NumberSequence.new(0.9, 0.2)
	burst.Lifetime = NumberRange.new(0.9, 1.3)
	burst.Speed = NumberRange.new(18, 30)
	burst.SpreadAngle = Vector2.new(70, 70)
	burst.Acceleration = Vector3.new(0, -40, 0)
	burst.RotSpeed = NumberRange.new(-300, 300)
	burst.Enabled = false
	burst.Parent = coin
	return coin
end

local function floatingText(position: Vector3, text: string)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = position
	anchor.Parent = workspace
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(300, 80)
	gui.AlwaysOnTop = true
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(120, 255, 120)
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = gui
	TweenService:Create(anchor, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = position + Vector3.new(0, 10, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 1.6)
end

function CollectFX.start()
	local coin = makeCoin()
	local rim = coin:FindFirstChild("Rim") :: BasePart
	local rain = coin:FindFirstChild("Rain") :: ParticleEmitter
	local burst = coin:FindFirstChild("Burst") :: ParticleEmitter
	local pad: BasePart? = nil
	local ring: BasePart? = nil
	local label: TextLabel? = nil
	local lastUncollected = 0
	local t = 0

	State.CashChanged:Connect(function(_, uncollected)
		-- money left the pad = it was collected
		if pad and lastUncollected >= 1 and uncollected < lastUncollected * 0.5 then
			burst:Emit(45)
			floatingText(pad.Position + Vector3.new(0, 6, 0), "+" .. Format.money(lastUncollected))
		end
		lastUncollected = uncollected
		if label then
			if uncollected >= 1 then
				label.Text = ("💰 %s READY!\nstep on the coin"):format(Format.money(uncollected))
			else
				label.Text = "💰 COLLECT CASH"
			end
		end
		rain.Rate = if uncollected >= 1 then math.clamp(4 + math.log10(uncollected + 1) * 4, 4, 30) else 0
	end)

	RunService.RenderStepped:Connect(function(dt)
		t += dt
		if not pad or not pad.Parent then
			pad = findPad()
			ring = nil
			label = nil
			if pad then
				local area = pad.Parent
				ring = area and area:FindFirstChild("CollectRing") :: BasePart?
				local gui = pad:FindFirstChild("CollectLabel")
				label = gui and gui:FindFirstChild("Text") :: TextLabel?
				coin.Parent = workspace
			else
				coin.Parent = nil
				return
			end
		end
		local hasCash = lastUncollected >= 1
		local spin = t * (if hasCash then 2.5 else 1)
		local bob = math.sin(t * 2) * 0.6
		local cf = CFrame.new(pad.Position + Vector3.new(0, 5.5 + bob, 0)) * CFrame.Angles(0, spin, 0)
		coin.CFrame = cf
		rim.CFrame = cf
		if ring then
			ring.Transparency = if hasCash then 0.15 + (math.sin(t * 6) + 1) * 0.25 else 0.4
		end
	end)
end

return CollectFX
