-- Furniture: the things you unlock for the inside of your main house.
-- Every piece is placed by proportion of the room, so the same layout works in
-- the little beach cabin and in the giant palace hall. Pieces shrink in small
-- rooms (scale s). interior.cf is the floor centre with -Z towards the door.
local Models = require(script.Parent.Models)

local P = Models.prim
local box, blob, cyl = P.box, P.blob, P.cyl

local Furniture = {}

local V = Vector3.new
local CF = CFrame.new
local M = Enum.Material

local WHITE = Color3.fromRGB(255, 255, 255)
local INK = Color3.fromRGB(35, 30, 40)
local GOLD = Color3.fromRGB(255, 200, 40)
local WOOD = Color3.fromRGB(150, 100, 60)
local DARK_WOOD = Color3.fromRGB(95, 60, 35)
local WARM = Color3.fromRGB(255, 220, 160)

local FACE_FRONT = CFrame.identity -- looks towards the door (-Z)
local FACE_BACK = CFrame.Angles(0, math.pi, 0) -- looks towards the back wall
local FACE_RIGHT = CFrame.Angles(0, -math.pi / 2, 0) -- looks towards +X
local FACE_LEFT = CFrame.Angles(0, math.pi / 2, 0) -- looks towards -X

type Room = { cf: CFrame, hx: number, hz: number, height: number, s: number }

local function light(part: BasePart, range: number, brightness: number?)
	local l = Instance.new("PointLight")
	l.Color = WARM
	l.Range = range
	l.Brightness = brightness or 1
	l.Parent = part
end

local PIECES = {}

function PIECES.Rug(m, r: Room)
	local s = r.s
	local c = r.cf * CF(0, 0, 0.3 * r.hz)
	box(m, V(9 * s, 0.1, 5.5 * s), c * CF(0, 0.05, 0), Color3.fromRGB(200, 60, 70), M.Fabric)
	box(m, V(7.6 * s, 0.12, 4.1 * s), c * CF(0, 0.06, 0), Color3.fromRGB(240, 200, 120), M.Fabric)
	box(m, V(6 * s, 0.14, 2.6 * s), c * CF(0, 0.07, 0), Color3.fromRGB(200, 60, 70), M.Fabric)
	-- coffee table with a mug and a book
	box(m, V(3 * s, 0.25, 1.8 * s), c * CF(0, 1.2 * s, 0), DARK_WOOD, M.Wood)
	for _, x in { -1.2, 1.2 } do
		for _, z in { -0.7, 0.7 } do
			box(m, V(0.25, 1.1 * s, 0.25), c * CF(x * s, 0.55 * s, z * s), DARK_WOOD, M.Wood)
		end
	end
	cyl(m, 0.5 * s, 0.4 * s, c * CF(0.7 * s, 1.55 * s, 0), WHITE)
	box(m, V(1 * s, 0.2 * s, 0.7 * s), c * CF(-0.6 * s, 1.42 * s, 0), Color3.fromRGB(60, 120, 220))
end

function PIECES.Sofa(m, r: Room)
	local s = r.s
	local c = r.cf * CF(0, 0, -0.15 * r.hz) * FACE_BACK
	local fabric = Color3.fromRGB(70, 110, 190)
	box(m, V(6 * s, 1.2 * s, 2.4 * s), c * CF(0, 0.6 * s + 0.1, 0), fabric, M.Fabric)
	box(m, V(6 * s, 2.2 * s, 0.7 * s), c * CF(0, 1.4 * s + 0.1, 1.0 * s), fabric, M.Fabric)
	for _, x in { -2.75, 2.75 } do
		box(m, V(0.7 * s, 1.8 * s, 2.4 * s), c * CF(x * s, 0.9 * s + 0.1, 0), fabric, M.Fabric)
	end
	for i, x in { -1.6, 0, 1.6 } do
		box(m, V(1.5 * s, 0.4 * s, 1.6 * s), c * CF(x * s, 1.4 * s + 0.1, -0.2 * s), Color3.fromRGB(90, 135, 215), M.Fabric)
		box(m, V(1 * s, 1 * s, 0.35 * s), c * CF(x * s, 2 * s + 0.1, 0.5 * s) * CFrame.Angles(math.rad(-12), 0, 0), Color3.fromHSV(i / 6 + 0.05, 0.6, 1), M.Fabric)
	end
end

function PIECES.Lamps(m, r: Room)
	local s = r.s
	for _, x in { -3.6, 3.6 } do
		local c = r.cf * CF(x * s, 0, -0.15 * r.hz)
		cyl(m, 0.2, 1.2 * s, c * CF(0, 0.1, 0), INK, M.Metal)
		cyl(m, 3.6 * s, 0.2, c * CF(0, 1.9 * s, 0), INK, M.Metal)
		local shade = cyl(m, 1.1 * s, 1.4 * s, c * CF(0, 4 * s, 0), Color3.fromRGB(255, 235, 190), M.Neon)
		light(shade, 10, 0.8)
	end
end

function PIECES.TV(m, r: Room)
	local s = r.s
	local c = r.cf * CF(0, 0, r.hz - 0.8 * s) * FACE_FRONT
	box(m, V(5 * s, 1.4 * s, 1.4 * s), c * CF(0, 0.7 * s, 0), INK)
	box(m, V(4.6 * s, 0.1, 0.1), c * CF(0, 0.9 * s, -0.71 * s), Color3.fromRGB(80, 255, 120), M.Neon)
	box(m, V(6.6 * s, 3.8 * s, 0.3), c * CF(0, 3.5 * s, 0.3 * s), Color3.fromRGB(20, 20, 25))
	box(m, V(6.2 * s, 3.4 * s, 0.1), c * CF(0, 3.5 * s, 0.3 * s - 0.17), Color3.fromRGB(70, 170, 255), M.Neon)
	-- a cartoon island on the screen
	blob(m, V(2.4 * s, 0.8 * s, 0.1), c * CF(0, 2.6 * s, 0.3 * s - 0.24), Color3.fromRGB(255, 220, 120), M.Neon)
	box(m, V(0.2 * s, 1.6 * s, 0.1), c * CF(0.3 * s, 3.4 * s, 0.3 * s - 0.24), Color3.fromRGB(140, 90, 40), M.Neon)
	blob(m, V(1.6 * s, 0.6 * s, 0.1), c * CF(0.3 * s, 4.2 * s, 0.3 * s - 0.24), Color3.fromRGB(60, 200, 80), M.Neon)
end

function PIECES.Bookshelf(m, r: Room)
	local s = r.s
	local h = math.min(6 * s, r.height - 0.4)
	local c = r.cf * CF(-r.hx + 0.6 * s, 0, 0.25 * r.hz) * FACE_RIGHT
	box(m, V(4.5 * s, h, 0.2), c * CF(0, h / 2, 0.5 * s), DARK_WOOD, M.Wood)
	for _, x in { -2.15, 2.15 } do
		box(m, V(0.2, h, 1.2 * s), c * CF(x * s, h / 2, 0), DARK_WOOD, M.Wood)
	end
	local shelves = 4
	for i = 0, shelves do
		local y = 0.1 + i * (h - 0.2) / shelves
		box(m, V(4.3 * s, 0.15, 1.2 * s), c * CF(0, y, 0), DARK_WOOD, M.Wood)
		if i < shelves then
			local gap = (h - 0.2) / shelves
			local x = -1.9 * s
			local n = 0
			while x < 1.8 * s do
				local width = (0.25 + ((n * 7 + i * 3) % 4) * 0.08) * s
				local bookHeight = gap * (0.6 + ((n * 5 + i) % 3) * 0.1)
				box(m, V(width, bookHeight, 0.9 * s), c * CF(x + width / 2, y + 0.08 + bookHeight / 2, 0), Color3.fromHSV(((n * 0.17 + i * 0.31) % 1), 0.65, 0.9))
				x += width + 0.04
				n += 1
			end
		end
	end
end

local function plant(m, c: CFrame, s: number)
	cyl(m, 1.4 * s, 1.4 * s, c * CF(0, 0.7 * s, 0), Color3.fromRGB(220, 120, 70))
	cyl(m, 0.15, 1.2 * s, c * CF(0, 1.42 * s, 0), Color3.fromRGB(90, 60, 40), M.Ground)
	box(m, V(0.2, 2 * s, 0.2), c * CF(0, 2.2 * s, 0), Color3.fromRGB(60, 140, 60))
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		blob(m, V(0.6 * s, 0.25 * s, 2 * s), c * CF(0, 3 * s, 0) * CFrame.Angles(0, a, 0) * CF(0, 0, 0.9 * s) * CFrame.Angles(math.rad(25), 0, 0), Color3.fromRGB(50, 170, 70), M.Grass)
	end
	blob(m, V(1.2 * s, 1.2 * s, 1.2 * s), c * CF(0, 3.3 * s, 0), Color3.fromRGB(60, 185, 80), M.Grass)
end

function PIECES.Plants(m, r: Room)
	local s = r.s
	plant(m, r.cf * CF(r.hx - 1 * s, 0, r.hz - 1 * s), s)
	plant(m, r.cf * CF(-r.hx + 1 * s, 0, r.hz - 1 * s), s)
	plant(m, r.cf * CF(r.hx - 1 * s, 0, -r.hz + 1 * s), s)
end

function PIECES.Dining(m, r: Room)
	local s = r.s
	local c = r.cf * CF(0.62 * r.hx, 0, 0.4 * r.hz)
	box(m, V(5 * s, 0.3, 2.6 * s), c * CF(0, 2.4 * s, 0), WOOD, M.Wood)
	box(m, V(5.1 * s, 0.05, 1 * s), c * CF(0, 2.4 * s + 0.17, 0), WHITE, M.Fabric)
	for _, x in { -2.2, 2.2 } do
		for _, z in { -1, 1 } do
			box(m, V(0.3, 2.3 * s, 0.3), c * CF(x * s, 1.15 * s, z * s), WOOD, M.Wood)
		end
	end
	-- chairs
	for _, x in { -1.4, 1.4 } do
		for _, side in { -1, 1 } do
			local chair = c * CF(x * s, 0, side * 2.2 * s)
			box(m, V(1.4 * s, 0.25, 1.4 * s), chair * CF(0, 1.5 * s, 0), Color3.fromRGB(200, 60, 70), M.Fabric)
			box(m, V(1.4 * s, 2 * s, 0.25), chair * CF(0, 2.5 * s, side * 0.6 * s), WOOD, M.Wood)
			box(m, V(0.35, 1.4 * s, 0.35), chair * CF(0, 0.7 * s, 0), WOOD, M.Wood)
			box(m, V(1.1 * s, 0.15, 1.1 * s), chair * CF(0, 0.08, 0), WOOD, M.Wood)
		end
	end
	-- fruit bowl and candles
	cyl(m, 0.4 * s, 1.4 * s, c * CF(0, 2.6 * s + 0.2, 0), WHITE)
	for i, color in { Color3.fromRGB(240, 60, 50), Color3.fromRGB(255, 200, 40), Color3.fromRGB(120, 220, 60) } do
		blob(m, V(0.5 * s, 0.5 * s, 0.5 * s), c * CF((i - 2) * 0.35 * s, 2.95 * s + 0.2, 0), color)
	end
	for _, x in { -1.8, 1.8 } do
		cyl(m, 0.8 * s, 0.25 * s, c * CF(x * s, 2.95 * s + 0.2, 0), WHITE)
		blob(m, V(0.2, 0.35, 0.2), c * CF(x * s, 3.45 * s + 0.2, 0), Color3.fromRGB(255, 170, 50), M.Neon)
	end
end

function PIECES.Fireplace(m, r: Room)
	local s = r.s
	local c = r.cf * CF(-0.5 * r.hx, 0, r.hz - 0.6 * s) * FACE_FRONT
	local stone = Color3.fromRGB(150, 145, 140)
	box(m, V(5 * s, 4.6 * s, 1.2 * s), c * CF(0, 2.3 * s, 0), stone, M.Cobblestone)
	box(m, V(5.6 * s, 0.4 * s, 1.6 * s), c * CF(0, 4.7 * s, -0.1 * s), DARK_WOOD, M.Wood)
	box(m, V(2.8 * s, 2.4 * s, 0.2), c * CF(0, 1.5 * s, -0.55 * s), INK)
	for i = -1, 1 do
		local log = box(m, V(0.5 * s, 0.5 * s, 2.2 * s), c * CF(i * 0.6 * s, 0.6 * s, -0.75 * s) * CFrame.Angles(0, math.rad(80 + i * 15), 0), Color3.fromRGB(110, 70, 40), M.Wood)
		log.CanCollide = false
	end
	local flame = blob(m, V(1.6 * s, 1.4 * s, 0.6 * s), c * CF(0, 1.2 * s, -0.8 * s), Color3.fromRGB(255, 140, 30), M.Neon)
	flame.CanCollide = false
	local fire = Instance.new("Fire")
	fire.Size = 3 * s
	fire.Heat = 3
	fire.Parent = flame
	light(flame, 14, 1.4)
	-- photo frames on the mantel
	for i, x in { -1.6, 1.6 } do
		box(m, V(0.9 * s, 0.7 * s, 0.15), c * CF(x * s, 5.3 * s, 0.2 * s), GOLD, M.Metal)
		box(m, V(0.7 * s, 0.5 * s, 0.1), c * CF(x * s, 5.3 * s, 0.1 * s), Color3.fromHSV(i * 0.3, 0.4, 1))
	end
end

function PIECES.Aquarium(m, r: Room)
	local s = r.s
	local c = r.cf * CF(0.5 * r.hx, 0, r.hz - 0.9 * s) * FACE_FRONT
	box(m, V(4.6 * s, 1.8 * s, 1.6 * s), c * CF(0, 0.9 * s, 0), INK)
	local water = box(m, V(4.4 * s, 2.6 * s, 1.4 * s), c * CF(0, 3.1 * s, 0), Color3.fromRGB(60, 190, 255), M.Glass, { Transparency = 0.45, CanCollide = false })
	light(water, 10, 1)
	box(m, V(4.6 * s, 0.25, 1.6 * s), c * CF(0, 4.5 * s, 0), INK)
	box(m, V(4.3 * s, 0.4 * s, 1.3 * s), c * CF(0, 2 * s, 0), Color3.fromRGB(240, 220, 160), M.Sand)
	for i = 0, 4 do
		local fishColor = Color3.fromHSV(i * 0.19 % 1, 0.8, 1)
		local fc = c * CF((-1.6 + i * 0.8) * s, (2.7 + (i % 3) * 0.45) * s, (i % 2 - 0.5) * 0.5 * s)
		blob(m, V(0.6 * s, 0.35 * s, 0.2), fc, fishColor, M.Neon).CanCollide = false
		box(m, V(0.2 * s, 0.3 * s, 0.1), fc * CF(0.35 * s, 0, 0), fishColor, M.Neon).CanCollide = false
	end
	for _, x in { -1.8, 1.5 } do
		box(m, V(0.2, 1.4 * s, 0.2), c * CF(x * s, 2.8 * s, 0.3 * s), Color3.fromRGB(60, 200, 90)).CanCollide = false
	end
end

function PIECES.Piano(m, r: Room)
	local s = r.s
	local c = r.cf * CF(0.62 * r.hx, 0, -0.35 * r.hz) * FACE_LEFT
	local black = Color3.fromRGB(15, 15, 20)
	box(m, V(3.8 * s, 1 * s, 3.2 * s), c * CF(0, 2.4 * s, 0.4 * s), black, M.SmoothPlastic, { Reflectance = 0.25 })
	blob(m, V(3.8 * s, 1 * s, 2.4 * s), c * CF(0.6 * s, 2.4 * s, 1.8 * s), black, M.SmoothPlastic)
	box(m, V(3.4 * s, 0.15, 2.8 * s), c * CF(0, 3.4 * s, 1 * s) * CFrame.Angles(math.rad(-35), 0, 0), black, M.SmoothPlastic, { Reflectance = 0.25 })
	box(m, V(3.6 * s, 0.25 * s, 0.8 * s), c * CF(0, 2.6 * s, -1.4 * s), WHITE)
	for i = 0, 7 do
		box(m, V(0.18 * s, 0.1, 0.45 * s), c * CF((-1.5 + i * 0.43) * s, 2.78 * s, -1.25 * s), black)
	end
	for _, x in { -1.6, 1.6 } do
		box(m, V(0.35 * s, 1.9 * s, 0.35 * s), c * CF(x * s, 0.95 * s, -0.6 * s), black)
	end
	box(m, V(0.35 * s, 1.9 * s, 0.35 * s), c * CF(0.6 * s, 0.95 * s, 2.6 * s), black)
	-- bench
	box(m, V(2.4 * s, 0.4 * s, 1 * s), c * CF(0, 1.5 * s, -2.6 * s), black)
	for _, x in { -1, 1 } do
		box(m, V(0.25, 1.3 * s, 0.25), c * CF(x * s, 0.65 * s, -2.6 * s), black)
	end
end

function PIECES.Arcade(m, r: Room)
	local s = r.s
	for i, offset in { -0.9, 0.9 } do
		local c = r.cf * CF(-r.hx + 0.9 * s, 0, -0.3 * r.hz + offset * s) * FACE_RIGHT
		local paint = if i == 1 then Color3.fromRGB(150, 50, 220) else Color3.fromRGB(230, 50, 90)
		box(m, V(1.6 * s, 4.6 * s, 1.6 * s), c * CF(0, 2.3 * s, 0), paint)
		local screen = box(m, V(1.3 * s, 1.2 * s, 0.1), c * CF(0, 3.2 * s, -0.81 * s) * CFrame.Angles(math.rad(-10), 0, 0), Color3.fromHSV(i * 0.3, 0.7, 1), M.Neon)
		light(screen, 6, 0.8)
		box(m, V(1.6 * s, 0.6 * s, 0.6 * s), c * CF(0, 2.1 * s, -1 * s), INK)
		blob(m, V(0.25 * s, 0.4 * s, 0.25 * s), c * CF(-0.3 * s, 2.55 * s, -1 * s), Color3.fromRGB(255, 50, 50))
		blob(m, V(0.2 * s, 0.2 * s, 0.2 * s), c * CF(0.3 * s, 2.45 * s, -1.1 * s), Color3.fromRGB(255, 220, 60), M.Neon)
		box(m, V(1.6 * s, 0.5 * s, 0.1), c * CF(0, 4.3 * s, -0.81 * s), Color3.fromRGB(255, 230, 90), M.Neon)
	end
end

function PIECES.Chandelier(m, r: Room)
	local s = r.s
	local top = r.height
	local c = r.cf * CF(0, top - 1.8 * s, 0.15 * r.hz)
	box(m, V(0.15, 1.2 * s, 0.15), c * CF(0, 1.2 * s, 0), GOLD, M.Metal).CanCollide = false
	local ring = cyl(m, 0.25, 3.2 * s, c, GOLD, M.Metal)
	ring.CanCollide = false
	local core = blob(m, V(1 * s, 1.3 * s, 1 * s), c * CF(0, -0.4 * s, 0), Color3.fromRGB(220, 245, 255), M.Glass)
	core.CanCollide = false
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local crystal = blob(m, V(0.35 * s, 0.7 * s, 0.35 * s), c * CF(math.cos(a) * 1.5 * s, -0.5 * s, math.sin(a) * 1.5 * s), Color3.fromRGB(230, 250, 255), M.Neon)
		crystal.CanCollide = false
	end
	light(core, 18, 1.6)
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = Color3.fromRGB(220, 245, 255)
	sparkles.Parent = core
end

function PIECES.Art(m, r: Room)
	local s = r.s
	local y = r.height * 0.55
	local colors = {
		{ Color3.fromRGB(255, 140, 60), Color3.fromRGB(60, 120, 220) },
		{ Color3.fromRGB(80, 200, 120), Color3.fromRGB(240, 220, 80) },
	}
	for i, z in { 0.45, -0.45 } do
		local c = r.cf * CF(r.hx - 0.15, y, z * r.hz) * FACE_LEFT
		box(m, V(3.4 * s, 2.6 * s, 0.25), c, GOLD, M.Metal)
		box(m, V(2.9 * s, 2.1 * s, 0.1), c * CF(0, 0, -0.12), colors[i][1])
		blob(m, V(1.4 * s, 1.4 * s, 0.1), c * CF(-0.4 * s, 0.2 * s, -0.16), colors[i][2])
		box(m, V(2.9 * s, 0.6 * s, 0.1), c * CF(0, -0.75 * s, -0.17), Color3.fromRGB(60, 160, 80))
		local spot = box(m, V(0.6 * s, 0.25, 0.25), c * CF(0, 1.6 * s, -0.4), INK, M.Metal)
		light(spot, 6, 0.7)
	end
end

function PIECES.Throne(m, r: Room)
	local s = r.s
	local c = r.cf * CF(-0.62 * r.hx, 0, 0.45 * r.hz) * FACE_FRONT
	local red = Color3.fromRGB(180, 20, 40)
	box(m, V(3.6 * s, 0.4 * s, 3.2 * s), c * CF(0, 0.2 * s, 0), red, M.Fabric)
	box(m, V(2.8 * s, 1.6 * s, 2.4 * s), c * CF(0, 1.2 * s, 0), GOLD, M.Foil)
	box(m, V(2.2 * s, 0.4 * s, 2 * s), c * CF(0, 2.2 * s, -0.1 * s), red, M.Fabric)
	box(m, V(2.8 * s, 4.4 * s, 0.6 * s), c * CF(0, 3.8 * s, 1 * s), GOLD, M.Foil)
	box(m, V(2 * s, 3.4 * s, 0.2), c * CF(0, 3.8 * s, 0.68 * s), red, M.Fabric)
	for _, x in { -1.3, 1.3 } do
		box(m, V(0.5 * s, 0.4 * s, 2.4 * s), c * CF(x * s, 2.9 * s, 0), GOLD, M.Foil)
		blob(m, V(0.6 * s, 0.6 * s, 0.6 * s), c * CF(x * s, 3.2 * s, -1.2 * s), Color3.fromRGB(255, 60, 90), M.Neon)
	end
	-- crown on top
	for i = -1, 1 do
		box(m, V(0.4 * s, 0.9 * s, 0.4 * s), c * CF(i * 0.8 * s, 6.4 * s, 1 * s), GOLD, M.Foil)
	end
	local gem = blob(m, V(0.6 * s, 0.6 * s, 0.6 * s), c * CF(0, 5.4 * s, 0.65 * s), Color3.fromRGB(60, 160, 255), M.Neon)
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = GOLD
	sparkles.Parent = gem
end

function PIECES.CashVault(m, r: Room)
	local s = r.s
	local c = r.cf * CF(-0.45 * r.hx, 0, -0.5 * r.hz)
	local cash = Color3.fromRGB(80, 190, 90)
	-- a pyramid of cash bundles
	for layer = 0, 3 do
		local n = 4 - layer
		for i = 0, n - 1 do
			for j = 0, n - 1 do
				local x = (i - (n - 1) / 2) * 0.8 * s
				local z = (j - (n - 1) / 2) * 1.3 * s
				box(m, V(0.75 * s, 0.4 * s, 1.25 * s), c * CF(x, 0.2 * s + layer * 0.42 * s, z), cash)
			end
		end
	end
	-- gold bars beside it
	for i = 0, 5 do
		local layer = if i < 3 then 0 elseif i < 5 then 1 else 2
		local x = (if i < 3 then i - 1 elseif i < 5 then i - 3.5 else 0) * 0.6 * s
		box(m, V(0.5 * s, 0.35 * s, 1 * s), c * CF(2.4 * s + x, 0.18 * s + layer * 0.37 * s, 0), GOLD, M.Foil)
	end
	local top = box(m, V(0.4, 0.4, 0.4), c * CF(0, 2.2 * s, 0), WHITE, M.SmoothPlastic, { Transparency = 1, CanCollide = false })
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = GOLD
	sparkles.Parent = top
end

-- Draws every owned furniture item into the room.
function Furniture.draw(m: Instance, interior, items: { [string]: boolean })
	local room: Room = {
		cf = interior.cf,
		hx = interior.hx,
		hz = interior.hz,
		height = interior.height,
		s = math.clamp(interior.hx / 13, 0.55, 1),
	}
	for id, owned in items do
		local draw = PIECES[id]
		if owned and draw then
			draw(m, room)
		end
	end
end

return Furniture
