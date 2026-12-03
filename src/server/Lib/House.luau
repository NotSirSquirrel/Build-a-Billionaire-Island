-- House: the main house on the player's estate, drawn for a level (0-6):
--   1 construction site · 2 beach cabin · 3 family house · 4 modern villa
--   5 billionaire palace · 6 golden palace
-- base = centre of the house lot at ground level, -Z = the front (spawn side).
-- Every house from level 2 is hollow with an open doorway, so you can walk in,
-- and House.draw returns the room's size for the furniture (Furniture.luau).
local Models = require(script.Parent.Models)

local P = Models.prim
local box, blob, cyl, sign, windowStrip, torch = P.box, P.blob, P.cyl, P.sign, P.windowStrip, P.torch

local House = {}

local V = Vector3.new
local CF = CFrame.new
local M = Enum.Material

local WHITE = Color3.fromRGB(255, 255, 255)
local INK = Color3.fromRGB(35, 30, 40)
local GOLD = Color3.fromRGB(255, 200, 40)
local GLASS = Color3.fromRGB(150, 215, 255)
local WARM = Color3.fromRGB(255, 220, 160)
local HEDGE = Color3.fromRGB(45, 140, 60)
local STONE = Color3.fromRGB(215, 210, 200)
local LOG = Color3.fromRGB(150, 100, 60)
local MARBLE = Color3.fromRGB(245, 243, 238)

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
-- walk-in rooms
---------------------------------------------------------------------------
export type Interior = { cf: CFrame, hx: number, hz: number, height: number, doorX: number }

-- A hollow box you can walk into: walls, ceiling, a floor and a ceiling light,
-- with a doorway in the front (-Z) wall. c = centre of the box.
local function shell(m, c: CFrame, size: Vector3, color: Color3, material: Enum.Material, opts): Interior
	opts = opts or {}
	local sx, sy, sz = size.X, size.Y, size.Z
	local t = 1
	local doorX = opts.doorX or 0
	local dw = opts.doorWidth or 4
	local dh = math.min(opts.doorHeight or 6, sy - t)
	local frontColor = opts.frontColor or color
	local frontMat = opts.frontMaterial or material
	local frontExtra = opts.frontExtra
	box(m, V(sx, sy, t), c * CF(0, 0, sz / 2 - t / 2), color, material)
	box(m, V(t, sy, sz - 2 * t), c * CF(-sx / 2 + t / 2, 0, 0), color, material)
	box(m, V(t, sy, sz - 2 * t), c * CF(sx / 2 - t / 2, 0, 0), color, material)
	box(m, V(sx, t, sz), c * CF(0, sy / 2 - t / 2, 0), color, material)
	local fz = -sz / 2 + t / 2
	local left = (doorX - dw / 2) + sx / 2
	local right = sx / 2 - (doorX + dw / 2)
	if left > 0.05 then
		box(m, V(left, sy, t), c * CF(-sx / 2 + left / 2, 0, fz), frontColor, frontMat, frontExtra)
	end
	if right > 0.05 then
		box(m, V(right, sy, t), c * CF(sx / 2 - right / 2, 0, fz), frontColor, frontMat, frontExtra)
	end
	box(m, V(dw, sy - dh, t), c * CF(doorX, -sy / 2 + dh + (sy - dh) / 2, fz), frontColor, frontMat, frontExtra)
	-- doorway trim and the door itself, swung open against the inside wall
	local trim = opts.trimColor or WHITE
	for _, side in { -1, 1 } do
		box(m, V(0.4, dh, 0.5), c * CF(doorX + side * (dw / 2 + 0.2), -sy / 2 + dh / 2, fz - 0.3), trim)
	end
	box(m, V(dw + 1.2, 0.4, 0.5), c * CF(doorX, -sy / 2 + dh + 0.2, fz - 0.3), trim)
	box(m, V(0.3, dh - 0.3, dw - 0.3), c * CF(doorX - dw / 2 + 0.2, -sy / 2 + (dh - 0.3) / 2, fz + t / 2 + dw / 2), opts.doorColor or Color3.fromRGB(150, 95, 55), M.Wood)
	-- floor + ceiling light
	box(m, V(sx - 2 * t, 0.2, sz - 2 * t), c * CF(0, -sy / 2 + 0.1, 0), opts.floorColor or Color3.fromRGB(200, 150, 100), opts.floorMaterial or M.WoodPlanks)
	local lamp = box(m, V(1.6, 0.25, 1.6), c * CF(0, sy / 2 - t - 0.13, 0), WARM, M.Neon)
	local light = Instance.new("PointLight")
	light.Range = math.max(sx, sz)
	light.Brightness = 1.3
	light.Color = WARM
	light.Parent = lamp
	return { cf = c * CF(0, -sy / 2 + 0.2, 0), hx = sx / 2 - t, hz = sz / 2 - t, height = sy - t - 0.2, doorX = doorX }
end

---------------------------------------------------------------------------
-- the house levels
---------------------------------------------------------------------------
local function constructionSite(m, b: CFrame, ownerName: string)
	box(m, V(18, 1, 13), b * CF(0, 0.5, 10), STONE, M.Concrete)
	for i = 0, 3 do
		box(m, V(0.6, 6, 0.6), b * CF(-8.5 + i * 5.66, 4, 4), Color3.fromRGB(190, 150, 100), M.Wood) -- first wall studs
	end
	for i = 0, 4 do
		box(m, V(8, 0.6, 0.8), b * CF(-14, 0.3 + i * 0.6, -4 + (i % 2) * 0.3), Color3.fromRGB(210, 170, 110), M.WoodPlanks)
	end
	-- cement mixer
	cyl(m, 1, 1.2, b * CF(12, 0.5, 6), INK, M.Metal)
	blob(m, V(3, 3.4, 3), b * CF(12, 2.6, 6) * CFrame.Angles(math.rad(30), 0, 0), Color3.fromRGB(255, 160, 30), M.Metal)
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

local function cabin(m, b: CFrame): (number, Interior)
	local c = b * CF(0, 0, 10)
	box(m, V(18, 1, 13), c * CF(0, 0.5, 0), STONE, M.Cobblestone)
	local doorHeight = 5.6
	local interior = shell(m, c * CF(0, 4.5, 0), V(16, 7, 11), LOG, M.WoodPlanks, {
		doorWidth = 4,
		doorHeight = doorHeight,
		doorColor = Color3.fromRGB(40, 110, 170),
		trimColor = Color3.fromRGB(120, 80, 45),
		floorColor = Color3.fromRGB(205, 160, 110),
	})
	-- log ends on the front wall, cut around the doorway
	for i = 0, 6 do
		local y = 1.5 + i
		local logColor = Color3.fromRGB(165, 112, 68)
		if y - 0.475 < 1 + doorHeight then
			for _, x in { -5.2, 5.2 } do
				local log = box(m, V(6.4, 0.95, 0.95), c * CF(x, y, -5.6), logColor, M.Wood)
				log.Shape = Enum.PartType.Cylinder
			end
		else
			local log = box(m, V(16.8, 0.95, 0.95), c * CF(0, y, -5.6), logColor, M.Wood)
			log.Shape = Enum.PartType.Cylinder
		end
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
	-- windows with shutters and flower boxes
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
	box(m, V(18, 0.4, 4), c * CF(0, 0.8, -8), Color3.fromRGB(175, 125, 80), M.WoodPlanks)
	for x = -8.5, 8.5, 1.5 do
		if math.abs(x) > 2 then
			box(m, V(0.3, 1.8, 0.3), c * CF(x, 2, -9.8), WHITE)
		end
	end
	box(m, V(6.6, 0.3, 0.3), c * CF(-5.6, 2.9, -9.8), WHITE)
	box(m, V(6.6, 0.3, 0.3), c * CF(5.6, 2.9, -9.8), WHITE)
	box(m, V(4, 0.4, 1.2), c * CF(0, 0.3, -10.6), Color3.fromRGB(175, 125, 80), M.WoodPlanks)
	torch(m, c * CF(-9.5, 0, -10.5))
	torch(m, c * CF(9.5, 0, -10.5))
	return 17, interior
end

local function familyHouse(m, b: CFrame): (number, Interior)
	local c = b * CF(0, 0, 10)
	local wall = Color3.fromRGB(250, 250, 248)
	local upper = Color3.fromRGB(200, 225, 240)
	local trim = Color3.fromRGB(60, 70, 90)
	box(m, V(24, 1, 15), c * CF(0, 0.5, 0), STONE, M.Concrete)
	local interior = shell(m, c * CF(0, 5, 0), V(22, 8, 13), wall, M.SmoothPlastic, {
		doorWidth = 4,
		doorHeight = 6.4,
		doorColor = Color3.fromRGB(200, 120, 60),
		trimColor = trim,
		floorColor = Color3.fromRGB(215, 175, 125),
	})
	box(m, V(23, 0.8, 14), c * CF(0, 9.4, 0), trim)
	box(m, V(18, 7, 11), c * CF(-2, 13.3, 0.5), upper, M.WoodPlanks)
	box(m, V(19, 0.8, 12), c * CF(-2, 17.2, 0.5), trim)
	-- ground floor glass + door canopy
	windowStrip(m, c * CF(-6.5, 5, -6.6), 7, 4.2)
	windowStrip(m, c * CF(6.5, 5, -6.6), 7, 4.2)
	box(m, V(6, 0.4, 3), c * CF(0, 7.9, -8), trim)
	for _, x in { -1.6, 1.6 } do
		box(m, V(0.6, 0.4, 0.6), c * CF(x, 7.5, -9), WARM, M.Neon)
	end
	-- balcony on the upper floor
	windowStrip(m, c * CF(-2, 13.5, -5.1), 14, 4.2)
	box(m, V(16, 0.4, 3), c * CF(-2, 9.9, -6.5), trim)
	box(m, V(16, 2, 0.2), c * CF(-2, 11, -7.9), GLASS, M.Glass, { Transparency = 0.45 })
	box(m, V(22, 0.2, 0.2), c * CF(0, 8.9, -6.6), WARM, M.Neon)
	-- steps
	box(m, V(6, 0.5, 2), c * CF(0, 0.25, -8.5), STONE, M.Concrete)
	return 19, interior
end

local function villa(m, b: CFrame): (number, Interior)
	local c = b * CF(-1, 0, 10)
	local wood = Color3.fromRGB(170, 115, 70)
	local dark = Color3.fromRGB(45, 45, 55)
	box(m, V(34, 1, 18), c * CF(0, 0.5, 0), STONE, M.Concrete)
	-- ground floor: a see-through glass room with thin black mullions
	local doorX = -11
	local interior = shell(m, c * CF(0, 5, 1), V(30, 8, 14), WHITE, M.SmoothPlastic, {
		doorX = doorX,
		doorWidth = 4,
		doorHeight = 6.6,
		frontColor = GLASS,
		frontMaterial = M.Glass,
		frontExtra = { Transparency = 0.35, Reflectance = 0.25 },
		trimColor = dark,
		doorColor = dark,
		floorColor = Color3.fromRGB(235, 230, 220),
		floorMaterial = M.Marble,
	})
	for x = -14, 14, 3.5 do
		if math.abs(x - doorX) > 2.6 then
			box(m, V(0.3, 7.6, 0.4), c * CF(x, 5, -6.2), dark, M.Metal)
		end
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
	-- entrance step
	box(m, V(6, 0.6, 3), c * CF(doorX, 0.3, -8), STONE, M.Concrete)
	return 22, interior
end

local function palace(m, b: CFrame, golden: boolean): (number, Interior)
	local c = b * CF(0, 0, 11)
	local trimMat = if golden then M.Foil else M.Metal
	local column = if golden then GOLD else MARBLE
	-- grand stairs
	for i = 0, 3 do
		box(m, V(16 - i, 0.6, 2), c * CF(0, 0.3 + i * 0.6, -12 + i * 1.5), MARBLE, M.Marble)
	end
	box(m, V(32, 2.4, 18), c * CF(0, 1.2, 0), MARBLE, M.Marble)
	-- main block: a tall walk-in hall
	local interior = shell(m, c * CF(0, 9.4, 1), V(28, 14, 15), MARBLE, M.Marble, {
		doorWidth = 5,
		doorHeight = 7,
		trimColor = GOLD,
		doorColor = Color3.fromRGB(120, 70, 30),
		floorColor = Color3.fromRGB(245, 240, 230),
		floorMaterial = M.Marble,
	})
	box(m, V(29, 1, 16), c * CF(0, 16.9, 1), GOLD, trimMat)
	for row = 0, 1 do
		for col = -2, 2 do
			if not (row == 0 and col == 0) then
				local wcf = c * CF(col * 5.2, 6 + row * 6, -6.6)
				box(m, V(2.6, 4, 0.3), wcf, GLASS, M.Glass, { Reflectance = 0.3, CanCollide = false })
				box(m, V(3.2, 0.4, 0.4), wcf * CF(0, 2.2, 0), GOLD, trimMat)
				blob(m, V(2.6, 1.6, 0.35), wcf * CF(0, 2, 0), GLASS, M.Glass)
			end
		end
	end
	-- portico: columns + pediment
	for i = -3, 3 do
		if i ~= 0 then
			cyl(m, 11.6, 1.6, c * CF(i * 2.4, 8.2, -9), column, if golden then M.Foil else M.Marble)
			box(m, V(2, 0.6, 2), c * CF(i * 2.4, 14.2, -9), GOLD, trimMat)
		end
	end
	box(m, V(18, 1, 4), c * CF(0, 14.8, -8.5), MARBLE, M.Marble)
	for _, side in { -1, 1 } do
		box(m, V(10.4, 0.8, 4.2), c * CF(side * 4.4, 16.6, -8.5) * CFrame.Angles(0, 0, side * math.rad(-20)), GOLD, trimMat)
	end
	-- red carpet up the stairs
	box(m, V(3, 0.1, 6), c * CF(0, 2.45, -9), Color3.fromRGB(190, 20, 40), M.Fabric)
	-- dome
	cyl(m, 4, 13, c * CF(0, 19.4, 1), MARBLE, M.Marble)
	local dome = blob(m, V(13, 11, 13), c * CF(0, 21.4, 1), GOLD, if golden then M.Neon else M.Metal)
	cyl(m, 3, 0.6, c * CF(0, 28, 1), GOLD, M.Metal)
	blob(m, V(1.4, 1.4, 1.4), c * CF(0, 29.8, 1), GOLD, M.Neon)
	-- side towers with mini domes and flags
	for _, side in { -1, 1 } do
		local t = c * CF(side * 17, 0, 2)
		box(m, V(7, 20, 9), t * CF(0, 12.4, 0), MARBLE, M.Marble)
		box(m, V(7.6, 0.8, 9.6), t * CF(0, 22.6, 0), GOLD, trimMat)
		blob(m, V(6, 5, 6), t * CF(0, 24.5, 0), GOLD, if golden then M.Neon else M.Metal)
		for row = 0, 2 do
			box(m, V(2, 3, 0.3), t * CF(0, 7 + row * 5, -4.6), GLASS, M.Glass, { Reflectance = 0.3 })
		end
		cyl(m, 6, 0.3, t * CF(0, 30, 0), INK, M.Metal)
		box(m, V(0.2, 2, 3.5), t * CF(0, 32, -1.8), if side < 0 then Color3.fromRGB(230, 40, 60) else GOLD, M.Fabric)
		if golden then
			fireworks(box(m, V(1, 1, 1), t * CF(0, 34, 0), INK, M.SmoothPlastic, { Transparency = 1, CanCollide = false }), if side < 0 then Color3.fromRGB(255, 80, 120) else GOLD)
		end
	end
	if golden then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = GOLD
		sparkles.Parent = dome
		-- gold lions guarding the stairs
		for _, side in { -1, 1 } do
			local l = c * CF(side * 9.5, 2.4, -10)
			box(m, V(2.4, 1.4, 2.4), l * CF(0, 0.7, 0), MARBLE, M.Marble)
			box(m, V(1.6, 1.6, 2.6), l * CF(0, 2.2, 0.2), GOLD, M.Foil)
			blob(m, V(2, 2, 1.6), l * CF(0, 3.4, -1), GOLD, M.Foil)
		end
	end
	return if golden then 36 else 32, interior
end

---------------------------------------------------------------------------
-- entry point
---------------------------------------------------------------------------
-- Draws the main house at `level` into model `m`.
-- Returns the tallest point (for labels) and the walk-in room (nil before level 2).
function House.draw(m: Model, b: CFrame, level: number, ownerName: string): (number, Interior?)
	-- stepping-stone path to the front door
	for i = 0, 8 do
		box(m, V(3.6, 0.35, 1.6), b * CF(0, 0.2, -23 + i * 2.4), STONE, M.Slate)
	end

	if level <= 0 then
		box(m, V(0.4, 6, 0.4), b * CF(-6, 3, -20), Color3.fromRGB(140, 100, 60))
		sign(m, V(9, 3.4, 0.3), b * CF(-6, 5.4, -20.3), "🏠 YOUR DREAM HOUSE\nbuild it here!", Color3.fromRGB(255, 200, 40), INK)
		return 8, nil
	end

	-- mailbox with the owner's name
	cyl(m, 3, 0.4, b * CF(-4, 1.5, -22.5), INK, M.Metal)
	box(m, V(1.4, 1.2, 2), b * CF(-4, 3.4, -22.5), Color3.fromRGB(40, 110, 200))
	box(m, V(0.2, 0.8, 0.2), b * CF(-3.2, 4.2, -22), Color3.fromRGB(230, 40, 40))

	if level == 1 then
		constructionSite(m, b, ownerName)
		return 8, nil
	elseif level == 2 then
		return cabin(m, b)
	elseif level == 3 then
		return familyHouse(m, b)
	elseif level == 4 then
		return villa(m, b)
	end
	return palace(m, b, level >= 6)
end

-- shared props for Estate.luau / Furniture.luau
House.prim = {
	car = car,
	flowers = flowers,
	lantern = lantern,
	fence = fence,
	lounger = lounger,
	topiary = topiary,
	fireworks = fireworks,
}

return House
