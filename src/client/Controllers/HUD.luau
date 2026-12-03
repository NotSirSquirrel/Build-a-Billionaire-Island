-- HUD: cash counter, income rate, collect button, boost timer and the menu
-- buttons down the left side.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Format = require(ReplicatedStorage.Shared.Format)
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local State = require(Lib.State)
local Remotes = require(Lib.Remotes)

local HUD = {}

function HUD.start()
	-- cash bar (top centre)
	local bar = UI.new("Frame", {
		Name = "CashBar",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(360, 92),
		BackgroundColor3 = UI.Colors.Panel,
		Parent = UI.root,
	}, { UI.corner(16), UI.stroke(Color3.fromRGB(15, 15, 25), 4) })
	local cashLabel = UI.label({ Text = "$0", Size = UDim2.new(1, -20, 0, 50), Position = UDim2.fromOffset(10, 4), TextColor3 = Color3.fromRGB(120, 255, 120), Parent = bar })
	local incomeLabel = UI.label({ Text = "+$0/s", Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 56), TextColor3 = Color3.fromRGB(255, 240, 150), Parent = bar })

	local boostLabel = UI.label({
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 104),
		Size = UDim2.fromOffset(300, 26),
		TextColor3 = UI.Colors.Gold,
		Visible = false,
		Parent = UI.root,
	})

	-- collect button (bottom centre)
	local collect = UI.button({
		Text = "💰 Collect $0",
		Color = UI.Colors.Gold,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(300, 64),
		Parent = UI.root,
	}, function()
		Remotes.fire("Collect")
	end)

	-- menu buttons (left)
	local menu = UI.new("Frame", {
		Name = "Menu",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(120, 490),
		BackgroundTransparency = 1,
		Parent = UI.root,
	}, {
		UI.new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local buttons = {
		{ "🏗️ Build", "Buildings", UI.Colors.Green },
		{ "🏡 Estate", "Estate", Color3.fromRGB(220, 140, 40) },
		{ "🐾 Pets", "Pets", UI.Colors.Pink },
		{ "🛒 Store", "Store", UI.Colors.Gold },
		{ "🌍 Visit", "Visit", UI.Colors.Blue },
	}
	for index, entry in buttons do
		UI.button({ Text = entry[1], Color = entry[3], Size = UDim2.fromOffset(120, 64), LayoutOrder = index, Parent = menu }, function()
			UI.toggle(entry[2])
		end)
	end
	UI.button({ Text = "🏠 Home", Color = UI.Colors.Purple, Size = UDim2.fromOffset(120, 50), LayoutOrder = 99, Parent = menu }, function()
		Remotes.fire("GoHome")
	end)

	-- animated cash counter
	local shown = 0
	local target = 0
	local counter = Instance.new("NumberValue")
	counter.Changed:Connect(function(value)
		shown = value
		cashLabel.Text = Format.money(value)
	end)

	local function updateCash(amount: number, uncollected: number, income: number)
		if amount ~= target then
			if target > 0 and amount - target > income * 2 then
				UI.pop(bar) -- big jump (collect / purchase), not the normal tick
			end
			target = amount
			counter.Value = shown
			TweenService:Create(counter, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Value = amount }):Play()
		end
		local data = State.data
		local mult = if data then data.multiplier else 1
		incomeLabel.Text = ("+%s/s  <font color=\"#9AD8FF\">(x%.2f)</font>"):format(Format.money(income), mult)
		collect.Text = "💰 Collect " .. Format.money(uncollected)
		local auto = data and data.passes and data.passes.AutoCollect
		collect.Visible = not auto
	end

	State.CashChanged:Connect(updateCash)
	State.observe(function(data)
		updateCash(data.cash, data.uncollected, data.incomePerSecond)
	end)

	-- boost countdown
	while true do
		local data = State.data
		local remaining = if data then data.boostUntil - State.serverNow() else 0
		boostLabel.Visible = remaining > 0
		if remaining > 0 then
			boostLabel.Text = "⚡ 2x CASH BOOST " .. Format.time(remaining)
		end
		task.wait(1)
	end
end

return HUD
