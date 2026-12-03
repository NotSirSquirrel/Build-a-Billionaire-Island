-- Leaderboard: global top-10 richest islands (by net worth) on the hub board.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local PlayerData = require(script.Parent.PlayerData)

local Leaderboard = {}

local ROWS = 10
local nameCache: { [number]: string } = {}

local function nameFor(userId: number): string
	if nameCache[userId] then
		return nameCache[userId]
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	nameCache[userId] = if ok then name else "Player"
	return nameCache[userId]
end

local function buildGui(board: BasePart)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- board faces +Z (towards the hub spawn)
	gui.CanvasSize = Vector2.new(520, 640)
	gui.LightInfluence = 0
	gui.Parent = board

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 80)
	title.BackgroundColor3 = Color3.fromRGB(255, 200, 60)
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Text = "🏆 RICHEST ISLANDS"
	title.TextColor3 = Color3.fromRGB(60, 30, 0)
	title.Parent = gui

	local rows = {}
	for i = 1, ROWS do
		local row = Instance.new("TextLabel")
		row.Size = UDim2.new(1, -20, 0, 52)
		row.Position = UDim2.fromOffset(10, 80 + (i - 1) * 55 + 5)
		row.BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(40, 55, 95) else Color3.fromRGB(50, 70, 120)
		row.Font = Enum.Font.GothamBold
		row.TextScaled = true
		row.TextColor3 = if i == 1 then Color3.fromRGB(255, 215, 60) else Color3.fromRGB(255, 255, 255)
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Text = ("  #%d  ---"):format(i)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = row
		row.Parent = gui
		rows[i] = row
	end
	return rows
end

function Leaderboard.start()
	local ok, store = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, "BillionaireIsland_NetWorth_v1")
	if not ok then
		warn("[Leaderboard] disabled: " .. tostring(store))
		return
	end
	local board = workspace:WaitForChild("Hub"):WaitForChild("Leaderboard")
	local rows = buildGui(board)

	while true do
		for _, player in Players:GetPlayers() do
			local profile = PlayerData.get(player)
			if profile and profile.netWorth > 0 then
				pcall(store.SetAsync, store, tostring(player.UserId), math.floor(profile.netWorth))
			end
		end
		local success, pages = pcall(store.GetSortedAsync, store, false, ROWS)
		if success then
			for i, entry in pages:GetCurrentPage() do
				local userId = tonumber(entry.key)
				local name = if userId then nameFor(userId) else "?"
				rows[i].Text = ("  #%d  %s  —  %s"):format(i, name, Format.money(entry.value))
			end
		end
		task.wait(Config.LeaderboardRefresh)
	end
end

return Leaderboard
