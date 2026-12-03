-- Notifications: toast messages and the pet hatch reveal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.Config)
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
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

local function hatchReveal(petId: string)
	local pet = Config.PetsById[petId]
	if not pet then
		return
	end
	if currentReveal then
		currentReveal:Destroy()
	end
	local rarity = Config.Rarities[pet.rarity]
	-- the whole card is a button: click anywhere (or the X) to close it
	local card = UI.new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(230, 170),
		BackgroundColor3 = UI.Colors.Panel,
		ZIndex = 20,
		Parent = UI.root,
	}, { UI.corner(16), UI.stroke(rarity.color, 4) })
	currentReveal = card

	local orb = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = pet.color,
		ZIndex = 21,
		Parent = card,
	}, { UI.new("UICorner", { CornerRadius = UDim.new(1, 0) }), UI.stroke(Color3.fromRGB(15, 15, 25), 3) })
	UI.label({ Text = "👀", Size = UDim2.fromScale(0.6, 0.4), Position = UDim2.fromScale(0.2, 0.2), ZIndex = 22, Parent = orb })
	UI.label({ Text = pet.name, Position = UDim2.fromOffset(10, 82), Size = UDim2.new(1, -20, 0, 32), ZIndex = 21, Parent = card })
	UI.label({
		Text = ("%s · x%.2f cash"):format(pet.rarity, pet.boost),
		Position = UDim2.fromOffset(10, 118),
		Size = UDim2.new(1, -20, 0, 24),
		TextColor3 = rarity.color,
		ZIndex = 21,
		Parent = card,
	})
	UI.label({ Text = "tap to close", Position = UDim2.fromOffset(10, 146), Size = UDim2.new(1, -20, 0, 16), TextColor3 = Color3.fromRGB(170, 180, 210), ZIndex = 21, Parent = card })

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

	local closeButton = UI.button({ Text = "X", Color = UI.Colors.Red, Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -38, 0, 6), ZIndex = 23, Parent = card }, close)
	closeButton.TextSize = 18
	card.Activated:Connect(close)

	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(orb, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 12 }):Play()
	task.delay(4, close)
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
