-- Guide: always shows "what to do next" - a goal bar under the cash counter and a
-- glowing beam + bouncing arrow leading the player to the right pad.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local State = require(Lib.State)

local Guide = {}

local player = Players.LocalPlayer
local GOLD = Color3.fromRGB(255, 215, 60)

local function myIsland(): Model?
	for _, child in workspace:GetChildren() do
		if child:IsA("Model") and child:GetAttribute("OwnerUserId") == player.UserId then
			return child
		end
	end
	return nil
end

local function isDone(step, data): boolean
	if step.kind == "build" then
		local state = data.buildings[step.id]
		return state ~= nil and state.level >= step.level
	elseif step.kind == "zone" then
		return data.zonesUnlocked >= step.id
	elseif step.kind == "pet" then
		return #data.pets >= step.count
	elseif step.kind == "collect" then
		return (data.totalEarned or 0) > 0
	elseif step.kind == "house" then
		return data.home.level >= step.level
	elseif step.kind == "item" then
		return data.home.items[step.id] == true
	end
	return true
end

-- Returns (step index, step) of the first unfinished goal.
local function currentStep(data)
	for index, step in Config.Guide do
		if not isDone(step, data) then
			return index, step
		end
	end
	return nil, nil
end

local function costOf(step, data): number?
	if step.kind == "build" then
		local def = Config.BuildingsById[step.id]
		local state = data.buildings[step.id]
		if def and state and not state.readyAt and state.level < Config.MaxBuildingLevel then
			return Config.upgradeCost(def, state.level)
		end
	elseif step.kind == "zone" then
		return Config.Zones[step.id].cost
	elseif step.kind == "pet" then
		return Config.Eggs[1].cost
	elseif step.kind == "house" then
		local nextLevel = Config.HouseLevels[data.home.level + 1]
		if nextLevel and not data.home.readyAt then
			return nextLevel.cost
		end
	elseif step.kind == "item" then
		local item = Config.EstateItemsById[step.id]
		local busy = data.home.readyAt ~= nil and (item.time or 0) > 0
		if item and not busy and Config.estateCanBuild(data.home, item) then
			return item.cost
		end
	end
	return nil
end

local function welcome()
	local card = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(560, 420),
		BackgroundColor3 = UI.Colors.Panel,
		ZIndex = 30,
		Parent = UI.root,
	}, { UI.corner(20), UI.stroke(GOLD, 5) })
	UI.label({ Text = "🌴 Welcome to your island! 🌴", Size = UDim2.new(1, -30, 0, 50), Position = UDim2.fromOffset(15, 14), TextColor3 = GOLD, ZIndex = 31, Parent = card })
	local steps = {
		"🏗️  <b>Build</b> businesses on the white pads (hold <b>E</b>)",
		"💰  Businesses make money - step on the <b>gold COLLECT pad</b>",
		"⬆️  <b>Upgrade</b> buildings to earn more, unlock new areas",
		"🏡  Build your <b>dream estate</b> + furniture (every build boosts income)",
		"🐾  Hatch <b>pets</b> to multiply your cash",
		"🏆  Become the richest <b>BILLIONAIRE</b> in the server!",
	}
	for index, text in steps do
		UI.label({
			Text = text,
			Size = UDim2.new(1, -40, 0, 36),
			Position = UDim2.fromOffset(20, 72 + (index - 1) * 42),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 31,
			Parent = card,
		})
	end
	UI.button({ Text = "Let's get rich! ➜", Color = UI.Colors.Green, Size = UDim2.fromOffset(260, 56), Position = UDim2.new(0.5, -130, 1, -72), ZIndex = 31, Parent = card }, function()
		card:Destroy()
	end)
	UI.pop(card)
end

function Guide.start()
	-- goal bar
	local bar = UI.new("Frame", {
		Name = "GoalBar",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 136),
		Size = UDim2.fromOffset(520, 70),
		BackgroundColor3 = Color3.fromRGB(255, 190, 40),
		Visible = false,
		Parent = UI.root,
	}, { UI.corner(14), UI.stroke(Color3.fromRGB(15, 15, 25), 4) })
	local goalLabel = UI.label({ Text = "", Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(10, 4), Parent = bar })
	local hintLabel = UI.label({ Text = "", Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 40), Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(60, 30, 0), Parent = bar })
	hintLabel:FindFirstChildOfClass("UIStroke"):Destroy()
	goalLabel.Size = UDim2.new(1, -60, 0, 36)
	hintLabel.Size = UDim2.new(1, -60, 0, 24)

	-- X hides the goal bar and the beam; the small 🎯 button brings them back
	local hidden = false
	local reopen = UI.button({
		Text = "🎯",
		Color = Color3.fromRGB(255, 190, 40),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 136),
		Size = UDim2.fromOffset(56, 44),
		Visible = false,
		Parent = UI.root,
	}, function()
		hidden = false
	end)
	UI.button({ Text = "X", Color = UI.Colors.Red, Size = UDim2.fromOffset(40, 40), Position = UDim2.new(1, -46, 0.5, -20), Parent = bar }, function()
		hidden = true
	end)

	-- world pointer: beam from the player to the target + bouncing arrow
	local beam = Instance.new("Beam")
	beam.Color = ColorSequence.new(GOLD)
	beam.LightEmission = 1
	beam.Width0 = 1.2
	beam.Width1 = 1.2
	beam.FaceCamera = true
	beam.Segments = 20
	beam.CurveSize0 = 0
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0.1) })
	beam.Enabled = false
	beam.Parent = workspace.Terrain

	local targetAttachment = Instance.new("Attachment")
	targetAttachment.Parent = workspace.Terrain
	beam.Attachment1 = targetAttachment

	local arrowAnchor = Instance.new("Part")
	arrowAnchor.Anchored = true
	arrowAnchor.CanCollide = false
	arrowAnchor.CanQuery = false
	arrowAnchor.Transparency = 1
	arrowAnchor.Size = Vector3.one
	arrowAnchor.Parent = workspace
	local arrowGui = Instance.new("BillboardGui")
	arrowGui.Size = UDim2.fromOffset(120, 120)
	arrowGui.AlwaysOnTop = true
	arrowGui.Adornee = arrowAnchor
	arrowGui.Enabled = false
	arrowGui.Parent = arrowAnchor
	local arrowLabel = Instance.new("TextLabel")
	arrowLabel.BackgroundTransparency = 1
	arrowLabel.Size = UDim2.fromScale(1, 1)
	arrowLabel.Text = "⬇️"
	arrowLabel.TextScaled = true
	arrowLabel.Parent = arrowGui

	local targetPosition: Vector3? = nil
	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		t += dt
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		local show = targetPosition ~= nil and hrp ~= nil
		beam.Enabled = show and (hrp.Position - targetPosition).Magnitude > 12
		arrowGui.Enabled = show
		if show then
			local origin = hrp:FindFirstChild("GuideAttachment")
			if not origin then
				origin = Instance.new("Attachment")
				origin.Name = "GuideAttachment"
				origin.Position = Vector3.new(0, -2, 0)
				origin.Parent = hrp
			end
			beam.Attachment0 = origin
			targetAttachment.WorldPosition = targetPosition + Vector3.new(0, 1, 0)
			arrowAnchor.Position = targetPosition + Vector3.new(0, 14 + math.sin(t * 4) * 2, 0)
		end
	end)

	task.spawn(function()
		while not State.data do
			task.wait(0.2)
		end
		welcome()
	end)

	while true do
		task.wait(0.25)
		local data = State.data
		if not data then
			continue
		end
		local index, step = currentStep(data)
		reopen.Visible = hidden and step ~= nil
		if hidden then
			bar.Visible = false
			targetPosition = nil
			continue
		end
		if not step then
			bar.Visible = false
			targetPosition = nil
			continue
		end
		bar.Visible = true
		goalLabel.Text = ("🎯 GOAL %d/%d: %s"):format(index, #Config.Guide, step.text)

		local island = myIsland()
		local cost = costOf(step, data)
		local target: BasePart? = nil
		local collectPad = island and island:FindFirstChild("CollectPad", true) :: BasePart?

		if step.kind == "build" then
			local folder = island and island:FindFirstChild("Buildings")
			local building = folder and folder:FindFirstChild(step.id)
			target = building and building:FindFirstChild("Pad") :: BasePart?
		elseif step.kind == "zone" then
			local zones = island and island:FindFirstChild("Zones")
			local zone = zones and zones:FindFirstChild("Zone" .. step.id)
			target = zone and zone:FindFirstChild("UnlockSign") :: BasePart?
		elseif step.kind == "collect" then
			target = collectPad
		elseif step.kind == "house" or step.kind == "item" then
			local estate = island and island:FindFirstChild("Estate")
			local item = step.kind == "item" and Config.EstateItemsById[step.id]
			if item and item.kind == "furniture" then
				target = nil -- bought from the 🏡 Estate menu
			elseif item then
				local lot = estate and estate:FindFirstChild("Item_" .. step.id)
				target = lot and lot:FindFirstChild("EstateSign") :: BasePart?
			else
				local house = estate and estate:FindFirstChild("House")
				target = house and house:FindFirstChild("HouseSign") :: BasePart?
			end
		end

		local state = if step.kind == "build" then data.buildings[step.id] elseif step.kind == "house" or step.kind == "item" then data.home else nil
		local estateItem = step.kind == "item" and Config.EstateItemsById[step.id]
		if state == data.home and state.readyAt and step.kind == "item" and state.building ~= step.id then
			hintLabel.Text = "🔨 Your builders are busy - ready in " .. Format.time(state.readyAt - State.serverNow())
		elseif estateItem and estateItem.kind == "furniture" and cost and data.cash >= cost then
			hintLabel.Text = "✅ You can afford it! Open the 🏡 Estate menu → Furniture"
		elseif state and state.readyAt then
			hintLabel.Text = "🔨 Building... ready in " .. Format.time(state.readyAt - State.serverNow())
		elseif step.kind == "collect" then
			hintLabel.Text = "Follow the golden beam! Your businesses have made " .. Format.money(data.uncollected)
		elseif cost and data.cash >= cost then
			hintLabel.Text = if step.kind == "pet"
				then "You can afford it! Press 🐾 Pets and click Hatch"
				else "✅ You can afford it (" .. Format.money(cost) .. ")! Follow the beam and hold E"
		elseif cost and data.cash + data.uncollected >= cost then
			hintLabel.Text = "💰 Collect your cash first! (follow the beam to the gold pad)"
			target = collectPad
		elseif cost then
			hintLabel.Text = ("Need %s more · earning %s/s - upgrade buildings to earn faster!"):format(
				Format.money(cost - data.cash - data.uncollected),
				Format.money(data.incomePerSecond)
			)
		else
			hintLabel.Text = ""
		end

		targetPosition = if target then target.Position else nil
	end
end

return Guide
