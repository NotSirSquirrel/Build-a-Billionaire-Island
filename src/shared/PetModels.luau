-- PetModels: builds a cute, detailed model for every pet (and every egg) out of
-- parts, plus pose() which animates wings, tails, claws and tentacles.
-- Used client-side only: followers in the world, the hatch reveal and menu icons.
-- Every model faces -Z with its body centred on the origin.
local Config = require(script.Parent.Config)

local PetModels = {}

local V = Vector3.new
local CF = CFrame.new
local A = CFrame.Angles
local M = Enum.Material

local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(25, 25, 30)
local PINK = Color3.fromRGB(255, 130, 160)
local GOLD = Color3.fromRGB(255, 205, 50)

-- kind: "blob" (ellipsoid), "box", "cyl" (axis = X), "ball"
local function add(m: Model, kind: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, anim: string?, pivot: Vector3?)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = material or M.SmoothPlastic
	part.Color = color
	part.Size = size
	if kind == "blob" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	elseif kind == "cyl" then
		part.Shape = Enum.PartType.Cylinder
	end
	part.CFrame = cf
	part:SetAttribute("Base", cf)
	if anim then
		part:SetAttribute("Anim", anim)
		part:SetAttribute("Pivot", pivot or Vector3.zero)
	end
	part.Parent = m
	return part
end

local function eyes(m: Model, x: number, y: number, z: number, s: number, irisColor: Color3?)
	for _, side in { -1, 1 } do
		local cx = side * x
		add(m, "blob", V(s, s * 1.1, s * 0.55), CF(cx, y, z), WHITE)
		add(m, "blob", V(s * 0.62, s * 0.75, s * 0.4), CF(cx, y - s * 0.05, z - s * 0.12), irisColor or BLACK)
		add(m, "blob", V(s * 0.24, s * 0.24, s * 0.12), CF(cx + s * 0.12, y + s * 0.15, z - s * 0.3), WHITE, M.Neon)
	end
end

local function cheeks(m: Model, x: number, y: number, z: number)
	for _, side in { -1, 1 } do
		local part = add(m, "blob", V(0.32, 0.18, 0.1), CF(side * x, y, z), PINK)
		part.Transparency = 0.3
	end
end

local function smile(m: Model, y: number, z: number, width: number)
	add(m, "blob", V(width, 0.12, 0.08), CF(0, y, z), BLACK)
end

local function legs4(m: Model, color: Color3, x: number, zFront: number, zBack: number, y: number)
	for _, side in { -1, 1 } do
		add(m, "blob", V(0.5, 0.75, 0.5), CF(side * x, y, zFront), color, nil, "leg", V(0, 0.3, 0))
		add(m, "blob", V(0.5, 0.75, 0.5), CF(side * x, y, zBack), color, nil, "legB", V(0, 0.3, 0))
	end
end

local function wings(m: Model, color: Color3, size: Vector3, x: number, y: number, z: number)
	add(m, "blob", size, CF(-x, y, z), color, nil, "wingL", V(size.X / 2 - 0.1, 0, 0))
	add(m, "blob", size, CF(x, y, z), color, nil, "wingR", V(-size.X / 2 + 0.1, 0, 0))
end

---------------------------------------------------------------------------
-- pets
---------------------------------------------------------------------------
local BUILDERS = {}

function BUILDERS.Crab(m, c)
	add(m, "blob", V(2.8, 1.3, 2.1), CF(0, 0, 0), c)
	add(m, "blob", V(2.3, 0.6, 1.7), CF(0, -0.35, 0), Color3.fromRGB(255, 180, 150))
	for _, side in { -1, 1 } do
		add(m, "box", V(0.14, 0.7, 0.14), CF(side * 0.45, 0.85, -0.55), c)
		-- claws
		add(m, "box", V(0.3, 0.3, 0.9), CF(side * 1.35, 0, -0.9) * A(0, side * -0.5, 0), c)
		add(m, "blob", V(0.9, 0.75, 0.7), CF(side * 1.6, 0.15, -1.45), c, nil, "claw", V(0, -0.3, 0.2))
		add(m, "blob", V(0.5, 0.35, 0.45), CF(side * 1.6, 0.55, -1.6), c, nil, "clawTop", V(0, -0.15, 0.2))
		for i, z in { -0.4, 0.15, 0.7 } do
			add(m, "box", V(0.9, 0.16, 0.16), CF(side * 1.55, -0.45 - i * 0.03, z) * A(0, 0, side * -0.55), c, nil, if i % 2 == 0 then "leg" else "legB", V(-side * 0.4, 0, 0))
		end
	end
	eyes(m, 0.45, 1.3, -0.55, 0.45)
	smile(m, 0.05, -1.05, 0.5)
	cheeks(m, 0.9, 0.2, -0.95)
end

function BUILDERS.Seagull(m, c)
	add(m, "blob", V(1.6, 1.5, 2.3), CF(0, 0, 0.1), c)
	add(m, "blob", V(1.25, 1.2, 1.25), CF(0, 0.85, -0.75), c)
	add(m, "blob", V(0.4, 0.32, 0.85), CF(0, 0.72, -1.55) * A(0.2, 0, 0), Color3.fromRGB(255, 200, 40))
	add(m, "blob", V(0.12, 0.12, 0.12), CF(0, 0.62, -1.82), Color3.fromRGB(230, 50, 40))
	wings(m, Color3.fromRGB(170, 175, 190), V(1.8, 0.25, 1.2), 1.25, 0.25, 0.2)
	add(m, "blob", V(0.9, 0.2, 0.9), CF(0, 0.15, 1.35), Color3.fromRGB(170, 175, 190), nil, "tailUp", V(0, 0, -0.4))
	for _, side in { -1, 1 } do
		add(m, "blob", V(0.4, 0.15, 0.5), CF(side * 0.35, -0.85, -0.1), Color3.fromRGB(255, 150, 50))
	end
	eyes(m, 0.36, 1.0, -1.25, 0.35)
end

function BUILDERS.Starfish(m, c)
	add(m, "blob", V(1.3, 1.3, 0.6), CF(0, 0.2, 0), c, nil, "spin")
	for k = 0, 4 do
		local a = k * math.pi * 2 / 5
		local cf = CF(0, 0.2, 0) * A(0, 0, a) * CF(0, 1.0, 0)
		add(m, "blob", V(0.75, 1.7, 0.45), cf, c, nil, "spin")
		add(m, "blob", V(0.18, 0.18, 0.1), cf * CF(0, 0.2, -0.22), Color3.fromRGB(255, 220, 180), nil, "spin")
	end
	eyes(m, 0.25, 0.35, -0.3, 0.32)
	smile(m, 0, -0.32, 0.3)
end

function BUILDERS.Turtle(m, c)
	local shell = Color3.fromRGB(150, 105, 55)
	add(m, "blob", V(2.4, 1.4, 2.6), CF(0, 0.25, 0.1), shell)
	add(m, "blob", V(2.6, 0.45, 2.8), CF(0, -0.3, 0.1), Color3.fromRGB(190, 200, 120))
	for _, p in { V(0, 0.95, 0.1), V(-0.6, 0.75, -0.4), V(0.6, 0.75, -0.4), V(-0.6, 0.75, 0.6), V(0.6, 0.75, 0.6) } do
		add(m, "blob", V(0.7, 0.25, 0.7), CF(p), Color3.fromRGB(200, 150, 80))
	end
	add(m, "blob", V(1.0, 0.9, 1.05), CF(0, 0.15, -1.55), c, nil, "head", V(0, 0, 0.4))
	for _, side in { -1, 1 } do
		add(m, "blob", V(1.0, 0.22, 0.6), CF(side * 1.25, -0.35, -0.6), c, nil, if side < 0 then "wingL" else "wingR", V(-side * 0.45, 0, 0))
		add(m, "blob", V(0.8, 0.22, 0.5), CF(side * 1.05, -0.35, 0.95), c)
	end
	eyes(m, 0.27, 0.3, -1.95, 0.3)
	smile(m, -0.02, -2.05, 0.3)
end

function BUILDERS.Parrot(m, c)
	add(m, "blob", V(1.4, 1.8, 1.4), CF(0, 0, 0), c)
	add(m, "blob", V(1.25, 1.15, 1.25), CF(0, 1.1, -0.2), Color3.fromRGB(230, 50, 50))
	add(m, "blob", V(0.45, 0.65, 0.55), CF(0, 0.95, -0.85) * A(0.3, 0, 0), Color3.fromRGB(255, 210, 60))
	wings(m, Color3.fromRGB(50, 110, 230), V(0.35, 1.4, 1.0), 0.72, 0.05, 0.1)
	for i, col in { Color3.fromRGB(230, 50, 50), Color3.fromRGB(50, 110, 230), Color3.fromRGB(255, 210, 60) } do
		add(m, "blob", V(0.3, 0.22, 1.6), CF(-0.3 + i * 0.15, -0.65, 1.0) * A(-0.5, 0, 0), col, nil, "tailUp", V(0, 0, -0.7))
	end
	eyes(m, 0.37, 1.3, -0.62, 0.35)
	add(m, "blob", V(0.2, 0.2, 0.2), CF(-0.25, -0.95, -0.1), Color3.fromRGB(80, 80, 80))
	add(m, "blob", V(0.2, 0.2, 0.2), CF(0.25, -0.95, -0.1), Color3.fromRGB(80, 80, 80))
end

function BUILDERS.Dolphin(m, c)
	add(m, "blob", V(1.35, 1.3, 3.2), CF(0, 0, 0), c)
	add(m, "blob", V(1.05, 0.85, 2.6), CF(0, -0.28, -0.15), WHITE)
	add(m, "blob", V(0.55, 0.45, 1.0), CF(0, -0.15, -1.85), c)
	add(m, "blob", V(0.2, 0.95, 0.75), CF(0, 0.85, 0.3) * A(-0.45, 0, 0), c)
	add(m, "blob", V(1.8, 0.2, 0.65), CF(0, 0.15, 1.8), c, nil, "tailUp", V(0, 0, -0.3))
	for _, side in { -1, 1 } do
		add(m, "blob", V(0.8, 0.15, 0.45), CF(side * 0.75, -0.35, -0.3) * A(0, 0, side * -0.5), c)
	end
	eyes(m, 0.5, 0.25, -1.0, 0.32)
	smile(m, -0.32, -1.95, 0.35)
end

function BUILDERS.Toucan(m, c)
	add(m, "blob", V(1.4, 1.8, 1.4), CF(0, 0, 0), c)
	add(m, "blob", V(1.0, 1.0, 0.6), CF(0, 0.45, -0.55), WHITE)
	add(m, "blob", V(1.15, 1.1, 1.15), CF(0, 1.2, -0.1), c)
	add(m, "blob", V(0.65, 0.65, 1.7), CF(0, 1.1, -1.15) * A(0.12, 0, 0), Color3.fromRGB(255, 140, 30))
	add(m, "blob", V(0.5, 0.25, 1.3), CF(0, 1.38, -1.05), Color3.fromRGB(255, 220, 50))
	add(m, "blob", V(0.32, 0.32, 0.35), CF(0, 1.0, -1.95), BLACK)
	for _, side in { -1, 1 } do
		add(m, "blob", V(0.5, 0.5, 0.2), CF(side * 0.42, 1.35, -0.5), Color3.fromRGB(60, 140, 255))
	end
	eyes(m, 0.42, 1.36, -0.6, 0.3)
	wings(m, c, V(0.35, 1.3, 0.9), 0.72, 0.05, 0.15)
	add(m, "blob", V(0.6, 0.2, 1.0), CF(0, -0.6, 0.9) * A(-0.5, 0, 0), c, nil, "tailUp", V(0, 0, -0.4))
end

function BUILDERS.Monkey(m, c)
	local tan = Color3.fromRGB(230, 190, 140)
	add(m, "blob", V(1.5, 1.6, 1.3), CF(0, -0.1, 0.1), c)
	add(m, "blob", V(1.0, 1.1, 0.5), CF(0, -0.15, -0.45), tan)
	add(m, "blob", V(1.6, 1.5, 1.4), CF(0, 1.3, -0.1), c)
	add(m, "blob", V(1.15, 1.0, 0.55), CF(0, 1.2, -0.68), tan)
	for _, side in { -1, 1 } do
		add(m, "blob", V(0.75, 0.75, 0.3), CF(side * 0.95, 1.5, -0.1), c)
		add(m, "blob", V(0.45, 0.45, 0.32), CF(side * 0.97, 1.5, -0.15), tan)
		add(m, "blob", V(0.4, 1.0, 0.4), CF(side * 0.85, -0.1, -0.2) * A(0.6, 0, side * 0.3), c, nil, if side < 0 then "wingL" else "wingR", V(0, 0.4, 0))
	end
	eyes(m, 0.27, 1.5, -0.82, 0.32)
	smile(m, 1.0, -0.95, 0.35)
	-- banana
	add(m, "blob", V(0.3, 0.3, 1.1), CF(0.55, 0.2, -0.85) * A(0.4, 0.6, 0), Color3.fromRGB(255, 225, 60))
	-- curly tail
	for i = 0, 3 do
		add(m, "blob", V(0.3, 0.3, 0.6), CF(0, -0.4 + i * 0.35, 0.95 + i * 0.1) * A(-0.4 * i, 0, 0), c, nil, "tail", V(0, 0, -0.3))
	end
end

function BUILDERS.Flamingo(m, c)
	add(m, "blob", V(1.4, 1.1, 1.9), CF(0, 0.5, 0.2), c)
	add(m, "blob", V(0.4, 0.9, 0.4), CF(0, 1.2, -0.45), c, nil, "head", V(0, -0.4, 0))
	add(m, "blob", V(0.38, 0.9, 0.38), CF(0, 1.9, -0.3), c, nil, "head", V(0, -1.1, -0.15))
	add(m, "blob", V(0.8, 0.75, 0.85), CF(0, 2.5, -0.5), c, nil, "head", V(0, -1.7, 0.05))
	add(m, "blob", V(0.28, 0.28, 0.75), CF(0, 2.3, -1.0) * A(0.6, 0, 0), WHITE, nil, "head", V(0, -1.5, 0.55))
	add(m, "blob", V(0.2, 0.2, 0.3), CF(0, 2.05, -1.25), BLACK, nil, "head", V(0, -1.25, 0.8))
	for _, side in { -1, 1 } do
		add(m, "blob", V(0.2, 0.2, 0.1), CF(side * 0.25, 2.65, -0.88), BLACK, nil, "head", V(0, -1.85, 0.4))
	end
	wings(m, Color3.fromRGB(240, 90, 150), V(0.3, 0.8, 1.3), 0.72, 0.55, 0.25)
	add(m, "box", V(0.14, 1.6, 0.14), CF(0.2, -0.75, 0.2), Color3.fromRGB(240, 110, 150), nil, "leg", V(0, 0.8, 0))
	add(m, "box", V(0.14, 1.6, 0.14), CF(-0.2, -0.75, 0.2), Color3.fromRGB(240, 110, 150), nil, "legB", V(0, 0.8, 0))
end

function BUILDERS.Jaguar(m, c)
	local light = Color3.fromRGB(250, 220, 150)
	add(m, "blob", V(1.4, 1.3, 2.3), CF(0, 0, 0.3), c)
	add(m, "blob", V(1.35, 1.2, 1.2), CF(0, 0.6, -1.1), c)
	add(m, "blob", V(0.75, 0.55, 0.45), CF(0, 0.38, -1.65), light)
	add(m, "blob", V(0.25, 0.18, 0.12), CF(0, 0.55, -1.88), BLACK)
	for _, side in { -1, 1 } do
		add(m, "blob", V(0.4, 0.5, 0.2), CF(side * 0.45, 1.2, -1.0), c)
		add(m, "blob", V(0.22, 0.3, 0.12), CF(side * 0.45, 1.18, -1.08), PINK)
	end
	for _, p in { V(0.5, 0.35, 0.2), V(-0.45, 0.4, 0.6), V(0.2, 0.62, 0.9), V(-0.3, 0.55, -0.1), V(0.6, 0.0, 0.9), V(-0.62, 0.05, 0.3), V(0.15, 0.65, 0.3) } do
		add(m, "blob", V(0.28, 0.22, 0.28), CF(p), BLACK)
	end
	legs4(m, c, 0.45, -0.4, 0.95, -0.75)
	for i = 0, 2 do
		add(m, "blob", V(0.28, 0.28, 0.7), CF(0, 0.3 + i * 0.3, 1.6 + i * 0.4) * A(0.5, 0, 0), if i == 2 then BLACK else c, nil, "tail", V(0, -0.3 * i, -0.6 - 0.4 * i))
	end
	eyes(m, 0.3, 0.75, -1.62, 0.3, Color3.fromRGB(40, 120, 40))
end

function BUILDERS.Octopus(m, c)
	add(m, "blob", V(1.9, 2.0, 1.9), CF(0, 0.6, 0), c)
	for _, p in { V(0.5, 1.2, -0.6), V(-0.6, 1.0, -0.4), V(0.1, 1.5, 0.3) } do
		add(m, "blob", V(0.35, 0.35, 0.2), CF(p), Color3.fromRGB(220, 140, 240))
	end
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		local cf = CF(0, -0.25, 0) * A(0, a, 0) * CF(0, 0, -0.65) * A(-0.7, 0, 0) * CF(0, -0.55, 0)
		local part = add(m, "blob", V(0.4, 1.4, 0.4), cf, c, nil, "tentacle", V(0, 0.6, 0))
		part:SetAttribute("Phase", k)
	end
	eyes(m, 0.42, 0.55, -0.82, 0.5)
	cheeks(m, 0.7, 0.2, -0.85)
	smile(m, 0.2, -0.93, 0.3)
end

function BUILDERS.GoldenRetriever(m, c)
	local light = Color3.fromRGB(250, 225, 170)
	local dark = Color3.fromRGB(200, 150, 70)
	add(m, "blob", V(1.4, 1.3, 2.2), CF(0, 0, 0.3), c)
	add(m, "blob", V(1.3, 1.2, 1.2), CF(0, 0.7, -0.95), c)
	add(m, "blob", V(0.75, 0.55, 0.7), CF(0, 0.45, -1.55), light)
	add(m, "blob", V(0.3, 0.22, 0.2), CF(0, 0.66, -1.92), BLACK)
	add(m, "blob", V(0.3, 0.12, 0.42), CF(0, 0.15, -1.7) * A(0.4, 0, 0), Color3.fromRGB(255, 110, 140))
	for _, side in { -1, 1 } do
		add(m, "blob", V(0.35, 0.95, 0.6), CF(side * 0.68, 0.45, -0.9), dark, nil, if side < 0 then "earL" else "earR", V(0, 0.4, 0))
	end
	add(m, "cyl", V(0.25, 1.25, 1.25), CF(0, 0.3, -0.55) * A(0, math.pi / 2, 0.4), Color3.fromRGB(220, 40, 50))
	add(m, "blob", V(0.32, 0.32, 0.32), CF(0, 0.0, -0.92), GOLD, M.Neon)
	legs4(m, c, 0.45, -0.35, 0.9, -0.75)
	add(m, "blob", V(0.32, 0.32, 1.2), CF(0, 0.55, 1.55) * A(0.7, 0, 0), c, nil, "tail", V(0, -0.35, -0.5))
	eyes(m, 0.3, 0.88, -1.5, 0.3, Color3.fromRGB(90, 55, 20))
end

function BUILDERS.Shark(m, c)
	add(m, "blob", V(1.45, 1.3, 3.4), CF(0, 0, 0), c)
	add(m, "blob", V(1.1, 0.8, 2.8), CF(0, -0.3, -0.15), WHITE)
	add(m, "blob", V(0.2, 1.25, 0.95), CF(0, 0.95, 0.25) * A(-0.5, 0, 0), c)
	add(m, "blob", V(0.2, 1.3, 0.5), CF(0, 0.5, 1.9) * A(-0.6, 0, 0), c, nil, "tail", V(0, -0.3, -0.2))
	add(m, "blob", V(0.2, 0.8, 0.45), CF(0, -0.2, 1.85) * A(0.6, 0, 0), c, nil, "tail", V(0, 0.2, -0.15))
	for _, side in { -1, 1 } do
		add(m, "blob", V(1.0, 0.15, 0.5), CF(side * 0.8, -0.4, -0.35) * A(0, 0, side * -0.4), c)
	end
	add(m, "blob", V(0.9, 0.3, 0.3), CF(0, -0.35, -1.5), Color3.fromRGB(150, 30, 40))
	for i = -2, 2 do
		local tooth = add(m, "box", V(0.12, 0.16, 0.06), CF(i * 0.16, -0.25, -1.66) * A(0, 0, math.rad(45)), WHITE)
		tooth.Size = V(0.12, 0.12, 0.06)
	end
	eyes(m, 0.52, 0.25, -1.1, 0.3)
end

function BUILDERS.GoldenLion(m, c)
	local mane = Color3.fromRGB(255, 140, 30)
	add(m, "blob", V(1.5, 1.35, 2.3), CF(0, 0, 0.35), c, M.SmoothPlastic)
	local head = CF(0, 0.8, -1.0)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		add(m, "blob", V(0.75, 0.75, 0.5), head * CF(math.cos(a) * 0.82, math.sin(a) * 0.82, 0.2), if k % 2 == 0 then mane else Color3.fromRGB(230, 100, 20))
	end
	add(m, "blob", V(1.25, 1.15, 1.0), head * CF(0, 0, -0.15), c)
	add(m, "blob", V(0.7, 0.5, 0.4), head * CF(0, -0.25, -0.6), Color3.fromRGB(255, 235, 170))
	add(m, "blob", V(0.28, 0.2, 0.12), head * CF(0, -0.08, -0.8), BLACK)
	eyes(m, 0.28, 0.98, -1.55, 0.28)
	-- crown
	add(m, "cyl", V(0.45, 0.9, 0.9), head * CF(0, 0.8, 0) * A(0, 0, math.pi / 2), GOLD, M.Neon)
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2
		add(m, "box", V(0.18, 0.4, 0.18), head * CF(math.cos(a) * 0.38, 1.15, math.sin(a) * 0.38), GOLD, M.Neon)
		add(m, "blob", V(0.14, 0.14, 0.14), head * CF(math.cos(a) * 0.38, 1.4, math.sin(a) * 0.38), Color3.fromRGB(230, 30, 60))
	end
	legs4(m, c, 0.48, -0.25, 0.95, -0.78)
	add(m, "blob", V(0.22, 0.22, 1.2), CF(0, 0.35, 1.7) * A(0.6, 0, 0), c, nil, "tail", V(0, -0.3, -0.5))
	add(m, "blob", V(0.45, 0.45, 0.45), CF(0, 0.75, 2.2), mane, nil, "tail", V(0, -0.7, -1.0))
end

function BUILDERS.MoneyDragon(m, c)
	local belly = Color3.fromRGB(255, 230, 120)
	add(m, "blob", V(1.5, 1.5, 2.2), CF(0, 0, 0.2), c)
	add(m, "blob", V(1.0, 1.1, 0.6), CF(0, -0.05, -0.65), belly)
	add(m, "cyl", V(0.15, 0.6, 0.6), CF(0, 0.05, -0.97) * A(0, math.pi / 2, 0), GOLD, M.Neon)
	add(m, "blob", V(1.2, 1.0, 1.35), CF(0, 1.0, -1.0), c)
	add(m, "blob", V(0.85, 0.6, 0.8), CF(0, 0.8, -1.7), c)
	for _, side in { -1, 1 } do
		add(m, "blob", V(0.12, 0.12, 0.1), CF(side * 0.18, 0.92, -2.08), BLACK)
		add(m, "blob", V(0.2, 0.75, 0.2), CF(side * 0.35, 1.65, -0.75) * A(-0.5, 0, side * -0.3), GOLD, M.Neon)
	end
	wings(m, Color3.fromRGB(30, 160, 80), V(2.0, 0.15, 1.4), 1.45, 0.75, 0.4)
	for i = 0, 3 do
		add(m, "blob", V(0.22, 0.45, 0.35), CF(0, 0.8 - i * 0.05, -0.1 + i * 0.45), GOLD, M.Neon)
	end
	for i = 0, 2 do
		add(m, "blob", V(0.4 - i * 0.08, 0.4 - i * 0.08, 0.8), CF(0, 0.1 + i * 0.2, 1.4 + i * 0.6) * A(0.3, 0, 0), c, nil, "tail", V(0, -0.2 * i, -0.4 - 0.6 * i))
	end
	add(m, "box", V(0.4, 0.4, 0.15), CF(0, 0.75, 3.0) * A(0, 0, math.rad(45)), GOLD, M.Neon, "tail", V(0, -0.65, -1.6))
	eyes(m, 0.32, 1.25, -1.55, 0.32, Color3.fromRGB(200, 30, 30))
end

---------------------------------------------------------------------------
-- public
---------------------------------------------------------------------------
local function newModel(name: string): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = V(0.2, 0.2, 0.2)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root:SetAttribute("Base", CFrame.identity)
	root.Parent = model
	model.PrimaryPart = root
	return model, root
end

function PetModels.build(petId: string): Model
	local def = Config.PetsById[petId]
	local model, root = newModel(petId)
	local builder = def and BUILDERS[petId]
	if builder then
		builder(model, def.color)
	else
		add(model, "blob", V(2, 2, 2), CFrame.identity, if def then def.color else WHITE)
		eyes(model, 0.35, 0.3, -0.85, 0.35)
	end
	local rarity = def and Config.Rarities[def.rarity]
	if rarity and rarity.order >= 4 then
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Color = ColorSequence.new(rarity.color, WHITE)
		sparkle.LightEmission = 1
		sparkle.Size = NumberSequence.new(0.35, 0)
		sparkle.Lifetime = NumberRange.new(0.8)
		sparkle.Rate = if rarity.order >= 5 then 18 else 8
		sparkle.Speed = NumberRange.new(1, 2.5)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Parent = root
	end
	if rarity and rarity.order >= 5 then
		-- legendary aura ring
		local ring = add(model, "cyl", V(0.12, 3.6, 3.6), CF(0, -1.25, 0) * A(0, 0, math.pi / 2), rarity.color, M.Neon, "spin")
		ring.Transparency = 0.45
	end
	return model
end

function PetModels.egg(eggId: string): Model
	local egg = Config.EggsById[eggId]
	local model = newModel(eggId .. "Egg")
	local color = if egg then egg.color else WHITE
	add(model, "blob", V(2.2, 2.8, 2.2), CF(0, 0, 0), color, if eggId == "Golden" then M.Neon else nil)
	local spots = Color3.new(color.R * 0.75, color.G * 0.75, color.B * 0.75)
	for i = 0, 6 do
		local a = i * 1.7
		local y = -0.6 + (i % 3) * 0.6
		add(model, "blob", V(0.5, 0.5, 0.25), CF(math.cos(a) * 1.0, y, math.sin(a) * 1.0) * A(0, -a + math.pi / 2, 0), spots)
	end
	return model
end

-- Place every part relative to rootCF, animating wings/tails/etc. with time t.
function PetModels.pose(model: Model, rootCF: CFrame, t: number, moving: boolean?)
	local walk = if moving then math.sin(t * 14) * 0.5 else 0
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local base = part:GetAttribute("Base")
			if base then
				local anim = part:GetAttribute("Anim")
				local offset = base
				if anim then
					local pivot = part:GetAttribute("Pivot") or Vector3.zero
					local rot = CFrame.identity
					if anim == "wingL" then
						rot = A(0, 0, math.sin(t * 10) * 0.6)
					elseif anim == "wingR" then
						rot = A(0, 0, -math.sin(t * 10) * 0.6)
					elseif anim == "tail" then
						rot = A(0, math.sin(t * 9) * 0.5, 0)
					elseif anim == "tailUp" then
						rot = A(math.sin(t * 6) * 0.35, 0, 0)
					elseif anim == "claw" or anim == "clawTop" then
						rot = A(math.max(0, math.sin(t * 5)) * (if anim == "claw" then -0.4 else 0.6), 0, 0)
					elseif anim == "head" then
						rot = A(math.sin(t * 2) * 0.12, 0, 0)
					elseif anim == "earL" or anim == "earR" then
						rot = A(0, 0, math.sin(t * 7) * 0.25 * (if anim == "earL" then 1 else -1))
					elseif anim == "leg" then
						rot = A(walk, 0, 0)
					elseif anim == "legB" then
						rot = A(-walk, 0, 0)
					elseif anim == "tentacle" then
						rot = A(math.sin(t * 4 + (part:GetAttribute("Phase") or 0)) * 0.35, 0, 0)
					elseif anim == "spin" then
						offset = A(0, 0, math.sin(t * 2) * 0.15) * base
					end
					offset = offset * CF(pivot) * rot * CF(-pivot)
				end
				part.CFrame = rootCF * offset
			end
		end
	end
end

return PetModels
