-- PetsPanel: hatch eggs and manage equipped pets.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PetModels = require(ReplicatedStorage.Shared.PetModels)
local Format = require(ReplicatedStorage.Shared.Format)
local Lib = script.Parent.Parent.Lib
local UI = require(Lib.UI)
local Viewport = require(Lib.Viewport)
local State = require(Lib.State)
local Remotes = require(Lib.Remotes)

local PetsPanel = {}

function PetsPanel.start()
	local _, body = UI.panel("Pets", "🐾 Pets", UI.Colors.Pink)

	-- eggs
	local eggRow = UI.new("Frame", { Size = UDim2.new(1, -12, 0, 110), BackgroundTransparency = 1, Parent = body }, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10) }),
	})
	for _, egg in Config.Eggs do
		local card = UI.new("Frame", { Size = UDim2.fromOffset(180, 110), BackgroundColor3 = UI.Colors.PanelLight, Parent = eggRow }, { UI.corner(14), UI.stroke(egg.color, 3) })
		local eggIcon = Viewport.new({ Size = UDim2.fromOffset(50, 54), Position = UDim2.fromOffset(2, 4), Parent = card })
		Viewport.show(eggIcon, PetModels.egg(egg.id), 1.0)
		UI.label({ Text = egg.name, Size = UDim2.new(1, -60, 0, 26), Position = UDim2.fromOffset(52, 8), TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
		UI.label({ Text = Format.money(egg.cost), Size = UDim2.new(1, -60, 0, 22), Position = UDim2.fromOffset(52, 34), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 230, 120), Parent = card })
		UI.button({ Text = "Hatch!", Color = UI.Colors.Pink, Size = UDim2.new(1, -16, 0, 40), Position = UDim2.fromOffset(8, 62), Parent = card }, function()
			Remotes.fire("HatchEgg", egg.id)
		end)
	end

	local stats = UI.label({ Text = "", Size = UDim2.new(1, -12, 0, 30), Position = UDim2.fromOffset(0, 118), TextXAlignment = Enum.TextXAlignment.Left, Parent = body })

	local grid = UI.new("Frame", { Size = UDim2.new(1, -12, 0, 0), Position = UDim2.fromOffset(0, 156), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = body }, {
		UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(135, 120), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local function refresh(data)
		for _, child in grid:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local equippedSet = {}
		for index, uid in data.equipped do
			if index <= data.petSlots then
				equippedSet[uid] = true
			end
		end
		local equippedCount = 0
		local equippedIds = {}
		for _, pet in data.pets do
			if equippedSet[pet.uid] then
				equippedCount += 1
				table.insert(equippedIds, pet.id)
			end
		end
		stats.Text = ("Equipped %d/%d  ·  Inventory %d/%d  ·  Pet boost <font color=\"#7CFF7C\">x%.2f</font>"):format(
			equippedCount, data.petSlots, #data.pets, data.petCapacity, Config.petMultiplier(equippedIds)
		)

		local sorted = table.clone(data.pets)
		table.sort(sorted, function(a, b)
			local ea, eb = equippedSet[a.uid] and 1 or 0, equippedSet[b.uid] and 1 or 0
			if ea ~= eb then
				return ea > eb
			end
			local pa, pb = Config.PetsById[a.id], Config.PetsById[b.id]
			return (pa and pa.boost or 0) > (pb and pb.boost or 0)
		end)

		for index, pet in sorted do
			local def = Config.PetsById[pet.id]
			if def then
				local rarity = Config.Rarities[def.rarity]
				local equipped = equippedSet[pet.uid] == true
				local card = UI.new("Frame", {
					LayoutOrder = index,
					BackgroundColor3 = if equipped then Color3.fromRGB(50, 120, 70) else UI.Colors.PanelLight,
					Parent = grid,
				}, { UI.corner(12), UI.stroke(rarity.color, 3) })
				local icon = Viewport.new({ Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(2, 2), Parent = card })
				Viewport.show(icon, PetModels.build(def.id), 1.05)
				UI.label({ Text = def.name, Size = UDim2.new(1, -54, 0, 22), Position = UDim2.fromOffset(50, 6), TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
				UI.label({ Text = ("x%.2f"):format(def.boost), Size = UDim2.new(1, -54, 0, 18), Position = UDim2.fromOffset(50, 28), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = rarity.color, Parent = card })
				UI.button({
					Text = if equipped then "Unequip" else "Equip",
					Color = if equipped then UI.Colors.Gray else UI.Colors.Green,
					Size = UDim2.new(1, -52, 0, 36),
					Position = UDim2.fromOffset(6, 76),
					Parent = card,
				}, function()
					Remotes.fire(if equipped then "UnequipPet" else "EquipPet", pet.uid)
				end)
				local armed = false
				local delete
				delete = UI.button({ Text = "🗑", Color = UI.Colors.Red, Size = UDim2.fromOffset(38, 36), Position = UDim2.new(1, -44, 0, 76), Parent = card }, function()
					if armed then
						Remotes.fire("DeletePet", pet.uid)
					else
						armed = true
						delete.Text = "OK?"
						task.delay(2, function()
							armed = false
							if delete.Parent then
								delete.Text = "🗑"
							end
						end)
					end
				end)
			end
		end
	end

	State.observe(refresh)
end

return PetsPanel
