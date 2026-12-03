-- House: the player's dream house, drawn for a given stage (0-12).
-- base = centre of the 50x48 lot at ground level, -Z = the street side.
-- Stages are cumulative; the main building is replaced at stages 4, 7 and 10:
--   1 construction site · 2-3 beach cabin · 4-6 family house · 7-9 modern villa · 10-12 palace
local Models = require(script.Parent.Models)
local Build = require(script.Parent.Build)

local P = Models.prim
local box, blob, cyl, sign, windowStrip, door, torch = P.box, P.blob, P.cyl, P.sign, P.windowStrip, P.door, P.torch

local House = {}

local V = Vector3.new
local CF = CFrame.new
local M = Enum.Material

local WHITE = Color3.fromRGB(255, 255, 255)
local INK = Color3.fromRGB(35, 30, 40)
local GOLD = Color3.fromRGB(255, 200, 40)
local GLASS = Color3.fromRGB(150, 215, 255)
local WARM = Color3.fromRGB(255, 220, 160)
local LAWN = Color3.fromRGB(110, 210, 95)
local HEDGE = Color3.fromRGB(45, 140, 60)
local STONE = Color3.fromRGB(215, 210, 200)
local LOG = Color3.fromRGB(150, 100, 60)
local MARBLE = Color3.fromRGB(245, 243, 238)

House.LOT_WIDTH = 50
House.LOT_DEPTH = 48

---------------------------------------------------------------------------
-- small props
---------------------------------------------------------------------------
local function car(m, cf: CFrame, color: Color3)
	box(m, V(3.8, 1.3, 7.4), cf * CF(0, 1.25, 0), color, M.SmoothPlastic, { Reflectance = 0.15 })
	box(m, V(3.4, 1.2, 3.6), cf * CF(0, 2.45, 0.6), Color3.fromRGB(40, 50, 70), M.Glass, { Reflectance = 0.3 })
	box(m, V(3.6, 0.3, 1.2), cf * CF(0, 1.95, 3.5), color) -- spoiler
	for _, x in { -1.95, 1.95 } do
		for _, z in { -2.4, 2.4 } do
			local wheel = box(m, V(0.7, 1.5, 1.5), cf * CF(x, 0.75, z), INK)
			wheel.Shape = Enum.PartType.Cylinder
			local rim = box(m, V(0.75, 0.8, 0.8), cf * CF(x, 0.75, z), Color3.fromRGB(200, 200, 210), M.Metal)
			rim.Shape = Enum.PartType.Cylinder
		end
	end
	for _, x in { -1.3, 1.3 } do
		box(m, V(0.9, 0.4, 0.2), cf * CF(x, 1.5, -3.75), Color3.fromRGB(255, 255, 220), M.Neon)
		box(m, V(0.9, 0.3, 0.2), cf * CF(x, 1.5, 3.75), Color3.fromRGB(255, 40, 40), M.Neon)
	end
end

local function flowers(m, cf: CFrame, length: number)
	box(m, V(2, 0.6, length), cf * CF(0, 0.3, 0), Color3.fromRGB(110, 75, 45), M.Ground)
	local colors = { Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 220, 60), Color3.fromRGB(180, 100, 255), WHITE, Color3.fromRGB(255, 140, 60) }
	local count = math.floor(length / 1.4)
	for i = 0, count - 1 do
		local z = -length / 2 + 0.7 + i * 1.4
		box(m, V(0.2, 0.9, 0.2), cf * CF((i % 2) * 0.6 - 0.3, 0.9, z), Color3.fromRGB(60, 160, 60))
		blob(m, V(0.8, 0.6, 0.8), cf * CF((i % 2) * 0.6 - 0.3, 1.4, z), colors[i % #colors + 1])
	end
end

local function lantern(m, cf: CFrame)
	cyl(m, 3.2, 0.3, cf * CF(0, 1.6, 0), INK, M.Metal)
	local lamp = box(m, V(0.8, 0.9, 0.8), cf * CF(0, 3.5, 0), WARM, M.Neon)
	box(m, V(1, 0.2, 1), cf * CF(0, 4.05, 0), INK, M.Metal)
	local light = Instance.new("PointLight")
	light.Color = WARM
	light.Range = 10
	light.Brightness = 1.2
	light.Parent = lamp
end

local function fence(m, b: CFrame, fromX: number, toX: number, z: number)
	for x = fromX, toX, 1.2 do
		box(m, V(0.5, 2.4, 0.25), b * CF(x, 1.2, z), WHITE)
		box(m, V(0.36, 0.36, 0.26), b * CF(x, 2.45, z) * CFrame.Angles(0, 0, math.rad(45)), WHITE)
	end
	box(m, V(toX - fromX + 0.6, 0.3, 0.2), b * CF((fromX + toX) / 2, 0.8, z + 0.2), WHITE)
	box(m, V(toX - fromX + 0.6, 0.3, 0.2), b * CF((fromX + toX) / 2, 1.8, z + 0.2), WHITE)
end

local function lounger(m, cf: CFrame)
	box(m, V(1.8, 0.4, 4), cf * CF(0, 0.9, 0), WHITE)
	box(m, V(1.8, 0.4, 1.8), cf * CF(0, 1.5, 1.8) * CFrame.Angles(math.rad(-40), 0, 0), WHITE)
	box(m, V(1.6, 0.15, 3.6), cf * CF(0, 1.15, -0.1), Color3.fromRGB(60, 170, 230), M.Fabric)
end

local function topiary(m, cf: CFrame)
	cyl(m, 1.6, 1.6, cf * CF(0, 0.8, 0), Color3.fromRGB(200, 110, 60))
	blob(m, V(2.4, 2.4, 2.4), cf * CF(0, 2.6, 0), HEDGE, M.Grass)
	blob(m, V(1.6, 1.6, 1.6), cf * CF(0, 4.2, 0), HEDGE, M.Grass)
end

local function fireworks(parent: BasePart, color: Color3)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color, WHITE)
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new(0.8, 0)
	emitter.Lifetime = NumberRange.new(1.2, 1.8)
	emitter.Speed = NumberRange.new(30, 40)
	emitter.SpreadAngle = Vector2.new(12, 12)
	emitter.Acceleration = V(0, -25, 0)
	emitter.Rate = 12
	emitter.Parent = parent
end

---------------------------------------------------------------------------
-- yard pieces
---------------------------------------------------------------------------
local function constructionSite(m, b: CFrame, ownerName: string)
	box(m, V(18, 1, 13), b * CF(0, 0.5, 10), STONE, M.Concrete)
	for i = 0, 3 do
		box(m, V(0.6, 6, 0.6), b * CF(-8.5 + i * 5.66, 4, 4), Color3.fromRGB(190, 150, 100), M.Wood) -- first wall studs
	end
	for i = 0, 4 do
		box(m, V(8, 0.6, 0.8), b * CF(-14, 0.3 + i * 0.6, -4 + (i % 2) * 0.3), Color3.fromRGB(210, 170, 110), M.WoodPlanks)
	end
	-- wheelbarrow
	box(m, V(2, 1, 3), b * CF(12, 1.4, -4) * CFrame.Angles(math.rad(-8), 0, 0), Color3.fromRGB(230, 70, 50), M.Metal)
	local wheel = box(m, V(0.4, 1, 1), b * CF(12, 0.5, -6), INK)
	wheel.Shape = Enum.PartType.Cylinder
	for _, x in { -6, 6 } do
		blob(m, V(1, 2, 1), b * CF(x, 1, -6), Color3.fromRGB(255, 130, 20))
	end
	box(m, V(0.4, 6, 0.4), b * CF(-8, 3, -20), Color3.fromRGB(140, 100, 60))
	sign(m, V(8, 3.4, 0.3), b * CF(-8, 5.4, -20.3), "SOLD!\nFuture home of " .. ownerName, Color3.fromRGB(230, 50, 60), WHITE)
end

local function garden(m, b: CFrame)
	fence(m, b, -24, -3.4, -23.6)
	fence(m, b, 3.4, 9.6, -23.6) -- stops at the driveway
	flowers(m, b * CF(-6.5, 0, -13), 18)
	flowers(m, b * CF(6.5, 0, -13), 18)
	for _, z in { -21, -6.5 } do
		lantern(m, b * CF(-4.2, 0, z))
		lantern(m, b * CF(4.2, 0, z))
	end
	Build.palmTree(m, b * CF(-22, 0, -2), 16)
	Build.palmTree(m, b * CF(-22, 0, 20), 18)
	Build.palmTree(m, b * CF(23, 0, 21), 17)
	-- bench
	box(m, V(4, 0.4, 1.4), b * CF(-18, 1.4, -22), Color3.fromRGB(160, 110, 70), M.WoodPlanks)
	box(m, V(4, 1.4, 0.3), b * CF(-18, 2.2, -21.4), Color3.fromRGB(160, 110, 70), M.WoodPlanks)
	for _, x in { -19.6, -16.4 } do
		box(m, V(0.3, 1.2, 1.2), b * CF(x, 0.6, -22), INK, M.Metal)
	end
end

local function driveway(m, b: CFrame, toZ: number)
	local length = toZ + 24
	box(m, V(10, 0.3, length), b * CF(16, 0.15, -24 + length / 2), Color3.fromRGB(80, 80, 88), M.Asphalt)
	for i = 0, math.floor(length / 4) - 1 do
		box(m, V(0.3, 0.32, 2), b * CF(16, 0.16, -22 + i * 4), Color3.fromRGB(240, 240, 240), M.SmoothPlastic)
	end
end

local function pool(m, b: CFrame, infinity: boolean)
	local cf = b * CF(-15, 0, -11)
	box(m, V(14, 0.6, 10), cf * CF(0, 0.3, 0), Color3.fromRGB(240, 240, 235), M.Marble)
	local water = box(m, V(12, 0.65, 8), cf * CF(0, 0.33, 0), Color3.fromRGB(40, 200, 255), M.Glass, { Transparency = 0.15, Reflectance = 0.2 })
	if infinity then
		water.Color = Color3.fromRGB(70, 230, 255)
		box(m, V(12.2, 0.2, 8.2), cf * CF(0, 0.05, 0), Color3.fromRGB(60, 220, 255), M.Neon)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(80, 220, 255)
		light.Range = 14
		light.Parent = water
	end
	lounger(m, cf * CF(-4, 0, -7.5))
	lounger(m, cf * CF(0, 0, -7.5))
	Build.umbrella(m, cf * CF(4.5, 0, -7.5), Color3.fromRGB(255, 90, 90))
	-- diving board
	box(m, V(1.6, 0.3, 4), cf * CF(5, 1.4, 4.5) * CFrame.Angles(math.rad(-5), 0, 0), WHITE)
	box(m, V(1.6, 1.2, 0.8), cf * CF(5, 0.6, 6.2), STONE, M.Concrete)
end

local function luxuryGardens(m, b: CFrame)
	for _, x in { -24.3, 24.3 } do
		box(m, V(1.4, 2.6, 46), b * CF(x, 1.3, 0), HEDGE, M.Grass)
	end
	for _, x in { -10, 10 } do
		topiary(m, b * CF(x * 0.9, 0, -21))
	end
	topiary(m, b * CF(-6, 0, -3))
	topiary(m, b * CF(6, 0, -3))
end

local function fountain(m, b: CFrame, golden: boolean)
	local cf = b * CF(0, 0, -14)
	local rim = if golden then GOLD else MARBLE
	cyl(m, 1.4, 9, cf * CF(0, 0.7, 0), rim, if golden then M.Metal else M.Marble)
	cyl(m, 0.3, 8, cf * CF(0, 1.3, 0), Color3.fromRGB(70, 200, 255), M.Glass, { Transparency = 0.2 })
	cyl(m, 3, 1.4, cf * CF(0, 2.6, 0), rim, M.Marble)
	if not golden then
		cyl(m, 0.5, 4, cf * CF(0, 4.2, 0), rim, M.Marble)
		local spout = box(m, V(0.5, 0.5, 0.5), cf * CF(0, 4.6, 0), WHITE, M.SmoothPlastic, { Transparency = 1, CanCollide = false })
		local water = Instance.new("ParticleEmitter")
		water.Color = ColorSequence.new(Color3.fromRGB(190, 235, 255))
		water.Speed = NumberRange.new(8, 10)
		water.SpreadAngle = Vector2.new(20, 20)
		water.Acceleration = V(0, -25, 0)
		water.Lifetime = NumberRange.new(0.7)
		water.Rate = 40
		water.Size = NumberSequence.new(0.4, 0.15)
		water.Parent = spout
	end
end

local function goldStatue(m, b: CFrame)
	-- a solid-gold blocky figure waving on a marble pedestal (in the fountain)
	local cf = b * CF(0, 4.1, -14) * CFrame.Angles(0, math.pi, 0)
	local metal = M.Foil
	box(m, V(3, 1, 3), cf * CF(0, 0, 0), MARBLE, M.Marble)
	box(m, V(0.9, 3, 0.9), cf * CF(-0.5, 2, 0), GOLD, metal)
	box(m, V(0.9, 3, 0.9), cf * CF(0.5, 2, 0), GOLD, metal)
	box(m, V(2, 2.6, 1), cf * CF(0, 4.8, 0), GOLD, metal)
	box(m, V(0.8, 2.6, 0.8), cf * CF(1.5, 4.8, 0), GOLD, metal)
	box(m, V(0.8, 2.6, 0.8), cf * CF(-1.7, 6.4, 0) * CFrame.Angles(0, 0, math.rad(-150)), GOLD, metal)
	local head = box(m, V(1.6, 1.6, 1.6), cf * CF(0, 7, 0), GOLD, metal)
	local sparkle = Instance.new("Sparkles")
	sparkle.SparkleColor = GOLD
	sparkle.Parent = head
end

---------------------------------------------------------------------------
-- main buildings
---------------------------------------------------------------------------
local function cabin(m, b: CFrame)
	local c = b * CF(0, 0, 10)
	box(m, V(18, 1, 13), c * CF(0, 0.5, 0), STONE, M.Cobblestone)
	box(m, V(16, 7, 11), c * CF(0, 4.5, 0), LOG, M.WoodPlanks)
	-- log ends on the front wall
	for i = 0, 6 do
		local log = box(m, V(16.8, 0.95, 0.95), c * CF(0, 1.5 + i, -5.5), Color3.fromRGB(165, 112, 68), M.Wood)
		log.Shape = Enum.PartType.Cylinder
	end
	-- pitched roof + gable fill
	for _, side in { -1, 1 } do
		box(m, V(19, 0.8, 7.8), c * CF(0, 9.9, side * 3) * CFrame.Angles(side * math.rad(-32), 0, 0), Color3.fromRGB(180, 60, 50), M.Slate)
	end
	box(m, V(15.8, 2.6, 0.6), c * CF(0, 9.2, -5.2), LOG, M.WoodPlanks)
	-- chimney with smoke
	local chimney = box(m, V(2, 6, 2), c * CF(5, 10, 2), Color3.fromRGB(150, 150, 155), M.Cobblestone)
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(230, 230, 230)
	smoke.Opacity = 0.15
	smoke.RiseVelocity = 4
	smoke.Size = 2
	smoke.Parent = chimney
	-- door, windows with shutters and flower boxes
	door(m, c * CF(0, 1, -6.1), Color3.fromRGB(40, 110, 170))
	for _, x in { -5, 5 } do
		windowStrip(m, c * CF(x, 5, -6.1), 3, 2.6)
		box(m, V(1, 2.8, 0.2), c * CF(x - 2.1, 5, -6.15), Color3.fromRGB(40, 110, 170))
		box(m, V(1, 2.8, 0.2), c * CF(x + 2.1, 5, -6.15), Color3.fromRGB(40, 110, 170))
		box(m, V(3.4, 0.6, 0.8), c * CF(x, 3.4, -6.4), Color3.fromRGB(120, 80, 45))
		for i = 0, 3 do
			blob(m, V(0.6, 0.6, 0.6), c * CF(x - 1.2 + i * 0.8, 3.9, -6.4), Color3.fromHSV(i / 4, 0.7, 1))
		end
	end
	-- porch with railing and steps
	box(m, V(18, 0.6, 4), c * CF(0, 1.1, -8), Color3.fromRGB(175, 125, 80), M.WoodPlanks)
	for x = -8.5, 8.5, 1.5 do
		if math.abs(x) > 2 then
			box(m, V(0.3, 1.8, 0.3), c * CF(x, 2.3, -9.8), WHITE)
		end
	end
	box(m, V(6.6, 0.3, 0.3), c * CF(-5.6, 3.2, -9.8), WHITE)
	box(m, V(6.6, 0.3, 0.3), c * CF(5.6, 3.2, -9.8), WHITE)
	box(m, V(4, 0.4, 1.2), c * CF(0, 0.5, -10.6), Color3.fromRGB(175, 125, 80), M.WoodPlanks)
	torch(m, c * CF(-9.5, 0, -10.5))
	torch(m, c * CF(9.5, 0, -10.5))
	return 17
end

local function familyHouse(m, b: CFrame)
	local c = b * CF(0, 0, 10)
	local wall = Color3.fromRGB(250, 250, 248)
	local upper = Color3.fromRGB(200, 225, 240)
	local trim = Color3.fromRGB(60, 70, 90)
	box(m, V(24, 1, 15), c * CF(0, 0.5, 0), STONE, M.Concrete)
	box(m, V(22, 8, 13), c * CF(0, 5, 0), wall)
	box(m, V(23, 0.8, 14), c * CF(0, 9.4, 0), trim)
	box(m, V(18, 7, 11), c * CF(-2, 13.3, 0.5), upper, M.WoodPlanks)
	box(m, V(19, 0.8, 12), c * CF(-2, 17.2, 0.5), trim)
	-- ground floor glass + door with canopy
	windowStrip(m, c * CF(-6.5, 5, -6.6), 7, 4.2)
	windowStrip(m, c * CF(6.5, 5, -6.6), 7, 4.2)
	door(m, c * CF(0, 1, -6.6), Color3.fromRGB(200, 120, 60))
	box(m, V(6, 0.4, 3), c * CF(0, 7.6, -8), trim)
	for _, x in { -1.6, 1.6 } do
		box(m, V(0.6, 0.4, 0.6), c * CF(x, 7.2, -9), WARM, M.Neon)
	end
	-- balcony on the upper floor
	windowStrip(m, c * CF(-2, 13.5, -5.1), 14, 4.2)
	box(m, V(16, 0.4, 3), c * CF(-2, 9.9, -6.5), trim)
	box(m, V(16, 2, 0.2), c * CF(-2, 11, -7.9), GLASS, M.Glass, { Transparency = 0.45 })
	-- warm under-roof lighting
	box(m, V(22, 0.2, 0.2), c * CF(0, 8.9, -6.6), WARM, M.Neon)
	-- steps
	box(m, V(6, 0.5, 2), c * CF(0, 0.25, -8.5), STONE, M.Concrete)
	return 19
end

local function garage(m, b: CFrame)
	local c = b * CF(16.5, 0, 9)
	box(m, V(11, 7, 12), c * CF(0, 4, 0), Color3.fromRGB(250, 250, 248))
	box(m, V(12, 0.8, 13), c * CF(0, 7.8, 0), Color3.fromRGB(60, 70, 90))
	for i = 0, 4 do
		box(m, V(8, 1, 0.3), c * CF(0, 1.2 + i * 1.05, -6.1), Color3.fromRGB(210, 210, 215), M.Metal)
	end
	box(m, V(8, 0.3, 0.3), c * CF(0, 6.6, -6.2), Color3.fromRGB(255, 220, 160), M.Neon)
end

local function villa(m, b: CFrame)
	local c = b * CF(-1, 0, 10)
	local wood = Color3.fromRGB(170, 115, 70)
	local dark = Color3.fromRGB(45, 45, 55)
	box(m, V(34, 1, 18), c * CF(0, 0.5, 0), STONE, M.Concrete)
	-- ground floor: glass box with thin black mullions
	box(m, V(30, 8, 14), c * CF(0, 5, 1), WHITE)
	box(m, V(28, 6.6, 0.3), c * CF(0, 5, -6.1), GLASS, M.Glass, { Transparency = 0.1, Reflectance = 0.35 })
	for x = -14, 14, 3.5 do
		box(m, V(0.3, 6.8, 0.4), c * CF(x, 5, -6.2), dark, M.Metal)
	end
	box(m, V(31, 0.8, 15), c * CF(0, 9.4, 1), dark)
	box(m, V(30, 0.25, 0.25), c * CF(0, 8.9, -6.5), WARM, M.Neon)
	-- cantilevered wood-clad upper floor
	box(m, V(24, 7, 13), c * CF(3, 13.3, -1.5), wood, M.WoodPlanks)
	for y = 10.5, 16, 1.1 do
		box(m, V(24.2, 0.15, 13.2), c * CF(3, y, -1.5), Color3.fromRGB(140, 90, 55), M.Wood)
	end
	box(m, V(16, 4.6, 0.3), c * CF(5, 13.4, -8.1), GLASS, M.Glass, { Transparency = 0.1, Reflectance = 0.35 })
	box(m, V(25, 0.8, 14), c * CF(3, 17.2, -1.5), dark)
	box(m, V(24, 0.25, 0.25), c * CF(3, 9.9, -8.1), WARM, M.Neon)
	-- roof terrace
	box(m, V(24, 1.6, 0.2), c * CF(3, 18.4, -8.4), GLASS, M.Glass, { Transparency = 0.45 })
	for _, x in { -6, 12 } do
		cyl(m, 1.4, 1.8, c * CF(x, 18.3, -5), dark)
		blob(m, V(2.4, 2.8, 2.4), c * CF(x, 20, -5), HEDGE, M.Grass)
	end
	lounger(m, c * CF(2, 17.6, -4))
	lounger(m, c * CF(5, 17.6, -4))
	-- entrance
	box(m, V(3, 7, 0.4), c * CF(-11, 4.5, -6.4), dark, M.Wood)
	box(m, V(6, 0.6, 3), c * CF(-11, 0.3, -8), STONE, M.Concrete)
	return 22
end

local function palace(m, b: CFrame)
	local c = b * CF(0, 0, 11)
	-- grand stairs
	for i = 0, 3 do
		box(m, V(16 - i, 0.6, 2), c * CF(0, 0.3 + i * 0.6, -12 + i * 1.5), MARBLE, M.Marble)
	end
	box(m, V(32, 2.4, 18), c * CF(0, 1.2, 0), MARBLE, M.Marble)
	-- main block
	box(m, V(28, 14, 15), c * CF(0, 9.4, 1), MARBLE, M.Marble)
	box(m, V(29, 1, 16), c * CF(0, 16.9, 1), GOLD, M.Metal)
	for row = 0, 1 do
		for col = -2, 2 do
			if not (row == 0 and col == 0) then
				local wcf = c * CF(col * 5.2, 6 + row * 6, -6.6)
				box(m, V(2.6, 4, 0.3), wcf, GLASS, M.Glass, { Reflectance = 0.3 })
				box(m, V(3.2, 0.4, 0.4), wcf * CF(0, 2.2, 0), GOLD, M.Metal)
				blob(m, V(2.6, 1.6, 0.35), wcf * CF(0, 2, 0), GLASS, M.Glass)
			end
		end
	end
	-- portico: columns + pediment
	for i = -3, 3 do
		if i ~= 0 then
			cyl(m, 11.6, 1.6, c * CF(i * 2.4, 8.2, -9), MARBLE, M.Marble)
			box(m, V(2, 0.6, 2), c * CF(i * 2.4, 14.2, -9), GOLD, M.Metal)
		end
	end
	box(m, V(18, 1, 4), c * CF(0, 14.8, -8.5), MARBLE, M.Marble)
	for _, side in { -1, 1 } do
		box(m, V(10.4, 0.8, 4.2), c * CF(side * 4.4, 16.6, -8.5) * CFrame.Angles(0, 0, side * math.rad(-20)), GOLD, M.Metal)
	end
	box(m, V(5, 7, 0.4), c * CF(0, 5.9, -6.7), Color3.fromRGB(120, 70, 30), M.Wood)
	box(m, V(5.4, 0.5, 0.5), c * CF(0, 9.5, -6.8), GOLD, M.Metal)
	-- red carpet
	box(m, V(3, 0.1, 10), c * CF(0, 2.45, -6), Color3.fromRGB(190, 20, 40), M.Fabric)
	-- golden dome
	cyl(m, 4, 13, c * CF(0, 19.4, 1), MARBLE, M.Marble)
	blob(m, V(13, 11, 13), c * CF(0, 21.4, 1), GOLD, M.Metal)
	cyl(m, 3, 0.6, c * CF(0, 28, 1), GOLD, M.Metal)
	blob(m, V(1.4, 1.4, 1.4), c * CF(0, 29.8, 1), GOLD, M.Neon)
	-- side towers with mini domes and flags
	for _, side in { -1, 1 } do
		local t = c * CF(side * 17, 0, 2)
		box(m, V(7, 20, 9), t * CF(0, 12.4, 0), MARBLE, M.Marble)
		box(m, V(7.6, 0.8, 9.6), t * CF(0, 22.6, 0), GOLD, M.Metal)
		blob(m, V(6, 5, 6), t * CF(0, 24.5, 0), GOLD, M.Metal)
		for row = 0, 2 do
			box(m, V(2, 3, 0.3), t * CF(0, 7 + row * 5, -4.6), GLASS, M.Glass, { Reflectance = 0.3 })
		end
		cyl(m, 6, 0.3, t * CF(0, 30, 0), INK, M.Metal)
		box(m, V(0.2, 2, 3.5), t * CF(0, 32, -1.8), if side < 0 then Color3.fromRGB(230, 40, 60) else GOLD, M.Fabric)
	end
	return 32
end

local function helipad(m, b: CFrame)
	local c = b * CF(18, 0, -4) -- on the lawn beside the driveway end, raised on a tower
	cyl(m, 9, 3, c * CF(0, 4.5, 0), STONE, M.Concrete)
	cyl(m, 0.8, 11, c * CF(0, 9.4, 0), Color3.fromRGB(60, 60, 66), M.Concrete)
	box(m, V(0.8, 0.82, 5), c * CF(-1.4, 9.42, 0), WHITE)
	box(m, V(0.8, 0.82, 5), c * CF(1.4, 9.42, 0), WHITE)
	box(m, V(2.8, 0.82, 0.8), c * CF(0, 9.42, 0), WHITE)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		blob(m, V(0.5, 0.5, 0.5), c * CF(math.cos(a) * 5, 9.9, math.sin(a) * 5), Color3.fromRGB(80, 255, 120), M.Neon)
	end
	-- helicopter
	local h = c * CF(0, 9.8, 0) * CFrame.Angles(0, math.rad(30), 0)
	local paint = Color3.fromRGB(25, 25, 35)
	for _, x in { -1.3, 1.3 } do
		box(m, V(0.25, 0.25, 6), h * CF(x, 0.2, 0), Color3.fromRGB(180, 180, 190), M.Metal)
	end
	blob(m, V(3.4, 3.2, 6), h * CF(0, 2.2, 0), paint)
	blob(m, V(3, 2.2, 2.6), h * CF(0, 2.6, -2), Color3.fromRGB(80, 160, 220), M.Glass)
	box(m, V(0.7, 0.7, 6), h * CF(0, 2.6, 5.5), paint)
	box(m, V(0.2, 2.4, 0.4), h * CF(0.45, 3, 8.2), GOLD, M.Metal)
	box(m, V(0.4, 1.2, 1.4), h * CF(0, 3.4, 8.2), paint)
	box(m, V(0.6, 0.8, 0.6), h * CF(0, 4.1, 0), Color3.fromRGB(80, 80, 90), M.Metal)
	box(m, V(14, 0.15, 0.6), h * CF(0, 4.55, 0), INK, M.Metal)
	box(m, V(0.6, 0.15, 14), h * CF(0, 4.55, 0), INK, M.Metal)
	box(m, V(3.42, 0.4, 2), h * CF(0, 2.2, 1), GOLD, M.Metal)
end

---------------------------------------------------------------------------
-- entry point
---------------------------------------------------------------------------
-- Draws the house for `stage` into model `m`. Returns the tallest point (for labels).
function House.draw(m: Model, b: CFrame, stage: number, ownerName: string): number
	-- lawn for the whole lot
	box(m, V(50, 0.3, 48), b * CF(0, 0.15, 0), LAWN, M.Grass)
	-- stepping-stone path to the front door
	for i = 0, 8 do
		box(m, V(3.6, 0.35, 1.6), b * CF(0, 0.2, -23 + i * 2.4), STONE, M.Slate)
	end

	if stage <= 0 then
		box(m, V(0.4, 6, 0.4), b * CF(-6, 3, -20), Color3.fromRGB(140, 100, 60))
		sign(m, V(9, 3.4, 0.3), b * CF(-6, 5.4, -20.3), "🏠 YOUR DREAM HOUSE\nbuild it here!", Color3.fromRGB(255, 200, 40), INK)
		return 8
	end

	-- mailbox with the owner's name
	cyl(m, 3, 0.4, b * CF(-4, 1.5, -22.5), INK, M.Metal)
	box(m, V(1.4, 1.2, 2), b * CF(-4, 3.4, -22.5), Color3.fromRGB(40, 110, 200))
	box(m, V(0.2, 0.8, 0.2), b * CF(-3.2, 4.2, -22), Color3.fromRGB(230, 40, 40))

	local height = 8
	if stage == 1 then
		constructionSite(m, b, ownerName)
	elseif stage <= 3 then
		height = cabin(m, b)
	elseif stage <= 6 then
		height = familyHouse(m, b)
	elseif stage <= 9 then
		height = villa(m, b)
	else
		height = palace(m, b)
	end

	if stage >= 3 then
		garden(m, b)
	end
	if stage >= 5 then
		driveway(m, b, if stage <= 6 then 3 else -6)
		if stage <= 6 then
			garage(m, b)
		end
		if stage < 9 then
			car(m, b * CF(16, 0, -14), Color3.fromRGB(220, 30, 40))
		end
	end
	if stage >= 6 then
		pool(m, b, stage >= 8)
	end
	if stage >= 8 then
		luxuryGardens(m, b)
		fountain(m, b, stage >= 12)
	end
	if stage >= 9 then
		car(m, b * CF(13.5, 0, -12), Color3.fromRGB(220, 30, 40))
		car(m, b * CF(18.5, 0, -12), Color3.fromRGB(255, 200, 30))
		car(m, b * CF(16, 0, -20.5), Color3.fromRGB(30, 30, 40))
	end
	if stage >= 11 then
		helipad(m, b)
	end
	if stage >= 12 then
		goldStatue(m, b)
		for _, x in { -20, 20 } do
			fireworks(box(m, V(1, 1, 1), b * CF(x, 1, 18), INK, M.SmoothPlastic, { Transparency = 1, CanCollide = false }), if x < 0 then Color3.fromRGB(255, 80, 120) else GOLD)
		end
	end
	return height
end

return House
