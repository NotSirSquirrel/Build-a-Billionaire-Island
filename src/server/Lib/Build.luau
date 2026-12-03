-- Build: tiny procedural-modelling helpers. Everything in the world is made of
-- parts generated here, so the place file needs no hand-made assets.
local Build = {}

local DEFAULTS = {
	Anchored = true,
	TopSurface = Enum.SurfaceType.Smooth,
	BottomSurface = Enum.SurfaceType.Smooth,
	Material = Enum.Material.SmoothPlastic,
}

function Build.part(props): BasePart
	local className = props.ClassName or "Part"
	local part = Instance.new(className)
	for key, value in DEFAULTS do
		part[key] = value
	end
	for key, value in props do
		if key ~= "Parent" and key ~= "ClassName" then
			part[key] = value
		end
	end
	part.Parent = props.Parent
	return part
end

-- Vertical cylinder whose TOP face is at topCFrame.
function Build.disc(parent: Instance, topCFrame: CFrame, radius: number, height: number, color: Color3, material: Enum.Material?)
	return Build.part({
		Name = "Disc",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, radius * 2, radius * 2),
		CFrame = topCFrame * CFrame.new(0, -height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Parent = parent,
	})
end

function Build.billboard(adornee: BasePart, text: string, color: Color3, size: UDim2?, offset: Vector3?, maxDistance: number?)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = size or UDim2.fromOffset(220, 60)
	gui.StudsOffsetWorldSpace = offset or Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = maxDistance or 250
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.RichText = true
	label.Parent = gui
	gui.Adornee = adornee
	gui.Parent = adornee
	return gui
end

function Build.palmTree(parent: Instance, base: CFrame, height: number?)
	height = height or 18 + math.random() * 8
	local model = Instance.new("Model")
	model.Name = "PalmTree"
	local lean = CFrame.Angles(math.rad(math.random(-10, 10)), math.random() * math.pi * 2, math.rad(math.random(-10, 10)))
	local segments = 5
	local cf = base * lean
	for i = 1, segments do
		Build.part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(height / segments + 0.4, 2.2 - i * 0.15, 2.2 - i * 0.15),
			CFrame = cf * CFrame.new(0, height / segments / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
			Color = if i % 2 == 0 then Color3.fromRGB(130, 90, 55) else Color3.fromRGB(150, 105, 65),
			Material = Enum.Material.Wood,
			CanCollide = false,
			Parent = model,
		})
		cf = cf * CFrame.new(0, height / segments, 0) * CFrame.Angles(math.rad(3), 0, 0)
	end
	for i = 1, 6 do
		local angle = (i / 6) * math.pi * 2
		Build.part({
			Size = Vector3.new(2.6, 0.4, 11),
			CFrame = cf * CFrame.Angles(0, angle, 0) * CFrame.Angles(math.rad(-25), 0, 0) * CFrame.new(0, 0, -5),
			Color = Color3.fromRGB(60, 190, 70),
			Material = Enum.Material.Grass,
			CanCollide = false,
			Parent = model,
		})
	end
	Build.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.6, 1.6, 1.6),
		CFrame = cf * CFrame.new(0.8, -0.8, 0),
		Color = Color3.fromRGB(110, 75, 40),
		CanCollide = false,
		Parent = model,
	})
	model.Parent = parent
	return model
end

function Build.rock(parent: Instance, cf: CFrame, size: number)
	return Build.part({
		Name = "Rock",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(size, size * 0.7, size),
		CFrame = cf * CFrame.Angles(0, math.random() * 6, 0),
		Color = Color3.fromRGB(120, 120, 125),
		Material = Enum.Material.Slate,
		Parent = parent,
	})
end

function Build.umbrella(parent: Instance, base: CFrame, color: Color3)
	Build.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(7, 0.4, 0.4),
		CFrame = base * CFrame.new(0, 3.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(240, 240, 240),
		CanCollide = false,
		Parent = parent,
	})
	Build.part({
		ClassName = "WedgePart",
		Size = Vector3.new(7, 1.2, 3.5),
		CFrame = base * CFrame.new(0, 7.2, -1.75),
		Color = color,
		CanCollide = false,
		Parent = parent,
	})
	Build.part({
		ClassName = "WedgePart",
		Size = Vector3.new(7, 1.2, 3.5),
		CFrame = base * CFrame.new(0, 7.2, 1.75) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(255, 255, 255),
		CanCollide = false,
		Parent = parent,
	})
end

---------------------------------------------------------------------------
-- Buildings: one generator per style. base = CFrame at the pad's top centre,
-- facing -Z towards the street. Returns the model and its total height.
---------------------------------------------------------------------------
local function windowRow(model: Model, cf: CFrame, width: number, depth: number, color: Color3)
	-- glowing window strip on the front and both sides
	Build.part({
		Size = Vector3.new(width - 2, 2.4, 0.3),
		CFrame = cf * CFrame.new(0, 0, -depth / 2 - 0.1),
		Color = color,
		Material = Enum.Material.Glass,
		Transparency = 0.1,
		Reflectance = 0.25,
		CanCollide = false,
		Parent = model,
	})
	for _, side in { -1, 1 } do
		Build.part({
			Size = Vector3.new(0.3, 2.4, depth - 2),
			CFrame = cf * CFrame.new(side * (width / 2 + 0.1), 0, 0),
			Color = color,
			Material = Enum.Material.Glass,
			Transparency = 0.1,
			Reflectance = 0.25,
			CanCollide = false,
			Parent = model,
		})
	end
end

local function door(model: Model, base: CFrame, depth: number, accent: Color3)
	Build.part({
		Size = Vector3.new(4, 6, 0.4),
		CFrame = base * CFrame.new(0, 3, -depth / 2 - 0.15),
		Color = accent,
		CanCollide = false,
		Parent = model,
	})
end

local STYLE = {}

function STYLE.stand(model: Model, base: CFrame, def, level: number)
	local w, d = 12 + level * 0.4, 9 + level * 0.3
	local h = 7 + level * 0.3
	Build.part({ Size = Vector3.new(w, h, d), CFrame = base * CFrame.new(0, h / 2, 0), Color = def.color, Material = Enum.Material.WoodPlanks, Parent = model })
	-- counter
	Build.part({ Size = Vector3.new(w - 2, 3, 2), CFrame = base * CFrame.new(0, 1.5, -d / 2 - 1), Color = Color3.fromRGB(240, 240, 240), Parent = model })
	-- striped awning
	for i = 0, 3 do
		Build.part({
			ClassName = "WedgePart",
			Size = Vector3.new(w / 4, 1.5, 4),
			CFrame = base * CFrame.new(-w / 2 + w / 8 + i * w / 4, h - 1, -d / 2 - 2) * CFrame.Angles(0, math.pi, 0),
			Color = if i % 2 == 0 then def.accent else Color3.fromRGB(255, 255, 255),
			CanCollide = false,
			Parent = model,
		})
	end
	Build.part({ Size = Vector3.new(w + 1, 1, d + 1), CFrame = base * CFrame.new(0, h + 0.5, 0), Color = def.accent, Parent = model })
	if level >= 4 then
		Build.umbrella(model, base * CFrame.new(w / 2 + 4, 0, -d / 2), def.accent)
	end
	if level >= 7 then
		Build.umbrella(model, base * CFrame.new(-w / 2 - 4, 0, -d / 2), def.color)
	end
	return h + 1
end

function STYLE.shop(model: Model, base: CFrame, def, level: number)
	local floors = 1 + level // 3
	local w, d, fh = 18, 15, 8
	for f = 0, floors - 1 do
		local fcf = base * CFrame.new(0, f * fh + fh / 2, 0)
		Build.part({ Size = Vector3.new(w, fh, d), CFrame = fcf, Color = def.color, Parent = model })
		windowRow(model, fcf * CFrame.new(0, 0.6, 0), w, d, Color3.fromRGB(150, 220, 255))
	end
	local top = floors * fh
	Build.part({ Size = Vector3.new(w + 1.5, 1.2, d + 1.5), CFrame = base * CFrame.new(0, top + 0.6, 0), Color = def.accent, Parent = model })
	Build.part({
		Size = Vector3.new(w, 0.6, 3.5),
		CFrame = base * CFrame.new(0, fh - 1.5, -d / 2 - 1.75),
		Color = def.accent,
		CanCollide = false,
		Parent = model,
	})
	door(model, base, d, def.accent)
	if level >= 5 then
		-- rooftop sign
		local sign = Build.part({ Size = Vector3.new(w - 4, 3, 0.6), CFrame = base * CFrame.new(0, top + 2.7, -d / 2 + 1), Color = def.accent, Material = Enum.Material.Neon, Parent = model })
		sign.Name = "RoofSign"
	end
	return top + 1.2
end

function STYLE.tower(model: Model, base: CFrame, def, level: number)
	local floors = 2 + level
	local w, d, fh = 15, 15, 7
	Build.part({ Size = Vector3.new(w + 4, 1, d + 4), CFrame = base * CFrame.new(0, 0.5, 0), Color = def.accent, Parent = model })
	for f = 0, floors - 1 do
		local fcf = base * CFrame.new(0, 1 + f * fh + fh / 2, 0)
		Build.part({ Size = Vector3.new(w, fh, d), CFrame = fcf, Color = def.color, Parent = model })
		windowRow(model, fcf * CFrame.new(0, 0.4, 0), w, d, Color3.fromRGB(120, 190, 255))
	end
	local top = 1 + floors * fh
	Build.part({ Size = Vector3.new(w + 1, 1.5, d + 1), CFrame = base * CFrame.new(0, top + 0.75, 0), Color = def.accent, Parent = model })
	-- crown / antenna
	Build.part({ Size = Vector3.new(w * 0.6, 3, d * 0.6), CFrame = base * CFrame.new(0, top + 3, 0), Color = def.accent, Material = Enum.Material.Neon, Parent = model })
	Build.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(4 + level, 0.5, 0.5),
		CFrame = base * CFrame.new(0, top + 4.5 + (4 + level) / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(220, 220, 220),
		Material = Enum.Material.Metal,
		Parent = model,
	})
	door(model, base * CFrame.new(0, 1, 0), d, def.accent)
	return top + 8 + level
end

function STYLE.mansion(model: Model, base: CFrame, def, level: number)
	local floors = 1 + level // 4
	local w, d, fh = 30, 16, 9
	for f = 0, floors - 1 do
		local fw = w - f * 6
		local fcf = base * CFrame.new(0, f * fh + fh / 2, 2)
		Build.part({ Size = Vector3.new(fw, fh, d), CFrame = fcf, Color = def.color, Material = Enum.Material.Marble, Parent = model })
		windowRow(model, fcf * CFrame.new(0, 0.6, 0), fw, d, Color3.fromRGB(170, 230, 255))
		Build.part({ Size = Vector3.new(fw + 1.5, 1, d + 1.5), CFrame = base * CFrame.new(0, (f + 1) * fh + 0.5, 2), Color = def.accent, Material = Enum.Material.Metal, Parent = model })
	end
	-- columns
	for i = -2, 2 do
		Build.part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(fh, 1.4, 1.4),
			CFrame = base * CFrame.new(i * 5, fh / 2, -d / 2 + 0.5) * CFrame.Angles(0, 0, math.pi / 2),
			Color = Color3.fromRGB(250, 250, 250),
			Material = Enum.Material.Marble,
			Parent = model,
		})
	end
	door(model, base * CFrame.new(0, 0, 2), d, def.accent)
	-- pool
	Build.part({ Size = Vector3.new(16, 0.4, 5), CFrame = base * CFrame.new(0, 0.3, -d / 2 - 5), Color = Color3.fromRGB(60, 200, 255), Material = Enum.Material.Glass, Transparency = 0.2, Parent = model })
	if level >= 6 then
		local gold = Build.part({ Size = Vector3.new(3, 3, 3), Shape = Enum.PartType.Ball, CFrame = base * CFrame.new(0, floors * fh + 3, 2), Color = def.accent, Material = Enum.Material.Neon, Parent = model })
		gold.Name = "GoldOrb"
	end
	return floors * fh + 5
end

function Build.building(def, level: number, base: CFrame): (Model, number)
	local model = Instance.new("Model")
	model.Name = def.id
	local generator = STYLE[def.style] or STYLE.shop
	local height = generator(model, base, def, level)
	return model, height
end

return Build
