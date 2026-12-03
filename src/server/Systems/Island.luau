-- Island: assigns each player a plot, generates their island, and rebuilds
-- building models when they change. Pad prompts and the collect pad only
-- raise signals - Economy decides what actually happens.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Build = require(script.Parent.Parent.Lib.Build)
local Models = require(script.Parent.Parent.Lib.Models)
local House = require(script.Parent.Parent.Lib.House)
local Estate = require(script.Parent.Parent.Lib.Estate)
local Furniture = require(script.Parent.Parent.Lib.Furniture)
local Signal = require(script.Parent.Parent.Lib.Signal)
local Net = require(script.Parent.Parent.Lib.Net)
local PlayerData = require(script.Parent.PlayerData)
local Monetization = require(script.Parent.Monetization)

local Island = {}
Island.PadTriggered = Signal.new() -- (player, buildingId)
Island.ZoneTriggered = Signal.new() -- (player, zoneId)
Island.CollectTouched = Signal.new() -- (player)
Island.HouseTriggered = Signal.new() -- (player, "House" | estateItemId)

-- Your estate is its own huge island right behind the spawn point, on the hub
-- side. Its front (-Z) faces the spawn; an avenue runs from the gate up to the
-- main house, and every buildable thing has its own lot around the grounds.
local ESTATE_CENTER = Vector3.new(0, 0, 190)
local ESTATE_RADIUS = 95
local HOUSE_LOT = CFrame.new(0, 0, 4) -- relative to the estate centre

local GRASS = Color3.fromRGB(95, 205, 85)
local SAND = Color3.fromRGB(240, 220, 160)
local PAVING = Color3.fromRGB(225, 220, 210)

type Plot = { index: number, origin: CFrame, owner: Player?, model: Model?, spawn: SpawnLocation? }

local plots: { Plot } = {}
local plotByPlayer: { [Player]: Plot } = {}

for i = 1, Config.MaxPlots do
	local angle = (i - 1) / Config.MaxPlots * math.pi * 2
	local position = Vector3.new(math.cos(angle) * Config.PlotRingRadius, Config.LandHeight, math.sin(angle) * Config.PlotRingRadius)
	-- +Z of the island faces the hub
	local origin = CFrame.lookAt(position, position + Vector3.new(position.X, 0, position.Z).Unit)
	plots[i] = { index = i, origin = origin, owner = nil }
end

local function landTop(plot: Plot, offset: Vector3): CFrame
	return plot.origin * CFrame.new(offset.X, 0, offset.Z)
end

---------------------------------------------------------------------------
-- Building pads
---------------------------------------------------------------------------
local function promptFor(pad: BasePart): ProximityPrompt
	local prompt = pad:FindFirstChildOfClass("ProximityPrompt")
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.HoldDuration = 0.25
		prompt.MaxActivationDistance = 22
		prompt.RequiresLineOfSight = false
		prompt.Parent = pad
	end
	return prompt
end

local function renderBuilding(plot: Plot, def)
	local owner = plot.owner
	local profile = owner and PlayerData.get(owner)
	if not plot.model or not profile then
		return
	end
	local container = plot.model:FindFirstChild("Buildings") :: Folder
	local old = container:FindFirstChild(def.id)
	if old then
		old:Destroy()
	end

	local zoneOpen = profile.zonesUnlocked >= def.zone
	if not zoneOpen then
		return -- pads appear once their zone is unlocked
	end

	local state = profile.buildings[def.id]
	local level = state.level
	-- face the centre of the building's area so the front is what players see
	local zoneCenter = Config.Zones[def.zone].center
	local from = Vector3.new(def.offset.X, 0, def.offset.Z)
	local toward = Vector3.new(zoneCenter.X, 0, zoneCenter.Z)
	local facing = if (toward - from).Magnitude > 1 then CFrame.lookAt(from, toward) else CFrame.new(from)
	local base = plot.origin * facing * CFrame.new(0, 0.6, 0)

	local folder = Instance.new("Model")
	folder.Name = def.id
	local pad = Build.part({
		Name = "Pad",
		Size = Vector3.new(26, 1.2, 26),
		CFrame = base * CFrame.new(0, -0.6, 0),
		Color = if level > 0 then PAVING else Color3.fromRGB(255, 255, 255),
		Material = Enum.Material.Concrete,
		Parent = folder,
	})

	local label: string
	local labelColor = Color3.fromRGB(255, 255, 255)
	local height = 6
	if level > 0 then
		local model, h = Models.building(def, level, base)
		model.Parent = folder
		height = h
		label = ("%s\n<font color=\"#7CFF7C\">Lv %d · %s/s</font>"):format(def.name, level, Format.money(Config.incomeAt(def, level)))
	else
		label = ("%s\n<font color=\"#FFE066\">FOR SALE · %s</font>"):format(def.name, Format.money(def.cost))
		-- "for sale" sign
		Build.part({ Size = Vector3.new(0.6, 6, 0.6), CFrame = base * CFrame.new(0, 3, -10), Color = Color3.fromRGB(140, 100, 60), Material = Enum.Material.Wood, Parent = folder })
		Build.part({ Size = Vector3.new(7, 4, 0.4), CFrame = base * CFrame.new(0, 7, -10), Color = Color3.fromRGB(255, 220, 80), Parent = folder })
	end

	local prompt = promptFor(pad)
	prompt.ObjectText = def.name
	if def.pass and not Monetization.has(owner, def.pass) then
		local passDef = Config.GamePassesByKey[def.pass]
		prompt.ActionText = "Unlock with " .. passDef.name
		label = ("%s\n<font color=\"#FFC83D\">🔒 %s gamepass</font>"):format(def.name, passDef.name)
		labelColor = Color3.fromRGB(255, 220, 120)
	elseif state.readyAt then
		prompt.ActionText = "Under construction..."
		label ..= "\n<font color=\"#FFA94D\">🔨 Upgrading...</font>"
		local scaffold = Build.part({
			Name = "Scaffold",
			Size = Vector3.new(24, height + 2, 24),
			CFrame = base * CFrame.new(0, (height + 2) / 2, 0),
			Color = Color3.fromRGB(255, 160, 40),
			Material = Enum.Material.ForceField,
			Transparency = 0.3,
			CanCollide = false,
			Parent = folder,
		})
		scaffold.CastShadow = false
	elseif level >= Config.MaxBuildingLevel then
		prompt.ActionText = "MAX LEVEL"
	elseif level == 0 then
		prompt.ActionText = "Build " .. Format.money(Config.upgradeCost(def, 0))
	else
		prompt.ActionText = "Upgrade " .. Format.money(Config.upgradeCost(def, level))
	end
	prompt.Triggered:Connect(function(player)
		if player ~= plot.owner then
			Net.notify(player, "That's not your island!", "error")
			return
		end
		if def.pass and not Monetization.has(player, def.pass) then
			local passDef = Config.GamePassesByKey[def.pass]
			if passDef.id ~= 0 then
				MarketplaceService:PromptGamePassPurchase(player, passDef.id)
			else
				Net.notify(player, "This gamepass isn't set up yet.", "error")
			end
			return
		end
		Island.PadTriggered:Fire(player, def.id)
	end)

	Build.billboard(pad, label, labelColor, UDim2.fromOffset(240, 80), Vector3.new(0, height + 6, 0), 220)
	folder.Parent = container
end

---------------------------------------------------------------------------
-- Zones
---------------------------------------------------------------------------
local function nearPad(localPosition: Vector3): boolean
	for _, def in Config.Buildings do
		if (Vector3.new(def.offset.X, 0, def.offset.Z) - localPosition).Magnitude < 20 then
			return true
		end
	end
	-- plaza, collect pad and path
	return math.abs(localPosition.X) < 32 and localPosition.Z > -40
end

local function renderZone(plot: Plot, zone)
	local owner = plot.owner
	local profile = owner and PlayerData.get(owner)
	if not plot.model or not profile then
		return
	end
	local container = plot.model:FindFirstChild("Zones") :: Folder
	local old = container:FindFirstChild("Zone" .. zone.id)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "Zone" .. zone.id
	local top = landTop(plot, zone.center)
	local unlocked = profile.zonesUnlocked >= zone.id

	if unlocked then
		Build.disc(model, top * CFrame.new(0, -3, 0), zone.radius + 12, 26, SAND, Enum.Material.Sand)
		Build.disc(model, top, zone.radius, 12, GRASS, Enum.Material.Grass)
		if zone.id > 1 then
			-- boardwalk joining this area to the starter island
			local direction = zone.center.Unit
			local junction = direction * (zone.center.Magnitude - zone.radius)
			Build.part({
				Size = Vector3.new(16, 1, 40),
				CFrame = plot.origin * CFrame.lookAt(junction, junction + direction) * CFrame.new(0, -0.4, 0),
				Color = Color3.fromRGB(160, 115, 70),
				Material = Enum.Material.WoodPlanks,
				Parent = model,
			})
		end
		local rng = Random.new(plot.index * 100 + zone.id)
		for i = 1, if zone.id == 1 then 12 else 8 do
			local angle = rng:NextNumber(0, math.pi * 2)
			local radius = zone.radius - rng:NextNumber(4, 10)
			local cf = top * CFrame.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			if not nearPad(zone.center + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)) then
				Build.palmTree(model, cf)
			end
		end
		for i = 1, 6 do
			local angle = rng:NextNumber(0, math.pi * 2)
			local cf = top * CFrame.new(math.cos(angle) * (zone.radius + 8), -2.5, math.sin(angle) * (zone.radius + 8))
			if nearPad(zone.center + Vector3.new(math.cos(angle) * (zone.radius + 8), 0, math.sin(angle) * (zone.radius + 8))) then
				continue
			end
			if i % 2 == 0 then
				Build.rock(model, cf, rng:NextNumber(4, 8))
			else
				Build.umbrella(model, cf, Color3.fromHSV(rng:NextNumber(), 0.7, 1))
			end
		end
	else
		-- a shallow sandbar with a "for sale" buoy-sign
		Build.disc(model, top * CFrame.new(0, -Config.LandHeight + 0.6, 0), zone.radius, 10, SAND, Enum.Material.Sand)
		local post = Build.part({
			Name = "UnlockSign",
			Size = Vector3.new(14, 8, 1),
			CFrame = top * CFrame.new(0, -Config.LandHeight + 5, 0) * CFrame.Angles(0, math.pi, 0),
			Color = Color3.fromRGB(255, 210, 70),
			Parent = model,
		})
		local canUnlock = profile.zonesUnlocked == zone.id - 1
		local text = ("🏝️ %s\n%s"):format(zone.name, if canUnlock then "Unlock for " .. Format.money(zone.cost) else "Unlock the previous area first")
		Build.billboard(post, text, Color3.fromRGB(255, 255, 255), UDim2.fromOffset(260, 90), Vector3.new(0, 8, 0), 400)
		local prompt = promptFor(post)
		prompt.ObjectText = zone.name
		prompt.ActionText = "Unlock " .. Format.money(zone.cost)
		prompt.MaxActivationDistance = 30
		prompt.Triggered:Connect(function(player)
			if player == plot.owner then
				Island.ZoneTriggered:Fire(player, zone.id)
			end
		end)
	end
	model.Parent = container
end

---------------------------------------------------------------------------
-- Estate
---------------------------------------------------------------------------
local function estateCF(plot: Plot): CFrame
	return plot.origin * CFrame.new(ESTATE_CENTER)
end

-- an item's lot centre, turned so its front faces the avenue down the middle
local function itemCF(plot: Plot, item): CFrame
	local pos = Vector3.new(item.pos.X, 0, item.pos.Y)
	local facing = if math.abs(pos.X) < 1 then CFrame.new(pos) else CFrame.lookAt(pos, Vector3.new(0, 0, pos.Z))
	return estateCF(plot) * facing
end

local function estateFolder(plot: Plot): Model?
	return plot.model and plot.model:FindFirstChild("Estate") :: Model?
end

local function ownerCheck(plot: Plot, player: Player): boolean
	if player ~= plot.owner then
		Net.notify(player, "That's not your estate!", "error")
		return false
	end
	return true
end

local function renderHouse(plot: Plot)
	local owner = plot.owner
	local profile = owner and PlayerData.get(owner)
	local estate = estateFolder(plot)
	if not estate or not profile or not owner then
		return
	end
	local old = estate:FindFirstChild("House")
	if old then
		old:Destroy()
	end
	local container = Instance.new("Model")
	container.Name = "House"
	local home = profile.home
	local base = estateCF(plot) * HOUSE_LOT
	local height, interior = House.draw(container, base, home.level, owner.DisplayName)
	if interior then
		local furniture = Instance.new("Model")
		furniture.Name = "Furniture"
		Furniture.draw(furniture, interior, home.items)
		furniture.Parent = container
	end

	local nextLevel = Config.HouseLevels[home.level + 1]
	local building = home.readyAt ~= nil and home.building == "House"
	local text
	if building then
		text = ("🏠 %s's House\n<font color=\"#FFA94D\">🔨 Building %s...</font>"):format(owner.DisplayName, nextLevel.name)
		local scaffold = Build.part({
			Name = "Scaffold",
			Size = Vector3.new(38, height + 4, 22),
			CFrame = base * CFrame.new(0, (height + 4) / 2, 11),
			Color = Color3.fromRGB(255, 160, 40),
			Material = Enum.Material.ForceField,
			Transparency = 0.3,
			CanCollide = false,
			Parent = container,
		})
		scaffold.CastShadow = false
	elseif nextLevel then
		text = ("🏠 %s's House · Lv %d/%d\n<font color=\"#FFE066\">Next: %s · %s</font>"):format(
			owner.DisplayName, home.level, #Config.HouseLevels, nextLevel.name, Format.money(nextLevel.cost))
	else
		text = ("👑 %s's Golden Palace\n<font color=\"#FFD700\">MAX LEVEL!</font>"):format(owner.DisplayName)
	end

	-- the build sign at the gate: hold E here to upgrade the house
	local post = Build.part({
		Name = "HouseSign",
		Size = Vector3.new(6, 3, 0.5),
		CFrame = base * CFrame.new(-10, 2.8, -25.5),
		Color = Color3.fromRGB(255, 200, 40),
		Parent = container,
	})
	Build.part({ Size = Vector3.new(0.4, 1.4, 0.4), CFrame = base * CFrame.new(-10, 0.7, -25.5), Color = Color3.fromRGB(120, 80, 45), Parent = container })
	local anchor = Build.part({
		Name = "LabelAnchor",
		Size = Vector3.one,
		CFrame = base * CFrame.new(0, 1, 10),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		Parent = container,
	})
	Build.billboard(anchor, text, Color3.fromRGB(255, 255, 255), UDim2.fromOffset(320, 84), Vector3.new(0, height + 5, 0), 400)
	local signLabel = Build.billboard(post, if nextLevel then "🏠 UPGRADE HOUSE" else "👑 GOLDEN PALACE", Color3.fromRGB(255, 230, 90), UDim2.fromOffset(190, 40), Vector3.new(0, 3, 0), 120)
	signLabel.Name = "SignLabel"

	local prompt = promptFor(post)
	prompt.ObjectText = "Your House"
	prompt.MaxActivationDistance = 25
	if building then
		prompt.ActionText = "Under construction..."
	elseif nextLevel then
		prompt.ActionText = ("Build %s %s"):format(nextLevel.name, Format.money(nextLevel.cost))
	else
		prompt.ActionText = "Max level!"
	end
	prompt.Triggered:Connect(function(player)
		if ownerCheck(plot, player) then
			Island.HouseTriggered:Fire(player, "House")
		end
	end)
	container.Parent = estate
end

local function renderItem(plot: Plot, item)
	local owner = plot.owner
	local profile = owner and PlayerData.get(owner)
	local estate = estateFolder(plot)
	if not estate or not profile then
		return
	end
	local name = "Item_" .. item.id
	local old = estate:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = name
	local home = profile.home
	local c = itemCF(plot, item)
	local size = Estate.SIZE[item.id] or Vector3.new(12, 8, 12)
	local owned = home.items[item.id] == true
	local building = home.readyAt ~= nil and home.building == item.id

	if owned then
		Estate.draw(model, item.id, c, home.items)
		model.Parent = estate
		return
	end

	local canBuild = Config.estateCanBuild(home, item)
	if not canBuild and not building then
		return -- not unlocked yet: the lot appears once you can build it
	end

	local shares = Estate.SHARES_LOT[item.id]
	if building then
		local scaffold = Build.part({
			Name = "Scaffold",
			Size = size,
			CFrame = c * CFrame.new(0, size.Y / 2 + (if shares then 4.5 else 0), 0),
			Color = Color3.fromRGB(255, 160, 40),
			Material = Enum.Material.ForceField,
			Transparency = 0.3,
			CanCollide = false,
			Parent = model,
		})
		scaffold.CastShadow = false
	end

	local isNew = item.house == home.level -- unlocked by your latest house upgrade
	-- an empty roped-off lot
	if not shares then
		local edge = Color3.fromRGB(255, 220, 80)
		Build.part({
			Size = Vector3.new(size.X, 0.1, size.Z),
			CFrame = c * CFrame.new(0, 0.05, 0),
			Color = Color3.fromRGB(255, 245, 200),
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.55,
			CanCollide = false,
			CanQuery = false,
			Parent = model,
		})
		for _, side in { -1, 1 } do
			Build.part({ Size = Vector3.new(size.X, 0.14, 0.5), CFrame = c * CFrame.new(0, 0.07, side * (size.Z / 2 - 0.25)), Color = edge, Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, Parent = model })
			Build.part({ Size = Vector3.new(0.5, 0.14, size.Z), CFrame = c * CFrame.new(side * (size.X / 2 - 0.25), 0.07, 0), Color = edge, Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, Parent = model })
		end
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				Build.part({ Size = Vector3.new(0.5, 2.4, 0.5), CFrame = c * CFrame.new(x * (size.X / 2 - 0.25), 1.2, z * (size.Z / 2 - 0.25)), Color = Color3.fromRGB(255, 140, 30), Parent = model })
			end
		end
	end

	-- for-sale sign at the front of the lot
	local signCf = if shares then c * CFrame.new(9, 0, -4) else c * CFrame.new(math.max(size.X / 2 - 3, 0), 0, -size.Z / 2 - 1.5)
	Build.part({ Size = Vector3.new(0.5, 5, 0.5), CFrame = signCf * CFrame.new(0, 2.5, 0), Color = Color3.fromRGB(140, 100, 60), Material = Enum.Material.Wood, Parent = model })
	local board = Build.part({
		Name = "EstateSign",
		Size = Vector3.new(5, 3, 0.4),
		CFrame = signCf * CFrame.new(0, 5.5, 0),
		Color = Color3.fromRGB(255, 210, 70),
		Parent = model,
	})
	local bonus = math.floor(Config.EstateBonus.outdoor * 100 + 0.5)
	local label
	if building then
		label = ("%s %s\n<font color=\"#FFA94D\">🔨 Building...</font>"):format(item.icon, item.name)
	else
		label = ("%s%s %s\n<font color=\"#7CFF7C\">%s · +%d%% income</font>"):format(
			if isNew then "🆕 " else "", item.icon, item.name, Format.money(item.cost), bonus)
	end
	Build.billboard(board, label, Color3.fromRGB(255, 255, 255), UDim2.fromOffset(230, 70), Vector3.new(0, 3.5, 0), 140)
	local prompt = promptFor(board)
	prompt.ObjectText = item.name
	prompt.ActionText = if building then "Under construction..." else "Build " .. Format.money(item.cost)
	prompt.Triggered:Connect(function(player)
		if ownerCheck(plot, player) then
			Island.HouseTriggered:Fire(player, item.id)
		end
	end)
	model.Parent = estate
end

local function renderEstate(plot: Plot)
	renderHouse(plot)
	for _, item in Config.EstateItems do
		if item.kind == "outdoor" then
			renderItem(plot, item)
		end
	end
end

-- true if a palm tree at estate-local p would land on a lot, the house or the avenue
local function onLot(p: Vector3): boolean
	if math.abs(p.X) < 30 and p.Z > -26 and p.Z < 40 then
		return true -- the house and garden
	end
	if math.abs(p.X) < 12 then
		return true -- the avenue
	end
	for _, item in Config.EstateItems do
		if item.kind == "outdoor" then
			local size = Estate.SIZE[item.id] or Vector3.new(12, 8, 12)
			local reach = math.max(size.X, size.Z) / 2 + 5
			if (Vector3.new(item.pos.X, 0, item.pos.Y) - p).Magnitude < reach then
				return true
			end
		end
	end
	return false
end

local function buildEstateGrounds(plot: Plot, model: Model, player: Player)
	local e = estateCF(plot)
	Build.disc(model, e * CFrame.new(0, -3.03, 0), ESTATE_RADIUS + 12, 26, SAND, Enum.Material.Sand)
	Build.disc(model, e * CFrame.new(0, -0.03, 0), ESTATE_RADIUS, 12, GRASS, Enum.Material.Grass)
	-- path from the spawn to the gate, then the avenue up to the house
	Build.part({ Size = Vector3.new(12, 0.3, 44), CFrame = plot.origin * CFrame.new(0, 0.15, 78), Color = PAVING, Material = Enum.Material.Concrete, Parent = model })
	Build.part({ Size = Vector3.new(12, 0.3, 76), CFrame = e * CFrame.new(0, 0.15, -58), Color = PAVING, Material = Enum.Material.Concrete, Parent = model })
	Build.disc(model, e * CFrame.new(0, 0.32, -55), 11, 0.3, Color3.fromRGB(235, 228, 215), Enum.Material.Slate)
	for z = -84, -26, 12 do
		if math.abs(z + 55) > 13 then
			for _, x in { -7.5, 7.5 } do
				Build.part({ Size = Vector3.new(0.5, 4, 0.5), CFrame = e * CFrame.new(x, 2, z), Color = Color3.fromRGB(35, 30, 40), Material = Enum.Material.Metal, Parent = model })
				local lamp = Build.part({ Size = Vector3.new(1, 1, 1), CFrame = e * CFrame.new(x, 4.4, z), Color = Color3.fromRGB(255, 220, 160), Material = Enum.Material.Neon, Parent = model })
				local light = Instance.new("PointLight")
				light.Range = 10
				light.Color = Color3.fromRGB(255, 220, 160)
				light.Parent = lamp
			end
		end
	end
	-- the gate
	local stone = Color3.fromRGB(235, 228, 215)
	local gold = Color3.fromRGB(255, 200, 40)
	for _, x in { -9, 9 } do
		Build.part({ Size = Vector3.new(3, 12, 3), CFrame = e * CFrame.new(x, 6, -90), Color = stone, Material = Enum.Material.Marble, Parent = model })
		Build.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 2.6, 2.6), CFrame = e * CFrame.new(x, 13.3, -90), Color = gold, Material = Enum.Material.Metal, Parent = model })
	end
	local arch = Build.part({ Size = Vector3.new(21, 2.6, 1.2), CFrame = e * CFrame.new(0, 13, -90), Color = Color3.fromRGB(35, 45, 75), Parent = model })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = gold
	text.Text = ("🏡 %s's Estate"):format(player.DisplayName)
	text.Parent = gui
	gui.Parent = arch
	Build.part({ Size = Vector3.new(21.6, 0.5, 1.6), CFrame = e * CFrame.new(0, 14.5, -90), Color = gold, Material = Enum.Material.Metal, Parent = model })
	Build.part({ Size = Vector3.new(21.6, 0.5, 1.6), CFrame = e * CFrame.new(0, 11.5, -90), Color = gold, Material = Enum.Material.Metal, Parent = model })
	-- palm trees around the edge, wherever there is no lot
	for i = 0, 35 do
		local angle = i / 36 * math.pi * 2
		local p = Vector3.new(math.cos(angle) * 86, 0, math.sin(angle) * 86)
		if not onLot(p) then
			Build.palmTree(model, e * CFrame.new(p), 15 + (i % 3) * 2)
		end
	end
end

---------------------------------------------------------------------------
-- Whole plot
---------------------------------------------------------------------------
local function buildPlot(plot: Plot, player: Player)
	local model = Instance.new("Model")
	model.Name = "Island_" .. player.Name
	model:SetAttribute("OwnerUserId", player.UserId)
	plot.model = model

	local zones = Instance.new("Folder")
	zones.Name = "Zones"
	zones.Parent = model
	local buildings = Instance.new("Folder")
	buildings.Name = "Buildings"
	buildings.Parent = model

	local origin = plot.origin
	-- plaza in the middle of the island + path from it past the collect pad to the spawn
	Build.disc(model, origin * CFrame.new(0, 0.15, -8), 24, 0.3, PAVING, Enum.Material.Concrete)
	Build.part({ Size = Vector3.new(14, 0.3, 46), CFrame = origin * CFrame.new(0, 0.15, 35), Color = PAVING, Material = Enum.Material.Concrete, Parent = model })
	-- your estate behind the spawn
	local estate = Instance.new("Model")
	estate.Name = "Estate"
	estate.Parent = model
	buildEstateGrounds(plot, estate, player)

	-- island leaderboard standing straight beside the spawn -> collect pad path,
	-- facing the path so you read it every time you walk to collect
	-- (filled in by Leaderboard.luau)
	local boardCf = origin * CFrame.lookAt(Vector3.new(24, 0, 32), Vector3.new(0, 0, 32))
	Build.part({ Size = Vector3.new(6, 0.6, 32), CFrame = origin * CFrame.new(24.5, 0.3, 32), Color = PAVING, Material = Enum.Material.Concrete, Parent = model })
	Build.part({ Size = Vector3.new(14, 0.3, 6), CFrame = origin * CFrame.new(14.5, 0.15, 32), Color = PAVING, Material = Enum.Material.Concrete, Parent = model })
	local board = Build.part({
		Name = "IslandLeaderboard",
		Size = Vector3.new(26, 18, 1),
		CFrame = boardCf * CFrame.new(0, 13, 0),
		Color = Color3.fromRGB(30, 40, 70),
		Parent = model,
	})
	board:SetAttribute("OwnerUserId", player.UserId)
	local frameGold = Color3.fromRGB(255, 200, 60)
	Build.part({ Size = Vector3.new(28, 1.2, 1.6), CFrame = boardCf * CFrame.new(0, 22.6, 0), Color = frameGold, Material = Enum.Material.Metal, Parent = model })
	Build.part({ Size = Vector3.new(28, 1.2, 1.6), CFrame = boardCf * CFrame.new(0, 3.4, 0), Color = frameGold, Material = Enum.Material.Metal, Parent = model })
	for _, x in { -13.6, 13.6 } do
		Build.part({ Size = Vector3.new(1.4, 23, 1.6), CFrame = boardCf * CFrame.new(x, 11.5, 0), Color = frameGold, Material = Enum.Material.Metal, Parent = model })
		Build.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.2, 2.2), CFrame = boardCf * CFrame.new(x, 23.6, 0), Color = Color3.fromRGB(255, 230, 120), Material = Enum.Material.Neon, Parent = model })
	end
	local trophy = Build.part({ Size = Vector3.new(1, 1, 1), CFrame = boardCf * CFrame.new(0, 27, 0), Transparency = 1, CanCollide = false, Parent = model })
	Build.billboard(trophy, "🏆", Color3.fromRGB(255, 220, 80), UDim2.fromOffset(90, 90), Vector3.zero, 400)

	-- collect pad: a giant gold coin platform ringed with cash
	local padCf = origin * CFrame.new(0, 0, 25)
	local gold = Color3.fromRGB(255, 200, 40)
	local cashGreen = Color3.fromRGB(70, 200, 90)
	local padModel = Instance.new("Model")
	padModel.Name = "CollectArea"
	padModel.Parent = model
	Build.disc(padModel, padCf * CFrame.new(0, 0.4, 0), 9.2, 0.4, Color3.fromRGB(60, 255, 120), Enum.Material.Neon).Name = "CollectRing"
	Build.disc(padModel, padCf * CFrame.new(0, 1, 0), 8, 1, gold, Enum.Material.Metal)
	Build.disc(padModel, padCf * CFrame.new(0, 1.1, 0), 6.6, 0.12, Color3.fromRGB(255, 225, 90), Enum.Material.Metal)
	Build.disc(padModel, padCf * CFrame.new(0, 1.15, 0), 5.6, 0.1, gold, Enum.Material.Metal)
	-- big "$" printed on top of the coin
	local face = Build.part({ Size = Vector3.new(10, 0.05, 10), CFrame = padCf * CFrame.new(0, 1.22, 0) * CFrame.Angles(0, math.pi, 0), Transparency = 1, CanCollide = false, Parent = padModel })
	local topGui = Instance.new("SurfaceGui")
	topGui.Face = Enum.NormalId.Top
	topGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	topGui.PixelsPerStud = 25
	topGui.LightInfluence = 0
	local dollar = Instance.new("TextLabel")
	dollar.BackgroundTransparency = 1
	dollar.Size = UDim2.fromScale(1, 1)
	dollar.Font = Enum.Font.FredokaOne
	dollar.TextScaled = true
	dollar.Text = "$"
	dollar.TextColor3 = Color3.fromRGB(200, 120, 0)
	dollar.TextStrokeColor3 = Color3.fromRGB(255, 240, 160)
	dollar.TextStrokeTransparency = 0
	dollar.Parent = topGui
	topGui.Parent = face
	-- cash bundles and coin stacks around the edge
	for i = 0, 7 do
		local angle = i / 8 * math.pi * 2 + math.pi / 8
		local spot = padCf * CFrame.new(math.cos(angle) * 10.6, 0, math.sin(angle) * 10.6) * CFrame.Angles(0, -angle, 0)
		if i % 2 == 0 then
			for h = 0, 2 + (i // 2) % 2 do
				Build.part({ Size = Vector3.new(2.4, 0.45, 1.2), CFrame = spot * CFrame.new(0, 0.25 + h * 0.47, 0) * CFrame.Angles(0, h * 0.2, 0), Color = cashGreen, Parent = padModel })
				Build.part({ Size = Vector3.new(0.4, 0.47, 1.22), CFrame = spot * CFrame.new(0, 0.25 + h * 0.47, 0) * CFrame.Angles(0, h * 0.2, 0), Color = Color3.fromRGB(240, 240, 230), CanCollide = false, Parent = padModel })
			end
		else
			for h = 0, 4 do
				Build.disc(padModel, spot * CFrame.new(0, 0.3 + h * 0.3, 0), 0.9, 0.28, gold, Enum.Material.Metal)
			end
		end
	end
	-- invisible hitbox: touching anywhere on the coin collects
	local collect = Build.part({
		Name = "CollectPad",
		Size = Vector3.new(17, 5, 17),
		CFrame = padCf * CFrame.new(0, 2.5, 0),
		Transparency = 1,
		CanCollide = false,
		Parent = padModel,
	})
	local label = Build.billboard(collect, "💰 COLLECT CASH", Color3.fromRGB(255, 240, 120), UDim2.fromOffset(260, 70), Vector3.new(0, 9, 0), 250)
	label.Name = "CollectLabel"
	local debounce = {}
	collect.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local toucher = character and Players:GetPlayerFromCharacter(character)
		if toucher and toucher == plot.owner and not debounce[toucher] then
			debounce[toucher] = true
			Island.CollectTouched:Fire(toucher)
			task.delay(1, function()
				debounce[toucher] = nil
			end)
		end
	end)

	-- owner sign
	local signPost = Build.part({ Size = Vector3.new(1, 14, 1), CFrame = origin * CFrame.new(-12, 7, 40), Color = Color3.fromRGB(140, 100, 60), Material = Enum.Material.Wood, Parent = model })
	local isVip = Monetization.has(player, "VIP")
	local signText = ("%s%s's Island"):format(if isVip then "👑 " else "", player.DisplayName)
	local sign = Build.billboard(signPost, signText, if isVip then Color3.fromRGB(255, 215, 60) else Color3.fromRGB(255, 255, 255), UDim2.fromOffset(400, 70), Vector3.new(0, 12, 0), 600)
	sign.Name = "OwnerSign"

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "IslandSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = origin * CFrame.new(0, 0.5, 55)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Enabled = false -- marker only; players are moved here on CharacterAdded
	spawn.Parent = model
	plot.spawn = spawn

	for _, zone in Config.Zones do
		renderZone(plot, zone)
	end
	for _, def in Config.Buildings do
		renderBuilding(plot, def)
	end
	renderEstate(plot)
	model.Parent = workspace
end

local function assignPlot(player: Player)
	for _, plot in plots do
		if not plot.owner then
			plot.owner = player
			plotByPlayer[player] = plot
			buildPlot(plot, player)
			if player.Character then
				Island.teleport(player, player)
			end
			return
		end
	end
	warn("[Island] no free plot for " .. player.Name)
end

local function releasePlot(player: Player)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	plotByPlayer[player] = nil
	plot.owner = nil
	if plot.model then
		plot.model:Destroy()
		plot.model = nil
	end
	plot.spawn = nil
end

---------------------------------------------------------------------------
-- Public API
---------------------------------------------------------------------------
function Island.refreshBuilding(player: Player, buildingId: string)
	local plot = plotByPlayer[player]
	local def = Config.BuildingsById[buildingId]
	if plot and def then
		renderBuilding(plot, def)
	end
end

function Island.refreshZones(player: Player)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	for _, zone in Config.Zones do
		renderZone(plot, zone)
	end
	for _, def in Config.Buildings do
		renderBuilding(plot, def)
	end
end

-- Redraw the estate after `id` changed ("House", an item id, or nil for everything).
function Island.refreshEstate(player: Player, id: string?)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	local item = id and Config.EstateItemsById[id]
	if item and item.kind == "furniture" then
		renderHouse(plot) -- furniture lives inside the house
	else
		renderEstate(plot) -- lots unlock/lock as the house levels up
	end
end

function Island.hasPlot(player: Player): boolean
	return plotByPlayer[player] ~= nil
end

-- Move `player` to `owner`'s island.
function Island.teleport(player: Player, owner: Player): boolean
	local plot = plotByPlayer[owner]
	local character = player.Character
	if not plot or not character then
		return false
	end
	local offset = if player == owner then CFrame.new(0, 4, 55) else CFrame.new(math.random(-4, 4), 4, 50)
	character:PivotTo(plot.origin * offset)
	return true
end

function Island.start()
	PlayerData.Loaded:Connect(assignPlot)
	Players.PlayerRemoving:Connect(releasePlot)
	local function watchCharacter(player: Player)
		player.CharacterAdded:Connect(function()
			task.defer(function()
				if plotByPlayer[player] then
					Island.teleport(player, player)
				end
			end)
		end)
	end
	Players.PlayerAdded:Connect(watchCharacter)
	for _, player in Players:GetPlayers() do
		watchCharacter(player)
	end
	Monetization.PassGranted:Connect(function(player, key)
		local plot = plotByPlayer[player]
		if not plot or not plot.model then
			return
		end
		if key == "VIP" then
			local sign = plot.model:FindFirstChild("OwnerSign", true)
			if sign then
				sign.Text.Text = "👑 " .. player.DisplayName .. "'s Island"
				sign.Text.TextColor3 = Color3.fromRGB(255, 215, 60)
			end
		end
		for _, def in Config.Buildings do
			if def.pass == key then
				renderBuilding(plot, def)
			end
		end
	end)
end

return Island
