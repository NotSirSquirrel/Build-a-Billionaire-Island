-- EstatePanel: everything you can build on your estate, in three tabs:
-- the main house levels, outdoor builds around the grounds, and furniture
-- for inside the house. Prices are previews; the server re-checks them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local State = require(Lib.State)
local Remotes = require(Lib.Remotes)

local EstatePanel = {}

local TABS = {
	{ key = "house", text = "🏠 House", color = UI.Colors.Gold },
	{ key = "outdoor", text = "🌳 Outdoor", color = UI.Colors.Green },
	{ key = "furniture", text = "🛋️ Furniture", color = UI.Colors.Pink },
}

local function pct(value: number): string
	return ("+%d%%"):format(math.floor(value * 100 + 0.5))
end

function EstatePanel.start()
	local _, body = UI.panel("Estate", "🏡 Your Estate", Color3.fromRGB(200, 130, 40))
	UI.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })

	local summary = UI.label({
		Text = "",
		Size = UDim2.new(1, -12, 0, 30),
		LayoutOrder = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = body,
	})
	local status = UI.label({
		Text = "",
		Size = UDim2.new(1, -12, 0, 22),
		LayoutOrder = 2,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.fromRGB(255, 220, 160),
		Parent = body,
	})
	local tabBar = UI.new("Frame", { Size = UDim2.new(1, -12, 0, 46), BackgroundTransparency = 1, LayoutOrder = 3, Parent = body }, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local current = "house"
	local tabButtons = {}
	local rows = {} -- { kind, row, info, button, id }
	local refresh: () -> ()

	for index, tab in TABS do
		tabButtons[tab.key] = UI.button({ Text = tab.text, Color = tab.color, Size = UDim2.fromOffset(180, 44), LayoutOrder = index, Parent = tabBar }, function()
			current = tab.key
			refresh()
		end)
	end

	local function makeRow(kind: string, order: number, icon: string, name: string, onClick: () -> ())
		local row = UI.new("Frame", { Size = UDim2.new(1, -12, 0, 72), BackgroundColor3 = UI.Colors.PanelLight, LayoutOrder = 10 + order, Parent = body }, { UI.corner(12) })
		local badge = UI.new("Frame", { Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = Color3.fromRGB(35, 45, 75), Parent = row }, { UI.corner(10) })
		UI.label({ Text = icon, Size = UDim2.fromScale(1, 1), Parent = badge })
		local title = UI.label({ Text = name, Size = UDim2.new(1, -270, 0, 30), Position = UDim2.fromOffset(72, 6), TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		local info = UI.label({
			Text = "",
			Size = UDim2.new(1, -270, 0, 28),
			Position = UDim2.fromOffset(72, 38),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(200, 230, 255),
			Font = Enum.Font.GothamBold,
			Parent = row,
		})
		local button = UI.button({ Text = "", Size = UDim2.fromOffset(180, 52), Position = UDim2.new(1, -188, 0, 10), Parent = row }, onClick)
		return { kind = kind, row = row, title = title, info = info, button = button }
	end

	for level, def in Config.HouseLevels do
		local entry = makeRow("house", level, "🏠", ("Lv %d · %s"):format(level, def.name), function()
			Remotes.fire("BuildHome", "House")
		end)
		entry.level = level
		table.insert(rows, entry)
	end
	for index, item in Config.EstateItems do
		local entry = makeRow(item.kind, index, item.icon, item.name, function()
			Remotes.fire("BuildHome", item.id)
		end)
		entry.item = item
		table.insert(rows, entry)
	end

	local hint = UI.label({
		Text = "",
		Size = UDim2.new(1, -12, 0, 56),
		LayoutOrder = 999,
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.fromRGB(255, 220, 160),
		Parent = body,
	})

	local function setButton(button: TextButton, text: string, color: Color3)
		button.Text = text
		button.BackgroundColor3 = color
	end

	refresh = function()
		local data = State.data
		if not data then
			return
		end
		local home = data.home
		local items = home.items or {}
		local now = State.serverNow()
		local built, total = Config.estateProgress(home)
		summary.Text = ("Built <font color=\"#FFE066\">%d/%d</font> · Estate bonus <font color=\"#7CFF7C\">%s income</font>"):format(
			built, total, pct(Config.estateBonus(home)))
		local busy = home.readyAt ~= nil
		if busy then
			local what = if home.building == "House"
				then (Config.HouseLevels[home.level + 1] or { name = "house" }).name
				else (Config.EstateItemsById[home.building] or { name = "something" }).name
			status.Text = ("🔨 Builders are working on %s · %s left"):format(what, Format.time(home.readyAt - now))
		else
			status.Text = "👷 Builders are free! Furniture arrives instantly."
		end
		for key, button in tabButtons do
			button.BackgroundTransparency = if key == current then 0 else 0.45
		end

		local hidden = 0
		for _, entry in rows do
			-- only show what you've built and what you can build right now
			local shown = entry.kind == current
			if shown and entry.level then
				shown = entry.level <= home.level + 1
			elseif shown then
				local item = entry.item
				shown = items[item.id] == true or (busy and home.building == item.id) or Config.estateCanBuild(home, item)
				if not shown then
					hidden += 1
				end
			end
			entry.row.Visible = shown
			if not shown then
				continue
			end
			if entry.level then
				local level = entry.level
				local def = Config.HouseLevels[level]
				entry.info.Text = ("%s · <font color=\"#7CFF7C\">%s</font>"):format(def.description, pct(Config.EstateBonus.house))
				if level <= home.level then
					setButton(entry.button, "✅ Built", UI.Colors.Gray)
				elseif level == home.level + 1 then
					if busy and home.building == "House" then
						setButton(entry.button, "🔨 " .. Format.time(home.readyAt - now), UI.Colors.Gray)
					elseif busy then
						setButton(entry.button, "⏳ Builders busy", UI.Colors.Gray)
					else
						setButton(entry.button, "Build " .. Format.money(def.cost), if data.cash >= def.cost then UI.Colors.Green else UI.Colors.Gray)
					end
				else
					setButton(entry.button, "🔒 " .. Format.money(def.cost), UI.Colors.Gray)
				end
			else
				local item = entry.item
				local isNew = not items[item.id] and item.house == home.level
				entry.title.Text = (if isNew then "🆕 " else "") .. item.name
				local where = if item.kind == "furniture" then "inside your house" else "on your estate"
				entry.info.Text = ("%s · <font color=\"#7CFF7C\">%s</font> · %s"):format(item.description, pct(Config.EstateBonus[item.kind]), where)
				local canBuild, reason = Config.estateCanBuild(home, item)
				local needsBuilders = (item.time or 0) > 0
				if items[item.id] then
					setButton(entry.button, "✅ Built", UI.Colors.Gray)
				elseif busy and home.building == item.id then
					setButton(entry.button, "🔨 " .. Format.time(home.readyAt - now), UI.Colors.Gray)
				elseif not canBuild then
					setButton(entry.button, "🔒 " .. (reason or "Locked"), UI.Colors.Gray)
				elseif busy and needsBuilders then
					setButton(entry.button, "⏳ Builders busy", UI.Colors.Gray)
				else
					setButton(entry.button, (if needsBuilders then "Build " else "Buy ") .. Format.money(item.cost), if data.cash >= item.cost then UI.Colors.Green else UI.Colors.Gray)
				end
			end
		end

		local nextLevel = Config.HouseLevels[home.level + 1]
		if current == "house" then
			hint.Text = if nextLevel then "⬆️ Every house upgrade unlocks new builds and furniture!" else "👑 Your house is maxed out!"
		elseif hidden > 0 and nextLevel then
			hint.Text = ("🔒 %d more unlock as you upgrade your house (next: %s)"):format(hidden, nextLevel.name)
		elseif hidden > 0 then
			hint.Text = ("🔒 %d more unlock when you build what they need"):format(hidden)
		else
			hint.Text = ""
		end
		hint.Visible = hint.Text ~= ""
	end

	State.observe(refresh)
	State.CashChanged:Connect(function()
		if UI.isOpen("Estate") then
			refresh()
		end
	end)
end

return EstatePanel
