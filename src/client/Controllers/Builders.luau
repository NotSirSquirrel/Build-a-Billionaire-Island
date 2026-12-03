-- Builders: whenever something is under construction (a "Scaffold" part appears
-- on any island), a small crew of mini builders in hard hats walks around it,
-- stops to face it and hammers away with sparks and dust. Purely visual.
local RunService = game:GetService("RunService")

local Builders = {}

local V = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles

local SKIN = { Color3.fromRGB(255, 205, 160), Color3.fromRGB(210, 150, 100), Color3.fromRGB(140, 90, 60), Color3.fromRGB(240, 190, 140) }
local SHIRTS = { Color3.fromRGB(255, 140, 30), Color3.fromRGB(255, 200, 40), Color3.fromRGB(60, 150, 255) }

type Worker = {
	model: Model,
	parts: { [string]: BasePart },
	bases: { [BasePart]: CFrame },
	s: number, -- distance along the perimeter
	state: string, -- "walk" | "hammer"
	timer: number,
	speed: number,
	swing: number,
	lastHit: number,
}

local crews: { [BasePart]: { Worker } } = {}

local function part(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

-- Builder local space: feet at y=0, facing -Z. Returns the worker.
local function makeWorker(index: number): Worker
	local model = Instance.new("Model")
	model.Name = "MiniBuilder"
	local skin = SKIN[index % #SKIN + 1]
	local shirt = SHIRTS[index % #SHIRTS + 1]
	local parts = {}
	local bases = {}
	local function add(name, size, cf, color, material, shape)
		local p = part(model, name, size, cf, color, material)
		if shape == "ball" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		end
		parts[name] = p
		bases[p] = cf
		return p
	end
	local jeans = Color3.fromRGB(50, 80, 150)
	add("LegL", V(0.5, 1.1, 0.5), CF(-0.27, 0.75, 0), jeans)
	add("LegR", V(0.5, 1.1, 0.5), CF(0.27, 0.75, 0), jeans)
	add("BootL", V(0.55, 0.3, 0.7), CF(-0.27, 0.15, -0.08), Color3.fromRGB(90, 60, 35))
	add("BootR", V(0.55, 0.3, 0.7), CF(0.27, 0.15, -0.08), Color3.fromRGB(90, 60, 35))
	add("Torso", V(1.15, 1.15, 0.6), CF(0, 1.85, 0), shirt)
	add("Stripe", V(1.17, 0.15, 0.62), CF(0, 1.75, 0), Color3.fromRGB(230, 255, 120), Enum.Material.Neon)
	add("Belt", V(1.17, 0.2, 0.62), CF(0, 1.33, 0), Color3.fromRGB(110, 70, 40))
	add("Head", V(0.85, 0.85, 0.85), CF(0, 2.85, 0), skin, nil, "ball")
	add("EyeL", V(0.12, 0.16, 0.06), CF(-0.17, 2.9, -0.41), Color3.fromRGB(20, 20, 25))
	add("EyeR", V(0.12, 0.16, 0.06), CF(0.17, 2.9, -0.41), Color3.fromRGB(20, 20, 25))
	add("Smile", V(0.3, 0.06, 0.05), CF(0, 2.68, -0.41), Color3.fromRGB(20, 20, 25))
	add("Hat", V(1.0, 0.55, 1.0), CF(0, 3.25, 0), Color3.fromRGB(255, 215, 30), nil, "ball")
	add("Brim", V(1.15, 0.1, 1.25), CF(0, 3.08, -0.08), Color3.fromRGB(255, 215, 30))
	add("ArmL", V(0.35, 1.05, 0.35), CF(-0.76, 1.85, 0), shirt)
	add("ArmR", V(0.35, 1.05, 0.35), CF(0.76, 1.85, 0), shirt)
	add("Handle", V(0.14, 0.9, 0.14), CF(0.76, 1.15, -0.35) * A(math.rad(90), 0, 0), Color3.fromRGB(140, 95, 55), Enum.Material.Wood)
	local head = add("HammerHead", V(0.55, 0.3, 0.28), CF(0.76, 1.15, -0.8), Color3.fromRGB(120, 120, 130), Enum.Material.Metal)

	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 140, 30))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.2, 0)
	sparks.Lifetime = NumberRange.new(0.25, 0.45)
	sparks.Speed = NumberRange.new(8, 14)
	sparks.SpreadAngle = Vector2.new(70, 70)
	sparks.Acceleration = V(0, -30, 0)
	sparks.Enabled = false
	sparks.Parent = head
	local dust = Instance.new("ParticleEmitter")
	dust.Name = "Dust"
	dust.Color = ColorSequence.new(Color3.fromRGB(220, 200, 170))
	dust.Transparency = NumberSequence.new(0.3, 1)
	dust.Size = NumberSequence.new(0.5, 1.6)
	dust.Lifetime = NumberRange.new(0.6)
	dust.Speed = NumberRange.new(1, 3)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Enabled = false
	dust.Parent = head

	return {
		model = model,
		parts = parts,
		bases = bases,
		s = 0,
		state = "walk",
		timer = 1 + math.random() * 2,
		speed = 6 + math.random() * 2,
		swing = 0,
		lastHit = 0,
	}
end

-- point + direction on a rounded rectangle around the scaffold footprint
local function perimeter(halfX: number, halfZ: number, s: number): (number, number, number, number)
	local w, d = halfX * 2, halfZ * 2
	local total = 2 * (w + d)
	s = s % total
	if s < w then
		return -halfX + s, -halfZ, 1, 0
	end
	s -= w
	if s < d then
		return halfX, -halfZ + s, 0, 1
	end
	s -= d
	if s < w then
		return halfX - s, halfZ, -1, 0
	end
	s -= w
	return -halfX, halfZ - s, 0, -1
end

local function pose(worker: Worker, root: CFrame, walkPhase: number, hammerAngle: number)
	local legSwing = math.sin(walkPhase) * 0.6
	local rot = {
		LegL = A(legSwing, 0, 0),
		BootL = A(legSwing, 0, 0),
		LegR = A(-legSwing, 0, 0),
		BootR = A(-legSwing, 0, 0),
		ArmL = A(-legSwing, 0, 0),
	}
	local pivots = {
		LegL = V(-0.27, 1.3, 0),
		BootL = V(-0.27, 1.3, 0),
		LegR = V(0.27, 1.3, 0),
		BootR = V(0.27, 1.3, 0),
		ArmL = V(-0.76, 2.35, 0),
	}
	local shoulder = V(0.76, 2.35, 0)
	local hammerRot = A(hammerAngle, 0, 0)
	for name, p in worker.parts do
		local base = worker.bases[p]
		local cf
		if name == "ArmR" or name == "Handle" or name == "HammerHead" then
			cf = CF(shoulder) * hammerRot * CF(-shoulder) * base
		elseif rot[name] then
			local pivot = pivots[name]
			cf = CF(pivot) * rot[name] * CF(-pivot) * base
		else
			cf = base
		end
		p.CFrame = root * cf
	end
end

local function addCrew(scaffold: BasePart)
	if crews[scaffold] then
		return
	end
	local size = scaffold.Size
	local count = if size.X * size.Z > 500 then 4 else 3
	local list = {}
	local halfX, halfZ = size.X / 2 + 2.5, size.Z / 2 + 2.5
	local total = 4 * (halfX + halfZ)
	for i = 1, count do
		local worker = makeWorker(i + math.random(0, 3))
		worker.s = (i - 1) / count * total
		worker.model.Parent = workspace
		table.insert(list, worker)
	end
	crews[scaffold] = list
	scaffold.AncestryChanged:Connect(function(_, parent)
		if not parent then
			for _, worker in list do
				worker.model:Destroy()
			end
			crews[scaffold] = nil
		end
	end)
end

function Builders.start()
	for _, descendant in workspace:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.Name == "Scaffold" then
			addCrew(descendant)
		end
	end
	workspace.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") and descendant.Name == "Scaffold" then
			task.defer(addCrew, descendant)
		end
	end)

	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		t += dt
		for scaffold, list in crews do
			local size = scaffold.Size
			local halfX, halfZ = size.X / 2 + 2.5, size.Z / 2 + 2.5
			-- ground under the scaffold, keeping its rotation around Y only
			local base = scaffold.CFrame * CF(0, -size.Y / 2, 0)
			for _, worker in list do
				worker.timer -= dt
				local x, z, dx, dz = perimeter(halfX, halfZ, worker.s)
				local position = (base * CF(x, 0, z)).Position
				local root
				if worker.state == "walk" then
					worker.s += worker.speed * dt
					local forward = base:VectorToWorldSpace(V(dx, 0, dz))
					root = CFrame.lookAt(position, position + forward)
					pose(worker, root, t * 10, 0)
					if worker.timer <= 0 then
						worker.state = "hammer"
						worker.timer = 1.8 + math.random() * 1.5
					end
				else
					-- face the building and hammer: fast down-swing, slower lift
					local center = (base * CF(0, 0, 0)).Position
					root = CFrame.lookAt(position, Vector3.new(center.X, position.Y, center.Z))
					worker.swing += dt * 4
					local cycle = worker.swing % 1
					-- raised over the head (2.8 rad) -> strike forward-down (0.9 rad) -> lift again
					local angle = if cycle < 0.35 then 2.8 - cycle / 0.35 * 1.9 else 0.9 + (cycle - 0.35) / 0.65 * 1.9
					pose(worker, root, 0, angle)
					-- one hit per cycle, at the bottom of the swing
					if worker.lastHit < 0.35 and cycle >= 0.35 then
						local head = worker.parts.HammerHead
						head.Sparks:Emit(10)
						head.Dust:Emit(3)
					end
					worker.lastHit = cycle
					if worker.timer <= 0 then
						worker.state = "walk"
						worker.timer = 2 + math.random() * 3
					end
				end
			end
		end
	end)
end

return Builders
