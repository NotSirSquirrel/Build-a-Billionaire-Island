-- UI: small helpers for building the bright, rounded, "tycoon" style UI in code.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local UI = {}

UI.Colors = {
	Green = Color3.fromRGB(70, 200, 90),
	Blue = Color3.fromRGB(60, 150, 255),
	Gold = Color3.fromRGB(255, 195, 40),
	Pink = Color3.fromRGB(255, 90, 150),
	Purple = Color3.fromRGB(150, 90, 255),
	Red = Color3.fromRGB(235, 70, 70),
	Gray = Color3.fromRGB(130, 130, 140),
	Panel = Color3.fromRGB(35, 45, 75),
	PanelLight = Color3.fromRGB(55, 70, 115),
	White = Color3.fromRGB(255, 255, 255),
}

function UI.new(className: string, props, children)
	local instance = Instance.new(className)
	for key, value in props or {} do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if props and props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

function UI.corner(radius: number?)
	return UI.new("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

function UI.stroke(color: Color3?, thickness: number?)
	return UI.new("UIStroke", {
		Color = color or Color3.fromRGB(20, 20, 30),
		Thickness = thickness or 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function UI.label(props)
	local defaults = {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextColor3 = UI.Colors.White,
		TextScaled = true,
		RichText = true,
	}
	for key, value in props do
		defaults[key] = value
	end
	local label = UI.new("TextLabel", defaults)
	UI.new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(20, 20, 30), Parent = label })
	return label
end

function UI.button(props, onClick: (() -> ())?)
	local color = props.Color or UI.Colors.Green
	props.Color = nil
	local defaults = {
		BackgroundColor3 = color,
		Font = Enum.Font.FredokaOne,
		TextColor3 = UI.Colors.White,
		TextScaled = true,
		AutoButtonColor = true,
		RichText = true,
		TextStrokeTransparency = 0.3,
	}
	for key, value in props do
		defaults[key] = value
	end
	local button = UI.new("TextButton", defaults, { UI.corner(10), UI.stroke() })
	UI.new("UIPadding", {
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6),
		Parent = button,
	})
	if onClick then
		button.Activated:Connect(function()
			UI.pop(button)
			onClick()
		end)
	end
	return button
end

function UI.pop(guiObject: GuiObject)
	local scale = guiObject:FindFirstChild("PopScale") :: UIScale
	if not scale then
		scale = UI.new("UIScale", { Name = "PopScale", Parent = guiObject })
	end
	scale.Scale = 0.9
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

---------------------------------------------------------------------------
-- Root ScreenGui + panel manager (one panel open at a time)
---------------------------------------------------------------------------
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
UI.root = UI.new("ScreenGui", {
	Name = "IslandUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = playerGui,
})

-- scale the whole UI down on small screens
local rootScale = UI.new("UIScale", { Parent = UI.root })
local camera = workspace.CurrentCamera
local function rescale()
	local size = camera.ViewportSize
	rootScale.Scale = math.clamp(math.min(size.X / 1100, size.Y / 720), 0.55, 1.2)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

local panels: { [string]: GuiObject } = {}
local openName: string? = nil

-- Creates a centred panel with a title bar, close button and scrolling body.
function UI.panel(name: string, title: string, color: Color3)
	local frame = UI.new("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(620, 460),
		BackgroundColor3 = UI.Colors.Panel,
		Visible = false,
		Parent = UI.root,
	}, { UI.corner(18), UI.stroke(Color3.fromRGB(15, 15, 25), 4) })
	local header = UI.new("Frame", {
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = color,
		Parent = frame,
	}, { UI.corner(18) })
	UI.label({ Text = title, Size = UDim2.new(1, -80, 1, -10), Position = UDim2.fromOffset(18, 5), TextXAlignment = Enum.TextXAlignment.Left, Parent = header })
	UI.button({ Text = "X", Color = UI.Colors.Red, Size = UDim2.fromOffset(44, 44), Position = UDim2.new(1, -52, 0, 6), Parent = header }, function()
		UI.close()
	end)
	local body = UI.new("ScrollingFrame", {
		Name = "Body",
		Position = UDim2.fromOffset(12, 66),
		Size = UDim2.new(1, -24, 1, -78),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = frame,
	})
	panels[name] = frame
	return frame, body
end

function UI.open(name: string)
	for panelName, frame in panels do
		frame.Visible = panelName == name
	end
	openName = name
	UI.pop(panels[name])
end

function UI.close()
	for _, frame in panels do
		frame.Visible = false
	end
	openName = nil
end

function UI.toggle(name: string)
	if openName == name then
		UI.close()
	else
		UI.open(name)
	end
end

function UI.isOpen(name: string): boolean
	return openName == name
end

return UI
