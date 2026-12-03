-- StorePanel: gamepasses and developer products. Purchases are prompted here,
-- but only the server (Monetization.luau) grants anything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Shared.Config)
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local State = require(Lib.State)

local StorePanel = {}

local player = Players.LocalPlayer

local function section(body, text: string, order: number)
	UI.label({ Text = text, Size = UDim2.new(1, -12, 0, 34), LayoutOrder = order, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = UI.Colors.Gold, Parent = body })
end

function StorePanel.start()
	local _, body = UI.panel("Store", "🛒 Store", UI.Colors.Gold)
	UI.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })

	section(body, "⭐ Gamepasses (forever)", 1)
	local passButtons = {}
	for index, pass in Config.GamePasses do
		local row = UI.new("Frame", { Size = UDim2.new(1, -12, 0, 70), BackgroundColor3 = UI.Colors.PanelLight, LayoutOrder = 1 + index, Parent = body }, { UI.corner(12) })
		UI.label({ Text = pass.name, Size = UDim2.new(1, -200, 0, 30), Position = UDim2.fromOffset(12, 6), TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		UI.label({ Text = pass.description, Size = UDim2.new(1, -200, 0, 22), Position = UDim2.fromOffset(12, 40), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(200, 220, 255), Parent = row })
		passButtons[pass.key] = UI.button({ Text = ("R$ %d"):format(pass.price), Color = UI.Colors.Green, Size = UDim2.fromOffset(170, 54), Position = UDim2.new(1, -178, 0, 8), Parent = row }, function()
			if pass.id == 0 then
				warn("Set the gamepass id for " .. pass.key .. " in Shared/Config.luau")
				return
			end
			MarketplaceService:PromptGamePassPurchase(player, pass.id)
		end)
	end

	section(body, "💎 Boosts & Cash", 50)
	for index, product in Config.Products do
		local row = UI.new("Frame", { Size = UDim2.new(1, -12, 0, 60), BackgroundColor3 = UI.Colors.PanelLight, LayoutOrder = 50 + index, Parent = body }, { UI.corner(12) })
		UI.label({ Text = product.name, Size = UDim2.new(1, -200, 1, -16), Position = UDim2.fromOffset(12, 8), TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		UI.button({ Text = ("R$ %d"):format(product.price), Color = UI.Colors.Blue, Size = UDim2.fromOffset(170, 46), Position = UDim2.new(1, -178, 0, 7), Parent = row }, function()
			if product.id == 0 then
				warn("Set the developer product id for " .. product.key .. " in Shared/Config.luau")
				return
			end
			MarketplaceService:PromptProductPurchase(player, product.id)
		end)
	end

	State.observe(function(data)
		for key, button in passButtons do
			if data.passes[key] then
				button.Text = "✅ Owned"
				button.BackgroundColor3 = UI.Colors.Gray
				button.Active = false
			end
		end
	end)
end

return StorePanel
