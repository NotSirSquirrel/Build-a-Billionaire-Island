-- VisitPanel: everyone in the server, their net worth and likes, with Visit
-- and Like buttons.
local Players = game:GetService("Players")

local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Remotes = require(Lib.Remotes)

local VisitPanel = {}

local localPlayer = Players.LocalPlayer

function VisitPanel.start()
	local frame, body = UI.panel("Visit", "🌍 Visit Islands", UI.Colors.Blue)
	UI.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })

	local function rebuild()
		for _, child in body:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for index, other in Players:GetPlayers() do
			local stats = other:FindFirstChild("leaderstats")
			local worth = stats and stats:FindFirstChild("Net Worth")
			local likes = stats and stats:FindFirstChild("Likes")
			local row = UI.new("Frame", { Size = UDim2.new(1, -12, 0, 64), BackgroundColor3 = UI.Colors.PanelLight, LayoutOrder = if other == localPlayer then 0 else index, Parent = body }, { UI.corner(12) })
			UI.label({
				Text = ("%s%s  <font color=\"#7CFF7C\">%s</font>  ❤️ %d"):format(
					other.DisplayName,
					if other == localPlayer then " (you)" else "",
					if worth then worth.Value else "$0",
					if likes then likes.Value else 0
				),
				Size = UDim2.new(1, -260, 1, -16),
				Position = UDim2.fromOffset(12, 8),
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = row,
			})
			UI.button({ Text = "Visit", Color = UI.Colors.Blue, Size = UDim2.fromOffset(110, 48), Position = UDim2.new(1, -236, 0, 8), Parent = row }, function()
				Remotes.fire("Visit", other.UserId)
				UI.close()
			end)
			if other ~= localPlayer then
				UI.button({ Text = "❤️ Like", Color = UI.Colors.Pink, Size = UDim2.fromOffset(110, 48), Position = UDim2.new(1, -118, 0, 8), Parent = row }, function()
					Remotes.fire("Like", other.UserId)
				end)
			end
		end
	end

	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			rebuild()
		end
	end)
	Players.PlayerAdded:Connect(function()
		if frame.Visible then
			rebuild()
		end
	end)
	Players.PlayerRemoving:Connect(function()
		if frame.Visible then
			task.defer(rebuild)
		end
	end)
end

return VisitPanel
