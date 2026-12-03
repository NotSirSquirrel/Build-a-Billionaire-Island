-- BuildingsPanel: list of every building with build/upgrade buttons, plus
-- area unlocks. Prices shown here are previews; the server re-checks them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local State = require(Lib.State)
local Remotes = require(Lib.Remotes)

local BuildingsPanel = {}

function BuildingsPanel.start()
	local _, body = UI.panel("Buildings", "🏗️ Your Island", UI.Colors.Green)
	UI.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })

	local rows = {}
	local zoneRows = {}

	for _, zone in Config.Zones do
		if zone.cost > 0 then
			local row = UI.new("Frame", { Size = UDim2.new(1, -12, 0, 64), BackgroundColor3 = Color3.fromRGB(40, 110, 140), LayoutOrder = zone.id * 100 - 50, Parent = body }, { UI.corner(12) })
			local label = UI.label({ Text = "", Size = UDim2.new(1, -190, 1, -12), Position = UDim2.fromOffset(12, 6), TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
			local button = UI.button({ Text = "Unlock", Color = UI.Colors.Gold, Size = UDim2.fromOffset(160, 48), Position = UDim2.new(1, -168, 0, 8), Parent = row }, function()
				Remotes.fire("UnlockZone", zone.id)
			end)
			zoneRows[zone.id] = { row = row, label = label, button = button }
		end
	end

	for _, def in Config.Buildings do
		local row = UI.new("Frame", { Size = UDim2.new(1, -12, 0, 72), BackgroundColor3 = UI.Colors.PanelLight, LayoutOrder = def.zone * 100 + def.order, Parent = body }, { UI.corner(12) })
		UI.new("Frame", { Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = def.color, Parent = row }, { UI.corner(10), UI.stroke(def.accent, 3) })
		local title = UI.label({ Text = def.name, Size = UDim2.new(1, -270, 0, 32), Position = UDim2.fromOffset(72, 6), TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local info = UI.label({ Text = "", Size = UDim2.new(1, -270, 0, 24), Position = UDim2.fromOffset(72, 40), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(200, 230, 255), Font = Enum.Font.GothamBold, Parent = row })
		local button = UI.button({ Text = "", Size = UDim2.fromOffset(180, 52), Position = UDim2.new(1, -188, 0, 10), Parent = row }, function()
			local data = State.data
			if def.pass and data and not data.passes[def.pass] then
				local pass = Config.GamePassesByKey[def.pass]
				if pass.id ~= 0 then
					MarketplaceService:PromptGamePassPurchase(game.Players.LocalPlayer, pass.id)
				end
				return
			end
			Remotes.fire("Upgrade", def.id)
		end)
		rows[def.id] = { row = row, title = title, info = info, button = button }
	end

	local function refresh()
		local data = State.data
		if not data then
			return
		end
		local now = State.serverNow()
		for _, zone in Config.Zones do
			local entry = zoneRows[zone.id]
			if entry then
				local unlocked = data.zonesUnlocked >= zone.id
				entry.row.Visible = not unlocked
				entry.label.Text = ("🏝️ %s  <font color=\"#FFE066\">%s</font>"):format(zone.name, Format.money(zone.cost))
				local affordable = data.zonesUnlocked == zone.id - 1 and data.cash >= zone.cost
				entry.button.BackgroundColor3 = if affordable then UI.Colors.Gold else UI.Colors.Gray
				entry.button.Text = if data.zonesUnlocked == zone.id - 1 then "Unlock" else "🔒 Locked"
			end
		end
		for _, def in Config.Buildings do
			local entry = rows[def.id]
			local state = data.buildings[def.id]
			local level = state and state.level or 0
			local zoneOpen = data.zonesUnlocked >= def.zone
			entry.row.Visible = zoneOpen
			entry.title.Text = ("%s  <font color=\"#7CFF7C\">Lv %d/%d</font>"):format(def.name, level, Config.MaxBuildingLevel)
			local nextIncome = Config.incomeAt(def, level + 1)
			if level >= Config.MaxBuildingLevel then
				entry.info.Text = ("Earning %s/s · MAX"):format(Format.money(Config.incomeAt(def, level)))
			else
				entry.info.Text = ("%s/s → %s/s"):format(Format.money(Config.incomeAt(def, level)), Format.money(nextIncome))
			end

			local cost = Config.upgradeCost(def, level)
			if def.pass and not data.passes[def.pass] then
				entry.button.Text = "🔒 " .. Config.GamePassesByKey[def.pass].name
				entry.button.BackgroundColor3 = UI.Colors.Purple
			elseif state and state.readyAt then
				entry.button.Text = "🔨 " .. Format.time(state.readyAt - now)
				entry.button.BackgroundColor3 = UI.Colors.Gray
			elseif level >= Config.MaxBuildingLevel then
				entry.button.Text = "⭐ MAX"
				entry.button.BackgroundColor3 = UI.Colors.Gray
			else
				entry.button.Text = (if level == 0 then "Build " else "Upgrade ") .. Format.money(cost)
				entry.button.BackgroundColor3 = if data.cash >= cost then UI.Colors.Green else UI.Colors.Gray
			end
		end
	end

	State.observe(refresh)
	State.CashChanged:Connect(function()
		if UI.isOpen("Buildings") then
			refresh()
		end
	end)
end

return BuildingsPanel
