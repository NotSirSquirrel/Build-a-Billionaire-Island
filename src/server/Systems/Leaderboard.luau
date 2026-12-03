-- Leaderboard: fills the board on every player's island with
--   * the global top 10 richest islands (OrderedDataStore, refreshed each minute)
--   * this server's ranking with the island's owner highlighted
--   * the owner's next goal: who to beat next and what it takes to reach the top 10
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local PlayerData = require(script.Parent.PlayerData)

local Leaderboard = {}

local GLOBAL_ROWS = 10
local SERVER_ROWS = 8
local SERVER_REFRESH = 5

local GOLD = Color3.fromRGB(255, 210, 60)
local ROW_A = Color3.fromRGB(50, 70, 120)
local ROW_B = Color3.fromRGB(40, 55, 95)
local ME = Color3.fromRGB(60, 160, 80)

local nameCache: { [number]: string } = {}
local globalTop: { { userId: number, name: string, value: number } } = {}
local globalAvailable = false

type BoardGui = { global: { TextLabel }, server: { TextLabel }, you: TextLabel, globalNote: TextLabel }
local boards: { [BasePart]: BoardGui } = setmetatable({}, { __mode = "k" }) :: any

local function nameFor(userId: number): string
	if nameCache[userId] then
		return nameCache[userId]
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	nameCache[userId] = if ok then name else "Player"
	return nameCache[userId]
end

local function label(parent: Instance, props): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = Color3.fromRGB(255, 255, 255)
	l.RichText = true
	for key, value in props do
		l[key] = value
	end
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = l
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.PaddingTop = UDim.new(0, 3)
	padding.PaddingBottom = UDim.new(0, 3)
	padding.Parent = l
	l.Parent = parent
	return l
end

local function buildGui(board: BasePart): BoardGui
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Parent = board
	-- canvas is 780 x 540 px (26 x 18 studs)

	label(gui, {
		Text = "🏆 RICHEST ISLANDS 🏆",
		Size = UDim2.new(1, -20, 0, 58),
		Position = UDim2.fromOffset(10, 8),
		BackgroundTransparency = 0,
		BackgroundColor3 = GOLD,
		TextColor3 = Color3.fromRGB(70, 35, 0),
	})

	-- left: global top 10
	label(gui, { Text = "🌍 WORLD TOP 10", Size = UDim2.fromOffset(410, 34), Position = UDim2.fromOffset(10, 72), TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left })
	local global = {}
	for i = 1, GLOBAL_ROWS do
		global[i] = label(gui, {
			Text = "",
			Size = UDim2.fromOffset(410, 38),
			Position = UDim2.fromOffset(10, 108 + (i - 1) * 42),
			BackgroundTransparency = 0,
			BackgroundColor3 = if i % 2 == 0 then ROW_B else ROW_A,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
	end
	local globalNote = label(gui, { Text = "", Size = UDim2.fromOffset(410, 60), Position = UDim2.fromOffset(10, 250), TextColor3 = Color3.fromRGB(180, 190, 220), Visible = false })

	-- right: this server + your goal
	label(gui, { Text = "🏝️ THIS SERVER", Size = UDim2.fromOffset(340, 34), Position = UDim2.fromOffset(430, 72), TextColor3 = Color3.fromRGB(120, 220, 255), TextXAlignment = Enum.TextXAlignment.Left })
	local server = {}
	for i = 1, SERVER_ROWS do
		server[i] = label(gui, {
			Text = "",
			Size = UDim2.fromOffset(340, 34),
			Position = UDim2.fromOffset(430, 108 + (i - 1) * 37),
			BackgroundTransparency = 0,
			BackgroundColor3 = if i % 2 == 0 then ROW_B else ROW_A,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
	end
	local you = label(gui, {
		Text = "",
		Size = UDim2.fromOffset(340, 116),
		Position = UDim2.fromOffset(430, 410),
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(150, 95, 25),
	})
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Thickness = 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = you
	return { global = global, server = server, you = you, globalNote = globalNote }
end

local function medal(i: number): string
	return if i == 1 then "🥇" elseif i == 2 then "🥈" elseif i == 3 then "🥉" else "#" .. i
end

local function serverRanking(): { { player: Player, worth: number } }
	local list = {}
	for player, profile in PlayerData.all() do
		if player.Parent then
			table.insert(list, { player = player, worth = profile.netWorth })
		end
	end
	table.sort(list, function(a, b)
		return a.worth > b.worth
	end)
	return list
end

local function render(board: BasePart, gui: BoardGui, ranking)
	local ownerId = board:GetAttribute("OwnerUserId")
	local owner = if typeof(ownerId) == "number" then Players:GetPlayerByUserId(ownerId) else nil
	local ownerProfile = owner and PlayerData.get(owner)

	-- global
	gui.globalNote.Visible = not globalAvailable or #globalTop == 0
	gui.globalNote.Text = if globalAvailable then "Be the first on the board!" else "World board loads in live games"
	local ownerGlobalRank = nil
	for i = 1, GLOBAL_ROWS do
		local entry = globalTop[i]
		local row = gui.global[i]
		row.Visible = entry ~= nil
		if entry then
			local isOwner = entry.userId == ownerId
			if isOwner then
				ownerGlobalRank = i
			end
			row.BackgroundColor3 = if isOwner then ME elseif i % 2 == 0 then ROW_B else ROW_A
			row.Text = ("%s  %s  <font color=\"#7CFF7C\">%s</font>"):format(medal(i), entry.name, Format.money(entry.value))
		end
	end

	-- server
	local ownerIndex = nil
	for i = 1, SERVER_ROWS do
		local entry = ranking[i]
		local row = gui.server[i]
		row.Visible = entry ~= nil
		if entry then
			local isOwner = entry.player == owner
			if isOwner then
				ownerIndex = i
			end
			row.BackgroundColor3 = if isOwner then ME elseif i % 2 == 0 then ROW_B else ROW_A
			row.Text = ("%s  %s  <font color=\"#7CFF7C\">%s</font>"):format(medal(i), entry.player.DisplayName, Format.money(entry.worth))
		end
	end
	if not ownerIndex then
		for i, entry in ranking do
			if entry.player == owner then
				ownerIndex = i
			end
		end
	end

	-- the owner's next goal
	if not ownerProfile or not ownerIndex then
		gui.you.Text = ""
		return
	end
	local worth = ownerProfile.netWorth
	local lines = { ("<b>YOU: #%d in this server</b>"):format(ownerIndex) }
	if ownerIndex > 1 then
		local ahead = ranking[ownerIndex - 1]
		table.insert(lines, ("Beat %s: %s more"):format(ahead.player.DisplayName, Format.money(ahead.worth - worth + 1)))
	else
		table.insert(lines, "👑 Richest island here!")
	end
	if ownerGlobalRank then
		table.insert(lines, ("🌍 World rank #%d!"):format(ownerGlobalRank))
	elseif globalAvailable and #globalTop >= GLOBAL_ROWS then
		local tenth = globalTop[GLOBAL_ROWS].value
		table.insert(lines, ("World Top 10: %s more"):format(Format.money(tenth - worth + 1)))
	end
	gui.you.Text = table.concat(lines, "\n")
end

local function findBoards()
	for _, child in workspace:GetChildren() do
		if child:IsA("Model") and child:GetAttribute("OwnerUserId") then
			local board = child:FindFirstChild("IslandLeaderboard")
			if board and board:IsA("BasePart") and not boards[board] then
				boards[board] = buildGui(board)
			end
		end
	end
end

function Leaderboard.start()
	local store
	local ok, result = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, "BillionaireIsland_NetWorth_v1")
	if ok then
		store = result
	else
		warn("[Leaderboard] world board disabled: " .. tostring(result))
	end

	-- world top 10, once a minute
	task.spawn(function()
		while store do
			for _, player in Players:GetPlayers() do
				local profile = PlayerData.get(player)
				if profile and profile.netWorth > 0 then
					pcall(store.SetAsync, store, tostring(player.UserId), math.floor(profile.netWorth))
				end
			end
			local success, pages = pcall(store.GetSortedAsync, store, false, GLOBAL_ROWS)
			if success then
				local list = {}
				for _, entry in pages:GetCurrentPage() do
					local userId = tonumber(entry.key)
					if userId then
						table.insert(list, { userId = userId, name = nameFor(userId), value = entry.value })
					end
				end
				globalTop = list
				globalAvailable = true
			end
			task.wait(Config.LeaderboardRefresh)
		end
	end)

	-- server ranking + every island board, every few seconds
	while true do
		findBoards()
		local ranking = serverRanking()
		for board, gui in boards do
			if board.Parent then
				render(board, gui, ranking)
			else
				boards[board] = nil
			end
		end
		task.wait(SERVER_REFRESH)
	end
end

return Leaderboard
