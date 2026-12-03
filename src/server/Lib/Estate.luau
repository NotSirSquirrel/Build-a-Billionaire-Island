-- Estate: models for everything you can build around your estate.
-- Each generator gets (model, c, items) where c is the lot's centre on the
-- ground with -Z facing the avenue, and items is the set of things you own
-- (so pieces can react to each other, e.g. the statue sits on the fountain).
-- Estate.SIZE gives each lot's footprint (W along X, D along Z) and the
-- scaffold height used while it is being built.
local Build = require(script.Parent.Build)
local Models = require(script.Parent.Models)
local House = require(script.Parent.House)

local P = Models.prim
local box, blob, cyl, sign, windowStrip, torch = P.box, P.blob, P.cyl, P.sign, P.windowStrip, P.torch
local H = House.prim
local car, flowers, lantern, fence, lounger, topiary, fireworks = H.car, H.flowers, H.lantern, H.fence, H.lounger, H.topiary, H.fireworks

local Estate = {}

local V = Vector3.new
local CF = CFrame.new
local M = Enum.Material
local A = CFrame.Angles

local WHITE = Color3.fromRGB(255, 255, 255)
local INK = Color3.fromRGB(35, 30, 40)
local GOLD = Color3.fromRGB(255, 200, 40)
local GLASS = Color3.fromRGB(150, 215, 255)
local WARM = Color3.fromRGB(255, 220, 160)
local HEDGE = Color3.fromRGB(45, 140, 60)
local STONE = Color3.fromRGB(215, 210, 200)
local MARBLE = Color3.fromRGB(245, 243, 238)
local WOOD = Color3.fromRGB(175, 125, 80)
local DARK_WOOD = Color3.fromRGB(110, 72, 42)
local WATER = Color3.fromRGB(40, 200, 255)

Estate.SIZE = {
	Garden = V(48, 6, 22),
	FirePit = V(12, 5, 12),
	BBQ = V(12, 7, 10),
	Treehouse = V(14, 22, 14),
	Pool = V(16, 4, 22),
	Garage = V(14, 9, 16),
	Basketball = V(18, 10, 26),
	GuestHouse = V(18, 14, 14),
	Fountain = V(14, 8, 14),
	Tennis = V(18, 6, 34),
	Gym = V(12, 9, 14),
	Greenhouse = V(12, 10, 16),
	Boathouse = V(14, 9, 20),
	HedgeMaze = V(26, 5, 26),
	MiniGolf = V(16, 8, 22),
	Cinema = V(14, 13, 16),
	CarCollection = V(16, 5, 26),
	Helipad = V(12, 14, 12),
	WaterSlide = V(8, 16, 8),
	Observatory = V(14, 22, 14),
	Statue = V(6, 12, 6),
}

-- items drawn on top of another item's lot (their sign goes beside it instead)
Estate.SHARES_LOT = { Statue = true }

local function pointLight(part: BasePart, range: number, color: Color3?, brightness: number?)
	local l = Instance.new("PointLight")
	l.Color = color or WARM
	l.Range = range
	l.Brightness = brightness or 1
	l.Parent = part
end

local function stringLights(m, from: Vector3, to: Vector3, c: CFrame, count: number)
	for i = 0, count do
		local t = i / count
		local p = from:Lerp(to, t) - V(0, math.sin(t * math.pi) * 0.8, 0)
		blob(m, V(0.4, 0.5, 0.4), c * CF(p), Color3.fromHSV(i / count, 0.5, 1), M.Neon).CanCollide = false
	end
end

local ITEMS = {}

---------------------------------------------------------------------------
function ITEMS.Garden(m, c: CFrame)
	local b = c * CF(0, 0, 12) -- the house lot's base
	fence(m, b, -24, -3.4, -23.6)
	fence(m, b, 3.4, 24, -23.6)
	flowers(m, b * CF(-6.5, 0, -13), 18)
	flowers(m, b * CF(6.5, 0, -13), 18)
	for _, z in { -21, -6.5 } do
		lantern(m, b * CF(-4.2, 0, z))
		lantern(m, b * CF(4.2, 0, z))
	end
	for _, x in { -16, 16 } do
		topiary(m, b * CF(x, 0, -16))
	end
	Build.palmTree(m, b * CF(-22, 0, -2), 16)
	Build.palmTree(m, b * CF(-22, 0, 20), 18)
	Build.palmTree(m, b * CF(23, 0, 21), 17)
	Build.palmTree(m, b * CF(22, 0, -4), 15)
	-- bench
	box(m, V(4, 0.4, 1.4), b * CF(-18, 1.4, -21), Color3.fromRGB(160, 110, 70), M.WoodPlanks)
	box(m, V(4, 1.4, 0.3), b * CF(-18, 2.2, -20.4), Color3.fromRGB(160, 110, 70), M.WoodPlanks)
	for _, x in { -19.6, -16.4 } do
		box(m, V(0.3, 1.2, 1.2), b * CF(x, 0.6, -21), INK, M.Metal)
	end
end

---------------------------------------------------------------------------
function ITEMS.FirePit(m, c: CFrame)
	box(m, V(11, 0.2, 11), c * CF(0, 0.1, 0), Color3.fromRGB(235, 215, 165), M.Sand)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		blob(m, V(1.2, 0.9, 1.2), c * CF(math.cos(a) * 2, 0.45, math.sin(a) * 2), Color3.fromRGB(120, 120, 125), M.Slate)
	end
	for i = 0, 2 do
		local log = box(m, V(0.6, 0.6, 2.4), c * CF(0, 0.4, 0) * A(0, i * math.pi / 3, 0), Color3.fromRGB(110, 70, 40), M.Wood)
		log.CanCollide = false
	end
	local flame = blob(m, V(1.6, 2, 1.6), c * CF(0, 1.3, 0), Color3.fromRGB(255, 140, 30), M.Neon)
	flame.CanCollide = false
	local fire = Instance.new("Fire")
	fire.Size = 5
	fire.Heat = 9
	fire.Parent = flame
	pointLight(flame, 18, Color3.fromRGB(255, 170, 80), 2)
	-- log benches
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2 + math.pi / 2
		local bench = c * CF(math.cos(a) * 4.4, 0, math.sin(a) * 4.4) * A(0, -a, 0)
		local log = box(m, V(4, 1.2, 1.2), bench * CF(0, 0.6, 0) * A(0, math.pi / 2, 0), Color3.fromRGB(140, 95, 55), M.Wood)
		log.Shape = Enum.PartType.Cylinder
	end
	-- marshmallow sticks
	for _, a in { 0.4, 2.5 } do
		box(m, V(0.12, 0.12, 3), c * CF(math.cos(a) * 2.4, 1.4, math.sin(a) * 2.4) * A(0, -a + math.pi / 2, 0) * A(math.rad(20), 0, 0), DARK_WOOD).CanCollide = false
	end
end

---------------------------------------------------------------------------
function ITEMS.BBQ(m, c: CFrame)
	box(m, V(12, 0.3, 10), c * CF(0, 0.15, 0), Color3.fromRGB(200, 120, 90), M.Brick)
	-- grill
	local g = c * CF(-3.5, 0, 1)
	for _, x in { -1, 1 } do
		box(m, V(0.3, 2.6, 0.3), g * CF(x, 1.3, 0), INK, M.Metal)
	end
	box(m, V(2.8, 1, 1.6), g * CF(0, 2.8, 0), INK, M.Metal)
	blob(m, V(2.8, 1.2, 1.6), g * CF(0, 3.3, 0.6) * A(math.rad(-60), 0, 0), Color3.fromRGB(200, 40, 40), M.Metal)
	for i = 0, 2 do
		box(m, V(0.5, 0.25, 0.9), g * CF(-0.8 + i * 0.8, 3.4, -0.2), Color3.fromRGB(150, 60, 40))
	end
	local coals = box(m, V(2.4, 0.1, 1.2), g * CF(0, 3.31, 0), Color3.fromRGB(255, 100, 20), M.Neon)
	local smoke = Instance.new("Smoke")
	smoke.Opacity = 0.12
	smoke.RiseVelocity = 3
	smoke.Size = 1.5
	smoke.Color = Color3.fromRGB(220, 220, 220)
	smoke.Parent = coals
	-- picnic table
	local t = c * CF(2.5, 0, 0)
	box(m, V(3.2, 0.3, 6), t * CF(0, 2.5, 0), WOOD, M.WoodPlanks)
	for _, x in { -2.3, 2.3 } do
		box(m, V(1, 0.25, 6), t * CF(x, 1.5, 0), WOOD, M.WoodPlanks)
	end
	for _, z in { -2.4, 2.4 } do
		box(m, V(5.6, 0.3, 0.3), t * CF(0, 1, z), DARK_WOOD, M.Wood)
		box(m, V(0.3, 2.4, 0.3), t * CF(0, 1.3, z), DARK_WOOD, M.Wood)
	end
	box(m, V(3.4, 0.05, 2), t * CF(0, 2.68, 0), Color3.fromRGB(220, 50, 50), M.Fabric)
	for i = 0, 2 do
		cyl(m, 0.1, 0.9, t * CF(0, 2.75, -1.6 + i * 1.6), WHITE)
		box(m, V(0.6, 0.25, 0.3), t * CF(0, 2.9, -1.6 + i * 1.6), Color3.fromRGB(150, 70, 40))
	end
	-- posts with string lights
	local corners = { V(-5.6, 0, -4.6), V(5.6, 0, -4.6), V(5.6, 0, 4.6), V(-5.6, 0, 4.6) }
	for _, p in corners do
		box(m, V(0.4, 6, 0.4), c * CF(p.X, 3, p.Z), DARK_WOOD, M.Wood)
	end
	for i = 1, 4 do
		local a, b = corners[i], corners[i % 4 + 1]
		stringLights(m, a + V(0, 5.8, 0), b + V(0, 5.8, 0), c, 7)
	end
end

---------------------------------------------------------------------------
function ITEMS.Treehouse(m, c: CFrame)
	local bark = Color3.fromRGB(120, 80, 50)
	local trunk = cyl(m, 15, 3.6, c * CF(0, 7.5, 0), bark, M.Wood)
	trunk.Name = "Trunk"
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2
		box(m, V(1.2, 1.2, 5), c * CF(math.cos(a) * 2, 0.5, math.sin(a) * 2) * A(0, -a + math.pi / 2, 0) * A(math.rad(-20), 0, 0), bark, M.Wood)
	end
	-- leaves
	for i, p in { V(0, 19, 0), V(-4, 17, 2), V(4, 17.5, -1), V(1, 17, 4.5), V(-1, 18, -4) } do
		blob(m, V(9, 6, 9) - V(i, 0, i) * 0.3, c * CF(p), Color3.fromRGB(60, 170, 70), M.Grass)
	end
	-- platform + hut
	box(m, V(10, 0.6, 10), c * CF(0, 11, 0), WOOD, M.WoodPlanks)
	for _, x in { -4.7, 4.7 } do
		for _, z in { -4.7, 4.7 } do
			box(m, V(0.4, 1.6, 0.4), c * CF(x, 12.1, z), DARK_WOOD, M.Wood)
		end
	end
	local hut = c * CF(1.5, 11.3, 1.5)
	box(m, V(5, 4, 5), hut * CF(0, 2, 0), Color3.fromRGB(200, 150, 95), M.WoodPlanks)
	box(m, V(2, 3, 0.3), hut * CF(0, 1.5, -2.55), INK)
	box(m, V(1.6, 1.4, 0.3), hut * CF(1.5, 2.6, -2.55), GLASS, M.Glass)
	for _, side in { -1, 1 } do
		box(m, V(6, 0.4, 3.6), hut * CF(0, 4.9, side * 1.5) * A(side * math.rad(-35), 0, 0), Color3.fromRGB(200, 60, 50), M.Slate)
	end
	-- ladder
	for _, x in { -0.8, 0.8 } do
		box(m, V(0.3, 11, 0.3), c * CF(x, 5.5, -2.2) * A(math.rad(-8), 0, 0), DARK_WOOD, M.Wood)
	end
	for y = 1, 10, 1.2 do
		box(m, V(1.9, 0.25, 0.25), c * CF(0, y, -2.2 - (y - 5.5) * 0.14), DARK_WOOD, M.Wood)
	end
	-- rope swing
	box(m, V(0.6, 0.6, 7), c * CF(-1, 13.5, -5), bark, M.Wood)
	for _, x in { -1.6, -0.4 } do
		box(m, V(0.1, 7, 0.1), c * CF(x, 10, -7.8), Color3.fromRGB(220, 200, 150), M.Fabric).CanCollide = false
	end
	box(m, V(1.8, 0.25, 0.7), c * CF(-1, 6.5, -7.8), WOOD, M.WoodPlanks)
	-- flag
	box(m, V(0.2, 4, 0.2), c * CF(3.5, 17.5, 3.5), INK)
	box(m, V(0.1, 1.4, 2), c * CF(3.5, 18.8, 2.5), Color3.fromRGB(255, 80, 80), M.Fabric)
end

---------------------------------------------------------------------------
local function poolBase(m, c: CFrame, width: number, length: number)
	box(m, V(width + 4, 0.6, length + 4), c * CF(0, 0.3, 0), MARBLE, M.Marble)
	local water = box(m, V(width, 0.65, length), c * CF(0, 0.33, 0), WATER, M.Glass, { Transparency = 0.15, Reflectance = 0.2, CanCollide = false })
	box(m, V(width, 0.1, length), c * CF(0, 0.05, 0), Color3.fromRGB(30, 160, 230), M.Neon)
	pointLight(water, 16, Color3.fromRGB(80, 220, 255))
	return water
end

function ITEMS.Pool(m, c: CFrame)
	poolBase(m, c, 10, 16)
	-- lane lines
	for _, x in { -2.5, 2.5 } do
		box(m, V(0.3, 0.66, 15), c * CF(x, 0.34, 0), Color3.fromRGB(20, 120, 200), M.SmoothPlastic, { CanCollide = false })
	end
	-- loungers and umbrellas along both sides
	for _, side in { -1, 1 } do
		for i, z in { -5, 0, 5 } do
			lounger(m, c * CF(side * 9, 0, z) * A(0, side * math.pi / 2, 0))
			if i == 2 then
				Build.umbrella(m, c * CF(side * 9, 0, z + 2.6), if side < 0 then Color3.fromRGB(255, 90, 90) else Color3.fromRGB(255, 200, 40))
			end
		end
	end
	-- diving board at the front end, ladder rails at the back
	box(m, V(1.6, 0.3, 4.4), c * CF(0, 1.4, -8.6) * A(math.rad(5), 0, 0), WHITE)
	box(m, V(1.6, 1.2, 0.8), c * CF(0, 0.6, -10.4), STONE, M.Concrete)
	for _, x in { -3.6, 3.6 } do
		for _, dx in { -0.5, 0.5 } do
			box(m, V(0.15, 2, 0.15), c * CF(x + dx, 1.6, 7.8), Color3.fromRGB(220, 220, 230), M.Metal)
		end
	end
	-- inflatable flamingo
	blob(m, V(2.4, 0.8, 1.6), c * CF(2, 0.8, 3), Color3.fromRGB(255, 120, 170)).CanCollide = false
	box(m, V(0.4, 2, 0.4), c * CF(2.8, 1.7, 3), Color3.fromRGB(255, 120, 170)).CanCollide = false
	blob(m, V(0.8, 0.7, 1.2), c * CF(2.8, 2.8, 2.7), Color3.fromRGB(255, 120, 170)).CanCollide = false
end

---------------------------------------------------------------------------
function ITEMS.Garage(m, c: CFrame)
	local wall = Color3.fromRGB(250, 250, 248)
	local trim = Color3.fromRGB(60, 70, 90)
	box(m, V(14, 7, 12), c * CF(0, 3.5, 2), wall)
	box(m, V(15, 0.8, 13), c * CF(0, 7.3, 2), trim)
	for _, x in { -3.4, 3.4 } do
		for i = 0, 4 do
			box(m, V(5.6, 1, 0.3), c * CF(x, 0.8 + i * 1.05, -4.1), Color3.fromRGB(210, 210, 215), M.Metal)
		end
		box(m, V(5.6, 0.3, 0.3), c * CF(x, 6.2, -4.2), WARM, M.Neon)
	end
	box(m, V(0.6, 7, 0.4), c * CF(0, 3.5, -4.2), trim)
	-- driveway out to the avenue
	local length = 28
	box(m, V(10, 0.3, length), c * CF(0, 0.15, -4 - length / 2), Color3.fromRGB(80, 80, 88), M.Asphalt)
	for i = 0, length // 4 - 1 do
		box(m, V(0.3, 0.32, 2), c * CF(0, 0.16, -6 - i * 4), WHITE)
	end
	car(m, c * CF(-2.6, 0, -9), Color3.fromRGB(220, 30, 40))
	lantern(m, c * CF(-6.4, 0, -5))
	lantern(m, c * CF(6.4, 0, -5))
	sign(m, V(4, 1.2, 0.3), c * CF(0, 8.3, -4.4), "GARAGE", trim, WHITE)
end

---------------------------------------------------------------------------
function ITEMS.Basketball(m, c: CFrame)
	local court = c * CF(-2, 0, 0)
	box(m, V(12, 0.3, 24), court * CF(0, 0.15, 0), Color3.fromRGB(210, 110, 50), M.Concrete)
	box(m, V(10, 0.32, 22), court * CF(0, 0.16, 0), Color3.fromRGB(230, 140, 70), M.Concrete)
	box(m, V(10, 0.34, 0.25), court * CF(0, 0.17, 0), WHITE)
	cyl(m, 0.34, 4, court * CF(0, 0.17, 0), WHITE)
	cyl(m, 0.35, 3.5, court * CF(0, 0.175, 0), Color3.fromRGB(230, 140, 70))
	for _, side in { -1, 1 } do
		box(m, V(4, 0.34, 5), court * CF(0, 0.17, side * 8.5), Color3.fromRGB(60, 100, 200))
		-- hoop
		local h = court * CF(0, 0, side * 11.6)
		box(m, V(0.5, 7, 0.5), h * CF(0, 3.5, side * 0.6), INK, M.Metal)
		box(m, V(3, 2, 0.2), h * CF(0, 7.4, 0), WHITE, M.SmoothPlastic, { Transparency = 0.2 })
		box(m, V(1.2, 0.9, 0.22), h * CF(0, 7, 0), Color3.fromRGB(230, 60, 40))
		local rim = cyl(m, 0.12, 1.6, h * CF(0, 6.4, -side * 0.9), Color3.fromRGB(255, 100, 30), M.Metal)
		rim.CanCollide = false
		for i = 0, 3 do
			box(m, V(0.06, 1, 0.06), h * CF(math.cos(i * 1.57) * 0.6, 5.9, -side * 0.9 + math.sin(i * 1.57) * 0.6), WHITE).CanCollide = false
		end
	end
	blob(m, V(1, 1, 1), court * CF(2, 0.8, 3), Color3.fromRGB(240, 120, 40))
	-- bleachers
	for row = 0, 2 do
		box(m, V(2, 0.4, 18), c * CF(6 + row * 1.6, 0.8 + row * 1.1, 0), Color3.fromRGB(60, 100, 200), M.Metal)
		box(m, V(0.3, 0.8 + row * 1.1, 18), c * CF(6 + row * 1.6, (0.8 + row * 1.1) / 2, 0), INK, M.Metal, { Transparency = 0.3 })
	end
end

---------------------------------------------------------------------------
function ITEMS.GuestHouse(m, c: CFrame)
	local wall = Color3.fromRGB(255, 230, 200)
	local roof = Color3.fromRGB(60, 130, 170)
	box(m, V(16, 0.8, 12), c * CF(0, 0.4, 1), STONE, M.Cobblestone)
	box(m, V(14, 8, 10), c * CF(0, 4.8, 2), wall)
	for _, side in { -1, 1 } do
		box(m, V(15.6, 0.7, 6.6), c * CF(0, 10.4, 2 + side * 2.6) * A(side * math.rad(-35), 0, 0), roof, M.Slate)
	end
	box(m, V(13.8, 2.6, 0.5), c * CF(0, 9.8, -2.8), wall)
	box(m, V(3, 3.2, 0.3), c * CF(0, 2.4, -3.1), Color3.fromRGB(200, 90, 90))
	blob(m, V(0.35, 0.35, 0.35), c * CF(1, 2.4, -3.3), GOLD)
	for _, x in { -4.5, 4.5 } do
		windowStrip(m, c * CF(x, 4.6, -3.1), 3, 2.6)
		box(m, V(3.4, 0.5, 0.8), c * CF(x, 3.1, -3.4), Color3.fromRGB(120, 80, 45))
		for i = 0, 3 do
			blob(m, V(0.6, 0.6, 0.6), c * CF(x - 1.2 + i * 0.8, 3.55, -3.4), Color3.fromHSV(0.9 - i * 0.1, 0.6, 1))
		end
	end
	windowStrip(m, c * CF(0, 9.4, -3.1), 2, 1.6)
	local chimney = box(m, V(1.6, 4, 1.6), c * CF(4.5, 12, 4), Color3.fromRGB(180, 90, 70), M.Brick)
	local smoke = Instance.new("Smoke")
	smoke.Opacity = 0.12
	smoke.RiseVelocity = 3
	smoke.Size = 1.5
	smoke.Color = Color3.fromRGB(230, 230, 230)
	smoke.Parent = chimney
	-- porch with two chairs and a welcome mat
	box(m, V(8, 0.3, 3), c * CF(0, 0.95, -4.5), WOOD, M.WoodPlanks)
	box(m, V(2.4, 0.05, 1.4), c * CF(0, 1.12, -4), Color3.fromRGB(200, 60, 60), M.Fabric)
	for _, x in { -3, 3 } do
		local chair = c * CF(x, 1.1, -4.8)
		box(m, V(1.4, 0.3, 1.4), chair * CF(0, 0.9, 0), WHITE)
		box(m, V(1.4, 1.4, 0.25), chair * CF(0, 1.6, 0.6), WHITE)
		for _, dx in { -0.55, 0.55 } do
			box(m, V(0.2, 0.9, 1.2), chair * CF(dx, 0.45, 0), WHITE)
		end
	end
	fence(m, c, -8, -2.4, -7)
	fence(m, c, 2.4, 8, -7)
	sign(m, V(4.4, 1.1, 0.2), c * CF(0, 7.8, -3.1), "GUESTS", roof, WHITE)
end

---------------------------------------------------------------------------
function ITEMS.Fountain(m, c: CFrame, items)
	local golden = items.Statue == true
	local rim = if golden then GOLD else MARBLE
	local rimMat = if golden then M.Foil else M.Marble
	cyl(m, 1.4, 12, c * CF(0, 0.7, 0), rim, rimMat)
	cyl(m, 0.3, 10.8, c * CF(0, 1.3, 0), WATER, M.Glass, { Transparency = 0.2, CanCollide = false })
	cyl(m, 3, 1.6, c * CF(0, 2.6, 0), rim, rimMat)
	cyl(m, 0.6, 5, c * CF(0, 4.2, 0), rim, rimMat)
	cyl(m, 0.25, 4.2, c * CF(0, 4.5, 0), WATER, M.Glass, { Transparency = 0.2, CanCollide = false })
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		blob(m, V(0.6, 0.6, 0.6), c * CF(math.cos(a) * 5.7, 1.5, math.sin(a) * 5.7), Color3.fromRGB(80, 220, 255), M.Neon).CanCollide = false
	end
	if not golden then
		cyl(m, 2, 0.8, c * CF(0, 5.6, 0), rim, rimMat)
		local spout = box(m, V(0.5, 0.5, 0.5), c * CF(0, 6.8, 0), WHITE, M.SmoothPlastic, { Transparency = 1, CanCollide = false })
		local water = Instance.new("ParticleEmitter")
		water.Color = ColorSequence.new(Color3.fromRGB(190, 235, 255))
		water.Speed = NumberRange.new(9, 12)
		water.SpreadAngle = Vector2.new(25, 25)
		water.Acceleration = V(0, -25, 0)
		water.Lifetime = NumberRange.new(0.9)
		water.Rate = 50
		water.Size = NumberSequence.new(0.4, 0.15)
		water.Parent = spout
	end
	for _, x in { -8, 8 } do
		for _, z in { -8, 8 } do
			lantern(m, c * CF(x, 0, z))
		end
	end
end

-- a solid-gold blocky figure waving on top of the fountain
function ITEMS.Statue(m, c: CFrame)
	local cf = c * CF(0, 4.6, 0)
	local metal = M.Foil
	box(m, V(3, 1, 3), cf * CF(0, 0.5, 0), MARBLE, M.Marble)
	box(m, V(0.9, 3, 0.9), cf * CF(-0.5, 2.5, 0), GOLD, metal)
	box(m, V(0.9, 3, 0.9), cf * CF(0.5, 2.5, 0), GOLD, metal)
	box(m, V(2, 2.6, 1), cf * CF(0, 5.3, 0), GOLD, metal)
	box(m, V(0.8, 2.6, 0.8), cf * CF(1.5, 5.3, 0), GOLD, metal)
	box(m, V(0.8, 2.6, 0.8), cf * CF(-1.7, 6.9, 0) * A(0, 0, math.rad(-150)), GOLD, metal)
	local head = box(m, V(1.6, 1.6, 1.6), cf * CF(0, 7.5, 0), GOLD, metal)
	box(m, V(1.8, 0.5, 1.8), cf * CF(0, 8.5, 0), Color3.fromRGB(30, 30, 30))
	box(m, V(1.2, 1, 1.2), cf * CF(0, 9.1, 0), Color3.fromRGB(30, 30, 30)) -- top hat
	local sparkle = Instance.new("Sparkles")
	sparkle.SparkleColor = GOLD
	sparkle.Parent = head
	pointLight(head, 16, GOLD, 1.5)
	for _, x in { -10, 10 } do
		fireworks(box(m, V(1, 1, 1), c * CF(x, 1, 6), INK, M.SmoothPlastic, { Transparency = 1, CanCollide = false }), if x < 0 then Color3.fromRGB(255, 80, 120) else GOLD)
	end
end

---------------------------------------------------------------------------
function ITEMS.Tennis(m, c: CFrame)
	box(m, V(18, 0.3, 34), c * CF(0, 0.15, 0), Color3.fromRGB(60, 140, 80), M.Concrete)
	box(m, V(11, 0.32, 24), c * CF(0, 0.16, 0), Color3.fromRGB(50, 110, 190), M.Concrete)
	local function line(size: Vector3, pos: Vector3)
		box(m, size, c * CF(pos), WHITE)
	end
	for _, x in { -5.5, -4.2, 4.2, 5.5 } do
		line(V(0.2, 0.34, 24), V(x, 0.17, 0))
	end
	for _, z in { -12, 12 } do
		line(V(11, 0.34, 0.2), V(0, 0.17, z))
	end
	for _, z in { -6.5, 6.5 } do
		line(V(8.4, 0.34, 0.2), V(0, 0.17, z))
	end
	line(V(0.2, 0.34, 13), V(0, 0.17, 0))
	-- net
	for _, x in { -6.4, 6.4 } do
		box(m, V(0.3, 3.4, 0.3), c * CF(x, 1.7, 0), INK, M.Metal)
	end
	box(m, V(12.8, 2.4, 0.1), c * CF(0, 1.6, 0), INK, M.Fabric, { Transparency = 0.4 })
	box(m, V(12.8, 0.3, 0.15), c * CF(0, 2.9, 0), WHITE)
	-- umpire chair
	local u = c * CF(7.8, 0, 0)
	for _, z in { -0.8, 0.8 } do
		box(m, V(0.3, 5, 0.3), u * CF(0, 2.5, z), WHITE)
	end
	box(m, V(1.6, 0.3, 1.8), u * CF(0, 5, 0), WHITE)
	box(m, V(0.3, 1.6, 1.8), u * CF(0.7, 5.9, 0), WHITE)
	-- tennis balls + low fence ends
	for i = 0, 2 do
		blob(m, V(0.5, 0.5, 0.5), c * CF(-3 + i * 2.5, 0.45, 9 - i), Color3.fromRGB(220, 255, 50))
	end
	for _, z in { -16.6, 16.6 } do
		box(m, V(17.6, 4, 0.2), c * CF(0, 2, z), Color3.fromRGB(40, 90, 50), M.Fabric, { Transparency = 0.3 })
		for x = -8.7, 8.7, 4.35 do
			box(m, V(0.3, 4.2, 0.3), c * CF(x, 2.1, z), INK, M.Metal)
		end
	end
end

---------------------------------------------------------------------------
function ITEMS.Gym(m, c: CFrame)
	local frame = Color3.fromRGB(40, 40, 48)
	box(m, V(12, 0.4, 12), c * CF(0, 0.2, 1), Color3.fromRGB(60, 60, 68), M.Rubber)
	box(m, V(12, 0.6, 12), c * CF(0, 7.3, 1), frame)
	box(m, V(12, 7, 0.4), c * CF(0, 3.7, 6.8), frame)
	for _, x in { -5.8, 5.8 } do
		box(m, V(0.4, 7, 12), c * CF(x, 3.7, 1), GLASS, M.Glass, { Transparency = 0.5 })
		for _, z in { -4.8, 6.8 } do
			box(m, V(0.6, 7, 0.6), c * CF(x, 3.7, z), frame, M.Metal)
		end
	end
	sign(m, V(6, 1.4, 0.3), c * CF(0, 8.4, -4.8), "GYM", Color3.fromRGB(255, 70, 70), WHITE, true)
	-- treadmills
	for _, x in { -3.4, -0.8 } do
		local t = c * CF(x, 0.4, 4.5)
		box(m, V(1.6, 0.4, 3.4), t * CF(0, 0.3, 0), INK)
		box(m, V(1.3, 0.1, 3), t * CF(0, 0.55, 0), Color3.fromRGB(70, 70, 70), M.Rubber)
		for _, dx in { -0.7, 0.7 } do
			box(m, V(0.15, 2.6, 0.15), t * CF(dx, 1.6, 1.5), Color3.fromRGB(180, 180, 190), M.Metal)
		end
		box(m, V(1.6, 0.8, 0.4), t * CF(0, 3, 1.5), INK)
		box(m, V(1, 0.5, 0.1), t * CF(0, 3, 1.28), Color3.fromRGB(80, 255, 120), M.Neon)
	end
	-- dumbbell rack
	local r = c * CF(3.6, 0.4, 5.6)
	box(m, V(3.4, 1.6, 1), r * CF(0, 0.8, 0), INK, M.Metal)
	for i = 0, 3 do
		local x = -1.2 + i * 0.8
		box(m, V(0.15, 0.15, 0.8), r * CF(x, 1.75, 0), Color3.fromRGB(180, 180, 190), M.Metal)
		for _, dz in { -0.35, 0.35 } do
			blob(m, V(0.5, 0.5, 0.3), r * CF(x, 1.75, dz), Color3.fromRGB(200, 50, 50))
		end
	end
	-- punching bag
	box(m, V(0.2, 1.5, 0.2), c * CF(3, 6.25, 0), INK).CanCollide = false
	cyl(m, 3, 1.4, c * CF(3, 4, 0), Color3.fromRGB(200, 40, 40), M.Fabric)
	-- bench press
	local b = c * CF(-2, 0.4, 0)
	box(m, V(1.2, 0.4, 3), b * CF(0, 1.2, 0), Color3.fromRGB(30, 30, 30), M.Fabric)
	box(m, V(0.3, 1, 0.3), b * CF(0, 0.5, 0), INK, M.Metal)
	for _, x in { -1.2, 1.2 } do
		box(m, V(0.2, 2.8, 0.2), b * CF(x, 1.4, 1.2), INK, M.Metal)
	end
	box(m, V(4, 0.15, 0.15), b * CF(0, 2.6, 1.2), Color3.fromRGB(190, 190, 200), M.Metal)
	for _, x in { -1.7, 1.7 } do
		local plate = cyl(m, 0.3, 1.4, b * CF(x, 2.6, 1.2) * A(0, 0, math.pi / 2), INK)
		plate.CanCollide = false
	end
	local lamp = box(m, V(2, 0.2, 2), c * CF(0, 6.9, 1), WARM, M.Neon)
	pointLight(lamp, 14)
end

---------------------------------------------------------------------------
function ITEMS.Greenhouse(m, c: CFrame)
	local frame = WHITE
	box(m, V(12, 0.4, 16), c * CF(0, 0.2, 0), Color3.fromRGB(140, 100, 70), M.Ground)
	for _, x in { -5.8, 5.8 } do
		box(m, V(0.2, 6, 15.6), c * CF(x, 3.2, 0), GLASS, M.Glass, { Transparency = 0.6 })
		for z = -7.8, 7.8, 3.9 do
			box(m, V(0.4, 6.2, 0.4), c * CF(x, 3.3, z), frame)
		end
	end
	box(m, V(11.6, 6, 0.2), c * CF(0, 3.2, 7.8), GLASS, M.Glass, { Transparency = 0.6 })
	for _, x in { -4, 4 } do
		box(m, V(3.8, 6, 0.2), c * CF(x, 3.2, -7.8), GLASS, M.Glass, { Transparency = 0.6 })
	end
	box(m, V(4.2, 1.2, 0.2), c * CF(0, 5.6, -7.8), GLASS, M.Glass, { Transparency = 0.6 })
	for _, side in { -1, 1 } do
		box(m, V(7, 0.2, 16.4), c * CF(side * 3, 7.9, 0) * A(0, 0, side * math.rad(-35)), GLASS, M.Glass, { Transparency = 0.55 })
	end
	box(m, V(0.4, 0.4, 16.4), c * CF(0, 9.9, 0), frame)
	-- planters with flowers and tropical plants
	for _, x in { -3.6, 3.6 } do
		box(m, V(2.4, 1.4, 13), c * CF(x, 1.1, 0.5), Color3.fromRGB(150, 95, 60), M.WoodPlanks)
		box(m, V(2.2, 0.1, 12.8), c * CF(x, 1.82, 0.5), Color3.fromRGB(90, 60, 40), M.Ground)
		for i = 0, 7 do
			local z = -5 + i * 1.6
			box(m, V(0.2, 1, 0.2), c * CF(x, 2.3, z), Color3.fromRGB(60, 160, 60))
			blob(m, V(0.9, 0.7, 0.9), c * CF(x, 2.9, z), Color3.fromHSV((i * 0.13 + (if x < 0 then 0 else 0.5)) % 1, 0.7, 1))
		end
	end
	Build.palmTree(m, c * CF(0, 0, 5), 7)
	box(m, V(1.2, 0.1, 0.6), c * CF(-1.2, 0.5, -5), Color3.fromRGB(60, 140, 220)) -- watering can
	cyl(m, 1, 0.9, c * CF(-1.2, 0.9, -5), Color3.fromRGB(60, 140, 220))
end

---------------------------------------------------------------------------
local function jetSki(m, cf: CFrame, color: Color3)
	blob(m, V(2.2, 1, 5), cf, color)
	box(m, V(1.4, 0.8, 1.6), cf * CF(0, 0.8, 0.6), INK)
	box(m, V(1.6, 0.2, 0.2), cf * CF(0, 1.3, -0.9), INK, M.Metal)
	box(m, V(1.8, 0.4, 1.2), cf * CF(0, 0.6, -1.6), WHITE)
end

function ITEMS.Boathouse(m, c: CFrame)
	local water = -6 -- sea level relative to the land top
	-- boathouse shed on the shore
	box(m, V(10, 7, 8), c * CF(0, 3.5, -5), Color3.fromRGB(70, 120, 170), M.WoodPlanks)
	for _, side in { -1, 1 } do
		box(m, V(11, 0.6, 5.4), c * CF(0, 8, -5 + side * 2.2) * A(side * math.rad(-30), 0, 0), Color3.fromRGB(240, 240, 240), M.Slate)
	end
	box(m, V(4, 5, 0.3), c * CF(0, 2.5, -9.1), WHITE)
	windowStrip(m, c * CF(3.4, 4.6, -9.1), 2, 1.6)
	sign(m, V(6, 1.2, 0.2), c * CF(0, 6.4, -9.2), "BOATHOUSE", Color3.fromRGB(240, 240, 240), Color3.fromRGB(70, 120, 170))
	-- dock out over the water
	box(m, V(5, 0.5, 18), c * CF(0, -0.25, 8), WOOD, M.WoodPlanks)
	for z = 0, 16, 4 do
		for _, x in { -2.3, 2.3 } do
			cyl(m, 7, 0.6, c * CF(x, -3.5, z), DARK_WOOD, M.Wood)
		end
	end
	for _, x in { -2.4, 2.4 } do
		cyl(m, 1.2, 0.5, c * CF(x, 0.6, 16.6), DARK_WOOD, M.Wood)
	end
	-- life ring
	local ring = box(m, V(0.3, 1.4, 1.4), c * CF(2.6, 0.9, 4), Color3.fromRGB(255, 80, 60))
	ring.Shape = Enum.PartType.Cylinder
	jetSki(m, c * CF(-5, water + 0.4, 10), Color3.fromRGB(255, 200, 40))
	jetSki(m, c * CF(5, water + 0.4, 12), Color3.fromRGB(230, 50, 60))
	-- little motor boat
	local boat = c * CF(0, water + 0.6, 21)
	blob(m, V(4, 1.6, 9), boat, WHITE)
	box(m, V(3, 0.3, 4), boat * CF(0, 0.7, 1), WOOD, M.WoodPlanks)
	box(m, V(2.4, 1.2, 0.2), boat * CF(0, 1.4, -1), GLASS, M.Glass, { Transparency = 0.3 })
	box(m, V(4.1, 0.4, 9), boat * CF(0, 0.2, 0), Color3.fromRGB(40, 90, 170))
end

---------------------------------------------------------------------------
function ITEMS.HedgeMaze(m, c: CFrame)
	local cell = 5
	local origin = -12.5
	local height = 4.4
	local function wall(x1: number, z1: number, x2: number, z2: number)
		local a = V(origin + x1 * cell, 0, origin + z1 * cell)
		local b = V(origin + x2 * cell, 0, origin + z2 * cell)
		local mid = (a + b) / 2
		local length = (b - a).Magnitude + 1.2
		local size = if x1 == x2 then V(1.2, height, length) else V(length, height, 1.2)
		box(m, size, c * CF(mid.X, height / 2, mid.Z), HEDGE, M.Grass)
	end
	-- outer square, entrance at the front, exit at the back
	wall(0, 0, 2, 0)
	wall(3, 0, 5, 0)
	wall(0, 5, 2, 5)
	wall(3, 5, 5, 5)
	wall(0, 0, 0, 5)
	wall(5, 0, 5, 5)
	-- middle ring with a gap on its left side
	wall(1, 1, 4, 1)
	wall(1, 4, 4, 4)
	wall(4, 1, 4, 4)
	wall(1, 1, 1, 2)
	wall(1, 3, 1, 4)
	-- inner room around the statue, open on the right
	wall(2, 2, 3, 2)
	wall(2, 3, 3, 3)
	wall(2, 2, 2, 3)
	-- dead ends
	wall(4, 1, 5, 1)
	wall(2, 4, 2, 5)
	-- prize in the middle
	local mid = c * CF(0, 0, 0)
	box(m, V(2, 1, 2), mid * CF(0, 0.5, 0), MARBLE, M.Marble)
	local trophy = blob(m, V(1.4, 1.6, 1.4), mid * CF(0, 2, 0), GOLD, M.Foil)
	box(m, V(0.4, 0.8, 0.4), mid * CF(0, 1.1, 0), GOLD, M.Foil)
	local sparkle = Instance.new("Sparkles")
	sparkle.SparkleColor = GOLD
	sparkle.Parent = trophy
	-- entrance arch
	for _, x in { -3.2, 3.2 } do
		box(m, V(1.2, 6, 1.2), c * CF(x, 3, origin), HEDGE, M.Grass)
	end
	box(m, V(7.6, 1.2, 1.2), c * CF(0, 6.4, origin), HEDGE, M.Grass)
	sign(m, V(5, 1.2, 0.2), c * CF(0, 7.6, origin - 0.7), "MAZE", HEDGE, WHITE)
end

---------------------------------------------------------------------------
function ITEMS.MiniGolf(m, c: CFrame)
	local turf = Color3.fromRGB(70, 190, 80)
	local rail = Color3.fromRGB(240, 240, 240)
	box(m, V(16, 0.4, 22), c * CF(0, 0.2, 0), turf, M.Fabric)
	for _, x in { -7.8, 7.8 } do
		box(m, V(0.4, 0.8, 22), c * CF(x, 0.6, 0), rail)
	end
	for _, z in { -10.8, 10.8 } do
		box(m, V(16, 0.8, 0.4), c * CF(0, 0.6, z), rail)
	end
	box(m, V(0.4, 0.8, 14), c * CF(0, 0.6, -3), rail) -- splits the course into lanes
	-- holes with flags
	local holes = { V(-4, 0, -7), V(4, 0, 7), V(-4, 0, 7) }
	for i, p in holes do
		cyl(m, 0.42, 1, c * CF(p.X, 0.2, p.Z), INK)
		box(m, V(0.12, 3.6, 0.12), c * CF(p.X, 2.2, p.Z), WHITE).CanCollide = false
		box(m, V(0.1, 0.9, 1.4), c * CF(p.X, 3.5, p.Z + 0.7), Color3.fromHSV(i * 0.3, 0.8, 1)).CanCollide = false
	end
	-- ramp + loop-de-loop arch
	box(m, V(3, 1, 4), c * CF(4, 0.6, -6) * A(math.rad(-12), 0, 0), Color3.fromRGB(60, 140, 230))
	for i = 0, 6 do
		local a = i / 6 * math.pi
		box(m, V(3, 0.4, 1.4), c * CF(4, 0.4 + math.sin(a) * 2.6, 0.5 + math.cos(a) * 2.6) * A(a, 0, 0), Color3.fromRGB(255, 200, 40))
	end
	-- windmill
	local w = c * CF(-4, 0, 1)
	box(m, V(3, 5, 3), w * CF(0, 2.9, 0), Color3.fromRGB(220, 80, 70), M.Brick)
	box(m, V(3, 1, 0.6), w * CF(0, 0.9, -1.3), turf) -- tunnel under it
	for _, side in { -1, 1 } do
		box(m, V(3.6, 0.5, 2.2), w * CF(0, 6.2, side * 0.8) * A(side * math.rad(-40), 0, 0), Color3.fromRGB(120, 80, 50), M.WoodPlanks)
	end
	for i = 0, 3 do
		box(m, V(0.8, 4.6, 0.2), w * CF(0, 4.6, -1.7) * A(0, 0, i * math.pi / 2) * CF(0, 2.2, 0), WHITE).CanCollide = false
	end
	-- balls and clubs
	for i = 0, 2 do
		blob(m, V(0.4, 0.4, 0.4), c * CF(-6 + i * 0.6, 0.6, -9.5), WHITE)
	end
	box(m, V(0.15, 3, 0.15), c * CF(6.5, 1.5, -9.8) * A(0, 0, math.rad(10)), INK).CanCollide = false
	sign(m, V(6, 1.6, 0.3), c * CF(0, 3.4, -11.4), "MINI GOLF", Color3.fromRGB(60, 140, 230), WHITE)
	for _, x in { -2.6, 2.6 } do
		box(m, V(0.3, 2.6, 0.3), c * CF(x, 1.3, -11.4), INK)
	end
end

---------------------------------------------------------------------------
function ITEMS.Cinema(m, c: CFrame)
	local wall = Color3.fromRGB(60, 30, 80)
	box(m, V(13, 11, 13), c * CF(0, 5.5, 1.5), wall, M.SmoothPlastic)
	box(m, V(14, 0.8, 14), c * CF(0, 11.4, 1.5), GOLD, M.Metal)
	-- marquee with chaser bulbs
	box(m, V(11, 3, 2.4), c * CF(0, 8.2, -6), Color3.fromRGB(30, 20, 40))
	sign(m, V(10, 2, 0.2), c * CF(0, 8.4, -7.3), "CINEMA", Color3.fromRGB(30, 20, 40), Color3.fromRGB(255, 230, 90))
	for i = 0, 15 do
		local x = -5.2 + i * (10.4 / 15)
		for _, y in { 6.85, 9.6 } do
			blob(m, V(0.35, 0.35, 0.35), c * CF(x, y, -7.3), if i % 2 == 0 then Color3.fromRGB(255, 230, 120) else Color3.fromRGB(255, 120, 80), M.Neon).CanCollide = false
		end
	end
	-- doors, posters, red carpet and ropes
	box(m, V(4.6, 5, 0.3), c * CF(0, 2.5, -5.1), Color3.fromRGB(140, 20, 30))
	for _, x in { -1.15, 1.15 } do
		box(m, V(0.2, 0.2, 0.3), c * CF(x * 0.3, 2.6, -5.3), GOLD)
	end
	for i, x in { -4.6, 4.6 } do
		box(m, V(2.4, 3.4, 0.2), c * CF(x, 3, -5.1), GOLD)
		box(m, V(2, 3, 0.1), c * CF(x, 3, -5.25), Color3.fromHSV(i * 0.35, 0.7, 0.9))
		blob(m, V(1, 1, 0.1), c * CF(x, 3.4, -5.32), Color3.fromRGB(255, 240, 200))
	end
	box(m, V(3.4, 0.08, 6), c * CF(0, 0.04, -8), Color3.fromRGB(190, 20, 40), M.Fabric)
	for _, x in { -2.4, 2.4 } do
		for _, z in { -10.4, -6 } do
			cyl(m, 2.6, 0.4, c * CF(x, 1.3, z), GOLD, M.Metal)
		end
		box(m, V(0.2, 0.2, 4.4), c * CF(x, 2.2, -8.2), Color3.fromRGB(190, 20, 40), M.Fabric).CanCollide = false
	end
	-- popcorn cart
	local p = c * CF(5.2, 0, -9)
	box(m, V(2, 2.4, 1.6), p * CF(0, 1.2, 0), Color3.fromRGB(220, 40, 40))
	box(m, V(1.8, 1.4, 1.4), p * CF(0, 3.1, 0), GLASS, M.Glass, { Transparency = 0.4 })
	for i = 0, 5 do
		blob(m, V(0.4, 0.4, 0.4), p * CF(-0.5 + (i % 3) * 0.5, 2.7 + (i // 3) * 0.3, 0), Color3.fromRGB(255, 240, 180))
	end
	box(m, V(2.2, 0.3, 1.8), p * CF(0, 3.95, 0), Color3.fromRGB(255, 200, 40))
	local light = box(m, V(10, 0.3, 0.3), c * CF(0, 6.6, -7.3), WARM, M.Neon)
	pointLight(light, 16)
end

---------------------------------------------------------------------------
function ITEMS.CarCollection(m, c: CFrame)
	box(m, V(16, 0.3, 26), c * CF(0, 0.15, 0), Color3.fromRGB(50, 50, 58), M.Asphalt)
	-- parking lines between the bays
	for i = 0, 3 do
		local z = -9.75 + i * 6.5
		for _, x in { -4.2, 4.2 } do
			box(m, V(7, 0.32, 0.25), c * CF(x, 0.16, z), WHITE)
		end
	end
	local colors = {
		Color3.fromRGB(255, 200, 30),
		Color3.fromRGB(30, 30, 40),
		Color3.fromRGB(40, 120, 255),
		Color3.fromRGB(255, 120, 20),
		Color3.fromRGB(240, 240, 245),
		Color3.fromRGB(150, 40, 220),
	}
	-- cars park nose-out on both sides of the lot
	for i, color in colors do
		local row = (i - 1) // 2
		local side = if i % 2 == 1 then -1 else 1
		car(m, c * CF(side * 4.2, 0, -6.5 + row * 6.5) * A(0, side * math.pi / 2, 0), color)
	end
	for _, z in { -12.6, 12.6 } do
		for _, x in { -7.6, 7.6 } do
			local pole = box(m, V(0.4, 7, 0.4), c * CF(x, 3.5, z), INK, M.Metal)
			pole.Name = "LightPole"
			local lamp = box(m, V(1.2, 0.3, 1.2), c * CF(x, 7.1, z), WARM, M.Neon)
			pointLight(lamp, 14)
		end
	end
	sign(m, V(9, 1.8, 0.3), c * CF(0, 6, -13.2), "SUPERCARS", INK, GOLD, false)
	for _, x in { -4, 4 } do
		box(m, V(0.4, 5.2, 0.4), c * CF(x, 2.6, -13.2), INK, M.Metal)
	end
end

---------------------------------------------------------------------------
function ITEMS.Helipad(m, c: CFrame)
	cyl(m, 9, 3, c * CF(0, 4.5, 0), STONE, M.Concrete)
	cyl(m, 0.8, 11, c * CF(0, 9.4, 0), Color3.fromRGB(60, 60, 66), M.Concrete)
	box(m, V(0.8, 0.82, 5), c * CF(-1.4, 9.42, 0), WHITE)
	box(m, V(0.8, 0.82, 5), c * CF(1.4, 9.42, 0), WHITE)
	box(m, V(2.8, 0.82, 0.8), c * CF(0, 9.42, 0), WHITE)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		blob(m, V(0.5, 0.5, 0.5), c * CF(math.cos(a) * 5, 9.9, math.sin(a) * 5), Color3.fromRGB(80, 255, 120), M.Neon)
	end
	-- spiral-ish stairs up the tower
	for i = 0, 11 do
		local a = i / 12 * math.pi * 1.6
		box(m, V(2.4, 0.4, 1.2), c * CF(0, 0.4 + i * 0.75, 0) * A(0, a, 0) * CF(0, 0, -2.6), STONE, M.Concrete)
	end
	-- helicopter
	local h = c * CF(0, 9.8, 0) * A(0, math.rad(30), 0)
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
function ITEMS.WaterSlide(m, c: CFrame)
	local top = 14
	-- tower with stairs at the back
	for _, x in { -2.6, 2.6 } do
		for _, z in { -2.6, 2.6 } do
			box(m, V(0.6, top, 0.6), c * CF(x, top / 2, z), WHITE)
		end
	end
	box(m, V(6, 0.5, 6), c * CF(0, top, 0), Color3.fromRGB(60, 140, 230))
	for _, x in { -2.8, 2.8 } do
		box(m, V(0.2, 1.6, 6), c * CF(x, top + 1, 0), Color3.fromRGB(255, 200, 40))
	end
	box(m, V(6, 1.6, 0.2), c * CF(0, top + 1, 2.8), Color3.fromRGB(255, 200, 40))
	for i = 0, 13 do
		box(m, V(2.4, 0.4, 1), c * CF(4, 0.5 + i, 3 - i * 0.45), Color3.fromRGB(60, 140, 230))
	end
	-- the slide: a wavy tube down towards the pool (-Z)
	local steps = 10
	local last: Vector3? = nil
	for i = 0, steps do
		local t = i / steps
		local p = V(math.sin(t * math.pi * 2) * 2.2, top + 0.4 - t * (top - 1.2), -2.6 - t * 12)
		if last then
			local mid = (p + last) / 2
			local dir = p - last
			local seg = c * CFrame.lookAt(mid, mid + dir)
			local slide = box(m, V(2.4, 0.3, dir.Magnitude + 0.4), seg, Color3.fromRGB(255, 90, 60))
			slide.Material = M.SmoothPlastic
			box(m, V(0.3, 1, dir.Magnitude + 0.4), seg * CF(-1.2, 0.5, 0), Color3.fromRGB(255, 200, 40))
			box(m, V(0.3, 1, dir.Magnitude + 0.4), seg * CF(1.2, 0.5, 0), Color3.fromRGB(255, 200, 40))
			box(m, V(1.6, 0.05, dir.Magnitude), seg * CF(0, 0.17, 0), WATER, M.Glass, { Transparency = 0.3, CanCollide = false })
			if i % 3 == 0 and mid.Y > 2 then
				box(m, V(0.4, mid.Y, 0.4), c * CF(mid.X, mid.Y / 2, mid.Z), WHITE)
			end
		end
		last = p
	end
	local splash = box(m, V(1, 1, 1), c * CF(0, 1, -14.6), WHITE, M.SmoothPlastic, { Transparency = 1, CanCollide = false })
	local spray = Instance.new("ParticleEmitter")
	spray.Color = ColorSequence.new(Color3.fromRGB(200, 240, 255))
	spray.Speed = NumberRange.new(5, 8)
	spray.SpreadAngle = Vector2.new(40, 40)
	spray.Acceleration = V(0, -20, 0)
	spray.Lifetime = NumberRange.new(0.6)
	spray.Rate = 25
	spray.Size = NumberSequence.new(0.5, 0.1)
	spray.Parent = splash
end

---------------------------------------------------------------------------
function ITEMS.Observatory(m, c: CFrame)
	local stone = Color3.fromRGB(235, 232, 225)
	cyl(m, 1, 13, c * CF(0, 0.5, 0), STONE, M.Concrete)
	cyl(m, 13, 10, c * CF(0, 7.5, 0), stone, M.Concrete)
	cyl(m, 0.8, 11, c * CF(0, 14.2, 0), Color3.fromRGB(60, 70, 110), M.Metal)
	local dome = blob(m, V(10, 9, 10), c * CF(0, 14.6, 0), Color3.fromRGB(220, 225, 235), M.Metal)
	dome.Reflectance = 0.2
	-- opening slit and telescope pointing at the sky
	box(m, V(1.8, 4.4, 4.6), c * CF(0, 17, -1.8) * A(math.rad(-35), 0, 0), INK)
	local scope = c * CF(0, 18, -2.6) * A(math.rad(-50), 0, 0)
	cyl(m, 1.8, 1.6, scope * CF(0, 0, -2) * A(math.pi / 2, 0, 0), Color3.fromRGB(60, 70, 110), M.Metal)
	box(m, V(1.2, 1.2, 6), scope, Color3.fromRGB(240, 240, 245), M.Metal)
	box(m, V(0.9, 0.1, 0.9), scope * CF(0, 0, -3.05) * A(math.pi / 2, 0, 0), Color3.fromRGB(120, 200, 255), M.Neon)
	-- door, round windows and a starry banner
	box(m, V(2.8, 5, 0.4), c * CF(0, 3.5, -4.9), Color3.fromRGB(60, 70, 110))
	for _, y in { 7, 11 } do
		for _, a in { -0.6, 0.6 } do
			local w = cyl(m, 0.3, 1.6, c * CF(math.sin(a) * 5, y, -math.cos(a) * 5) * A(0, -a, 0) * A(math.pi / 2, 0, 0), GLASS, M.Glass)
			w.Reflectance = 0.3
		end
	end
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		blob(m, V(0.5, 0.5, 0.5), c * CF(math.cos(a) * 6, 13.6, math.sin(a) * 6), Color3.fromRGB(255, 240, 150), M.Neon).CanCollide = false
	end
	for i = 0, 1 do
		box(m, V(3.2, 0.5, 1.2), c * CF(0, 0.25 + i * 0.5, -6.6 + i), STONE, M.Concrete)
	end
	torch(m, c * CF(-3, 0, -7))
	torch(m, c * CF(3, 0, -7))
end

-- Draws item `id` with its lot centre at c. items = everything the owner has.
function Estate.draw(m: Instance, id: string, c: CFrame, items: { [string]: boolean })
	local draw = ITEMS[id]
	if draw then
		draw(m, c, items)
	end
end

return Estate
