-- Notifications: toast messages and the pet hatch reveal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local PetModels = require(ReplicatedStorage.Shared.PetModels)
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Viewport = require(Lib.Viewport)
local Remotes = require(Lib.Remotes)

local Notifications = {}

local KIND_COLORS = {
	info = UI.Colors.Blue,
	success = UI.Colors.Green,
	error = UI.Colors.Red,
	cash = UI.Colors.Gold,
}

local stack

local function toast(message: string, kind: string)
	local frame = UI.new("Frame", {
		Size = UDim2.fromOffset(380, 44),
		BackgroundColor3 = KIND_COLORS[kind] or UI.Colors.Blue,
		Parent = stack,
	}, { UI.corner(12), UI.stroke(Color3.fromRGB(15, 15, 25), 3) })
	UI.label({ Text = message, Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), Parent = frame })
	UI.pop(frame)
	task.delay(3, function()
		TweenService:Create(frame, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		Debris:AddItem(frame, 0.3)
	end)
	-- keep at most 4 toasts
	local toasts = {}
	for _, child in stack:GetChildren() do
		if child:IsA("Frame") then
			table.insert(toasts, child)
		end
	end
	if #toasts > 4 then
		toasts[1]:Destroy()
	end
end

local currentReveal: GuiObject? = nil

local CONFETTI = {
	Color3.fromRGB(255, 90, 120),
	Color3.fromRGB(255, 210, 60),
	Color3.fromRGB(90, 200, 255),
	Color3.fromRGB(120, 230, 120),
	Color3.fromRGB(200, 120, 255),
}

-- Egg wobbles harder and harder, flashes, and the pet pops out with light rays.
local function hatchReveal(petId: string, eggId: string)
	local pet = Config.PetsById[petId]
	if not pet then
		return
	end
	if currentReveal then
		currentReveal:Destroy()
	end
	local rarity = Config.Rarities[pet.rarity]

	local card = UI.new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(270, 310),
		BackgroundColor3 = UI.Colors.Panel,
		ClipsDescendants = true,
		ZIndex = 20,
		Parent = UI.root,
	}, { UI.corner(18), UI.stroke(rarity.color, 4) })
	currentReveal = card

	-- spinning light rays behind the pet (hidden until it hatches)
	local rays = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 115),
		Size = UDim2.fromOffset(260, 260),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 20,
		Parent = card,
	})
	for i = 0, 7 do
		UI.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(22, 260),
			Rotation = i * 22.5,
			BackgroundColor3 = rarity.color,
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
			ZIndex = 20,
			Parent = rays,
		}, {
			UI.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90 }),
		})
	end

	local viewport = Viewport.new({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(210, 210),
		ZIndex = 21,
		Parent = card,
	})

	local nameLabel = UI.label({ Text = pet.name, Position = UDim2.fromOffset(10, 222), Size = UDim2.new(1, -20, 0, 34), TextTransparency = 1, ZIndex = 22, Parent = card })
	local rarityLabel = UI.label({
		Text = ("%s · x%.2f cash"):format(pet.rarity, pet.boost),
		Position = UDim2.fromOffset(10, 258),
		Size = UDim2.new(1, -20, 0, 24),
		TextColor3 = rarity.color,
		TextTransparency = 1,
		ZIndex = 22,
		Parent = card,
	})
	local hint = UI.label({ Text = "Hatching...", Position = UDim2.fromOffset(10, 286), Size = UDim2.new(1, -20, 0, 16), TextColor3 = Color3.fromRGB(170, 180, 210), ZIndex = 22, Parent = card })
	for _, label in { nameLabel, rarityLabel } do
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = 1
		end
	end

	local flash = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 1, ZIndex = 30, Parent = card }, { UI.corner(18) })

	local scale = UI.new("UIScale", { Scale = 0, Parent = card })
	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		if currentReveal == card then
			currentReveal = nil
		end
		TweenService:Create(scale, TweenInfo.new(0.15), { Scale = 0 }):Play()
		Debris:AddItem(card, 0.2)
	end
	local closeButton = UI.button({ Text = "X", Color = UI.Colors.Red, Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -38, 0, 6), ZIndex = 31, Parent = card }, close)
	closeButton.TextSize = 18
	card.Activated:Connect(close)
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	task.spawn(function()
		-- 1) the egg wobbles, faster and harder
		local egg = PetModels.egg(eggId)
		Viewport.show(viewport, egg, 1.5)
		local started = os.clock()
		while not closed and os.clock() - started < 1.6 do
			local k = (os.clock() - started) / 1.6
			local angle = math.sin(os.clock() * (18 + k * 30)) * (0.08 + k * 0.4)
			local hop = if k > 0.7 then math.abs(math.sin(os.clock() * 25)) * 0.3 else 0
			PetModels.pose(egg, CFrame.new(0, hop, 0) * CFrame.Angles(0, 0, angle), 0)
			RunService.RenderStepped:Wait()
		end
		if closed then
			return
		end

		-- 2) flash + pop
		flash.BackgroundTransparency = 0
		TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		egg:Destroy()
		local model = PetModels.build(petId)
		Viewport.show(viewport, model, 1.25)
		local camera = viewport.CurrentCamera
		camera.FieldOfView = 110
		TweenService:Create(camera, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { FieldOfView = 40 }):Play()
		rays.Visible = true
		hint.Text = "tap to close"
		for _, label in { nameLabel, rarityLabel } do
			TweenService:Create(label, TweenInfo.new(0.3), { TextTransparency = 0 }):Play()
			local stroke = label:FindFirstChildOfClass("UIStroke")
			if stroke then
				TweenService:Create(stroke, TweenInfo.new(0.3), { Transparency = 0 }):Play()
			end
		end

		-- 3) confetti
		for i = 1, 22 do
			local piece = UI.new("Frame", {
				Size = UDim2.fromOffset(math.random(6, 10), math.random(10, 14)),
				Position = UDim2.fromOffset(135, 110),
				Rotation = math.random(0, 360),
				BackgroundColor3 = CONFETTI[i % #CONFETTI + 1],
				BorderSizePixel = 0,
				ZIndex = 25,
				Parent = card,
			})
			TweenService:Create(piece, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(math.random(0, 270), math.random(180, 330)),
				Rotation = math.random(-720, 720),
				BackgroundTransparency = 1,
			}):Play()
			Debris:AddItem(piece, 1.5)
		end

		-- 4) the pet happily wiggles until the card closes
		local t = 0
		while not closed and card.Parent do
			local dt = RunService.RenderStepped:Wait()
			t += dt
			rays.Rotation += dt * 40
			PetModels.pose(model, CFrame.new(0, math.abs(math.sin(t * 3)) * 0.25, 0) * CFrame.Angles(0, math.sin(t * 1.2) * 0.6, 0), t)
		end
	end)
	task.delay(6, close)
end

function Notifications.start()
	stack = UI.new("Frame", {
		Name = "Toasts",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12),
		Size = UDim2.fromOffset(380, 240),
		BackgroundTransparency = 1,
		Parent = UI.root,
	}, { UI.new("UIListLayout", { Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Top }) })

	Remotes.on("Notify", function(message, kind)
		if typeof(message) == "string" then
			toast(message, kind)
		end
	end)
	Remotes.on("PetHatched", hatchReveal)
end

return Notifications
