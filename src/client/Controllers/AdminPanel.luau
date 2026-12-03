-- AdminPanel: testing tools for admins. The button only appears when the
-- server marks you as an admin, and the server re-checks every command.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local State = require(Lib.State)
local Remotes = require(Lib.Remotes)

local AdminPanel = {}

local player = Players.LocalPlayer

local function send(command: string, arg: any?)
	Remotes.fire("AdminCommand", command, arg)
end

local function section(body, text: string, order: number)
	UI.label({ Text = text, Size = UDim2.new(1, -12, 0, 30), LayoutOrder = order, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UI.Colors.Gold, Parent = body })
end

local function row(body, order: number, height: number?)
	return UI.new("Frame", { Size = UDim2.new(1, -12, 0, height or 50), BackgroundTransparency = 1, LayoutOrder = order, Parent = body }, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
end

local function build()
	local _, body = UI.panel("Admin", "🛠 Admin Tools", UI.Colors.Red)
	UI.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })

	section(body, "💰 Money", 1)
	local quick = row(body, 2)
	for i, amount in { "1k", "100k", "10m", "1b", "1t" } do
		UI.button({ Text = "+$" .. string.upper(amount), Color = UI.Colors.Green, Size = UDim2.fromOffset(106, 46), LayoutOrder = i, Parent = quick }, function()
			send("cash", amount)
		end)
	end
	local custom = row(body, 3)
	local input = UI.new("TextBox", {
		PlaceholderText = "amount e.g. 2.5m",
		Text = "",
		Size = UDim2.fromOffset(220, 46),
		BackgroundColor3 = Color3.fromRGB(240, 240, 245),
		TextColor3 = Color3.fromRGB(20, 20, 30),
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		ClearTextOnFocus = false,
		LayoutOrder = 1,
		Parent = custom,
	}, { UI.corner(10) })
	UI.button({ Text = "Give", Color = UI.Colors.Green, Size = UDim2.fromOffset(110, 46), LayoutOrder = 2, Parent = custom }, function()
		send("cash", input.Text)
	end)
	UI.button({ Text = "Set to", Color = UI.Colors.Blue, Size = UDim2.fromOffset(110, 46), LayoutOrder = 3, Parent = custom }, function()
		send("setcash", input.Text)
	end)
	UI.button({ Text = "$0", Color = UI.Colors.Gray, Size = UDim2.fromOffset(90, 46), LayoutOrder = 4, Parent = custom }, function()
		send("setcash", 0)
	end)

	section(body, "🏗️ Island", 10)
	local island = row(body, 11)
	UI.button({ Text = "Max all businesses", Color = UI.Colors.Green, Size = UDim2.fromOffset(190, 46), LayoutOrder = 1, Parent = island }, function()
		send("max")
	end)
	UI.button({ Text = "Unlock all areas", Color = UI.Colors.Blue, Size = UDim2.fromOffset(170, 46), LayoutOrder = 2, Parent = island }, function()
		send("zones")
	end)
	UI.button({ Text = "Finish builds", Color = UI.Colors.Gold, Size = UDim2.fromOffset(160, 46), LayoutOrder = 3, Parent = island }, function()
		send("finish")
	end)

	section(body, "🏡 Estate", 20)
	local houseRow = row(body, 21)
	local stageLabel = UI.label({ Text = "0", Size = UDim2.fromOffset(120, 46), LayoutOrder = 2, Parent = houseRow })
	local function level(): number
		return if State.data then State.data.home.level else 0
	end
	UI.button({ Text = "◀ House -1", Color = UI.Colors.Purple, Size = UDim2.fromOffset(130, 46), LayoutOrder = 1, Parent = houseRow }, function()
		send("house", level() - 1)
	end)
	UI.button({ Text = "House +1 ▶", Color = UI.Colors.Purple, Size = UDim2.fromOffset(130, 46), LayoutOrder = 3, Parent = houseRow }, function()
		send("house", level() + 1)
	end)
	UI.button({ Text = "Build it ALL", Color = UI.Colors.Gold, Size = UDim2.fromOffset(160, 46), LayoutOrder = 4, Parent = houseRow }, function()
		send("estate")
	end)
	State.observe(function(data)
		local built, total = Config.estateProgress(data.home)
		stageLabel.Text = ("Lv %d · %d/%d"):format(data.home.level, built, total)
	end)

	section(body, "🐾 Pets", 30)
	local petRow = row(body, 31)
	UI.button({ Text = "Give all 15 pets", Color = UI.Colors.Pink, Size = UDim2.fromOffset(190, 46), LayoutOrder = 1, Parent = petRow }, function()
		send("pets")
	end)
	UI.button({ Text = "Money Dragon", Color = UI.Colors.Green, Size = UDim2.fromOffset(170, 46), LayoutOrder = 2, Parent = petRow }, function()
		send("pet", "MoneyDragon")
	end)
	UI.button({ Text = "Golden Lion", Color = UI.Colors.Gold, Size = UDim2.fromOffset(150, 46), LayoutOrder = 3, Parent = petRow }, function()
		send("pet", "GoldenLion")
	end)

	section(body, "⭐ Perks", 40)
	local perkRow = row(body, 41)
	UI.button({ Text = "All gamepasses", Color = UI.Colors.Gold, Size = UDim2.fromOffset(190, 46), LayoutOrder = 1, Parent = perkRow }, function()
		send("passes")
	end)
	UI.button({ Text = "+15m 2x boost", Color = UI.Colors.Blue, Size = UDim2.fromOffset(170, 46), LayoutOrder = 2, Parent = perkRow }, function()
		send("boost")
	end)

	section(body, "⚠️ Danger", 50)
	local dangerRow = row(body, 51)
	local armed = false
	local resetButton
	resetButton = UI.button({ Text = "Reset my data", Color = UI.Colors.Red, Size = UDim2.fromOffset(220, 46), LayoutOrder = 1, Parent = dangerRow }, function()
		if armed then
			armed = false
			resetButton.Text = "Reset my data"
			send("reset")
			return
		end
		armed = true
		resetButton.Text = "Click again to confirm"
		task.delay(3, function()
			if armed then
				armed = false
				resetButton.Text = "Reset my data"
			end
		end)
	end)

	UI.label({
		Text = "Chat works too: ;cash 1m  ;setcash 0  ;max  ;zones  ;finish  ;house 3  ;estate  ;item Pool  ;pets  ;pet Shark  ;passes  ;boost  ;reset",
		Size = UDim2.new(1, -12, 0, 40),
		LayoutOrder = 60,
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.fromRGB(180, 190, 220),
		Parent = body,
	})

	-- the menu button (under the Home button)
	local menu = UI.root:WaitForChild("Menu")
	UI.button({ Text = "🛠 Admin", Color = UI.Colors.Red, Size = UDim2.fromOffset(120, 44), LayoutOrder = 100, Parent = menu }, function()
		UI.toggle("Admin")
	end)
end

function AdminPanel.start()
	local built = false
	local function check()
		if player:GetAttribute("IsAdmin") == true and not built then
			built = true
			build()
		end
	end
	player:GetAttributeChangedSignal("IsAdmin"):Connect(check)
	check()
end

return AdminPanel
