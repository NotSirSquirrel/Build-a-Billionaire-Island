-- Models: a hand-designed, unmistakable model for every business.
-- Each generator gets (model, base, def, level) where base is the pad's top
-- centre with -Z facing the street, and returns the model's height.
-- More details appear as the business levels up.
local Build = require(script.Parent.Build)

local Models = {}

local V = Vector3.new
local CF = CFrame.new
local M = Enum.Material

local WHITE = Color3.fromRGB(255, 255, 255)
local INK = Color3.fromRGB(35, 30, 40)
local WOOD = Color3.fromRGB(185, 135, 85)
local DARK_WOOD = Color3.fromRGB(120, 80, 45)
local GLASS = Color3.fromRGB(150, 215, 255)
local GOLD = Color3.fromRGB(255, 200, 40)

---------------------------------------------------------------------------
-- primitives
---------------------------------------------------------------------------
local function box(m, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, extra: { [string]: any }?)
	local props = { Size = size, CFrame = cf, Color = color, Material = material or M.SmoothPlastic, Parent = m }
	if extra then
		for key, value in extra do
			props[key] = value
		end
	end
	return Build.part(props)
end

-- ellipsoid of any proportions (Ball parts must be uniform, a sphere mesh need not be)
local function blob(m, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
	local part = box(m, size, cf, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- vertical cylinder centred on cf
local function cyl(m, height: number, diameter: number, cf: CFrame, color: Color3, material: Enum.Material?, extra: { [string]: any }?)
	local part = box(m, V(height, diameter, diameter), cf * CFrame.Angles(0, 0, math.pi / 2), color, material, extra)
	part.Shape = Enum.PartType.Cylinder
	return part
end

-- a board with big text on its front (-Z) face
local function sign(m, size: Vector3, cf: CFrame, text: string, bg: Color3, fg: Color3, neon: boolean?)
	local part = box(m, size, cf, bg, if neon then M.Neon else M.SmoothPlastic)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = fg
	label.TextStrokeColor3 = INK
	label.TextStrokeTransparency = 0.4
	label.Text = text
	label.Parent = gui
	gui.Parent = part
	return part
end

-- striped awning hanging from cf (top-back centre) forward by depth, dropping by drop
local function awning(m, cf: CFrame, width: number, depth: number, drop: number, c1: Color3, c2: Color3, stripes: number)
	local angle = math.atan2(drop, depth)
	local length = math.sqrt(depth * depth + drop * drop)
	local w = width / stripes
	for i = 0, stripes - 1 do
		local x = -width / 2 + w / 2 + i * w
		box(m, V(w, 0.3, length), cf * CF(x, -drop / 2, -depth / 2) * CFrame.Angles(-angle, 0, 0), if i % 2 == 0 then c1 else c2, M.Fabric, { CanCollide = false })
		-- scalloped edge
		blob(m, V(w * 0.9, 0.9, 0.4), cf * CF(x, -drop - 0.3, -depth), if i % 2 == 0 then c1 else c2, M.Fabric).CanCollide = false
	end
end

local function windowStrip(m, cf: CFrame, width: number, height: number)
	box(m, V(width, height, 0.3), cf, GLASS, M.Glass, { Transparency = 0.15, Reflectance = 0.2, CanCollide = false })
	-- frame
	box(m, V(width + 0.4, 0.3, 0.4), cf * CF(0, height / 2, 0), WHITE)
	box(m, V(width + 0.4, 0.3, 0.4), cf * CF(0, -height / 2, 0), WHITE)
end

local function door(m, cf: CFrame, color: Color3)
	box(m, V(3.6, 6, 0.3), cf * CF(0, 3, 0), color)
	blob(m, V(0.4, 0.4, 0.4), cf * CF(1.2, 3, -0.2), GOLD)
end

local function cafeTable(m, cf: CFrame, umbrellaColor: Color3?)
	cyl(m, 0.3, 3.2, cf * CF(0, 2.6, 0), WHITE)
	cyl(m, 2.5, 0.4, cf * CF(0, 1.25, 0), INK)
	for _, x in { -2.2, 2.2 } do
		cyl(m, 1.6, 1.4, cf * CF(x, 0.8, 0), Color3.fromRGB(240, 240, 240))
	end
	if umbrellaColor then
		Build.umbrella(m, cf, umbrellaColor)
	end
end

local function torch(m, cf: CFrame)
	cyl(m, 6, 0.5, cf * CF(0, 3, 0), DARK_WOOD, M.Wood)
	local flame = blob(m, V(0.9, 1.4, 0.9), cf * CF(0, 6.4, 0), Color3.fromRGB(255, 150, 40), M.Neon)
	local fire = Instance.new("Fire")
	fire.Size = 2
	fire.Heat = 4
	fire.Parent = flame
end

local function surfboard(m, cf: CFrame, color: Color3, stripe: Color3)
	blob(m, V(1.8, 7, 0.35), cf, color)
	box(m, V(0.3, 6, 0.4), cf, stripe, M.SmoothPlastic, { CanCollide = false })
end

local function palm(m, cf: CFrame)
	Build.palmTree(m, cf, 12 + math.random() * 4)
end

-- standard shop box with door, windows and roof trim. Returns roof height.
local function shopBox(m, b: CFrame, width: number, height: number, depth: number, wall: Color3, trim: Color3, floors: number)
	for f = 0, floors - 1 do
		local y = f * height
		box(m, V(width, height, depth), b * CF(0, y + height / 2, 0), wall)
		if f == 0 then
			windowStrip(m, b * CF(-width / 4 - 1, y + height * 0.5, -depth / 2 - 0.15), width / 2 - 4, height * 0.45)
			windowStrip(m, b * CF(width / 4 + 1, y + height * 0.5, -depth / 2 - 0.15), width / 2 - 4, height * 0.45)
			door(m, b * CF(0, 0, -depth / 2 - 0.15), trim)
		else
			windowStrip(m, b * CF(0, y + height * 0.5, -depth / 2 - 0.15), width - 3, height * 0.45)
		end
		box(m, V(width + 0.6, 0.6, depth + 0.6), b * CF(0, y + height, 0), trim)
	end
	box(m, V(width + 0.2, 0.8, depth + 0.2), b * CF(0, 0.4, 0), trim)
	return floors * height
end

---------------------------------------------------------------------------
-- businesses
---------------------------------------------------------------------------
function Models.Lemonade(m, b, def, L)
	local yellow = Color3.fromRGB(255, 225, 50)
	local brown = Color3.fromRGB(110, 60, 20)
	-- wooden booth
	box(m, V(14, 9, 1), b * CF(0, 4.5, 3), WOOD, M.WoodPlanks)
	for _, x in { -6.5, 6.5 } do
		box(m, V(1, 9, 6), b * CF(x, 4.5, 0.5), WOOD, M.WoodPlanks)
	end
	-- yellow counter with sign
	box(m, V(14, 3.6, 1.6), b * CF(0, 1.8, -2.3), yellow)
	box(m, V(14.6, 0.4, 2.4), b * CF(0, 3.8, -2.3), WHITE)
	sign(m, V(11, 2.2, 0.2), b * CF(0, 1.9, -3.2), "LEMONADE", yellow, brown)
	-- posts + striped awning
	for _, x in { -6.8, 6.8 } do
		box(m, V(0.5, 7.4, 0.5), b * CF(x, 3.7, -3.4), WHITE)
	end
	awning(m, b * CF(0, 9.6, 3.5), 15, 7.5, 2.5, yellow, WHITE, 7)
	-- roof sign + giant lemon
	for _, x in { -4, 4 } do
		box(m, V(0.4, 2, 0.4), b * CF(x, 10, 3), WOOD)
	end
	sign(m, V(12, 3, 0.5), b * CF(0, 12, 3), "🍋 LEMONADE 🍋", yellow, brown)
	blob(m, V(6, 4.2, 4.2), b * CF(0, 16, 3), yellow)
	blob(m, V(1.2, 1.2, 1.2), b * CF(3, 16, 3), yellow)
	blob(m, V(1.2, 1.2, 1.2), b * CF(-3, 16, 3), yellow)
	box(m, V(2, 0.2, 1), b * CF(0.6, 18.2, 3) * CFrame.Angles(0, 0, math.rad(25)), Color3.fromRGB(70, 180, 60))
	-- pitcher, cups and a crate of lemons
	cyl(m, 2.4, 1.6, b * CF(-4, 5.2, -2.3), yellow, M.Glass, { Transparency = 0.25 })
	cyl(m, 0.3, 1.8, b * CF(-4, 6.5, -2.3), WHITE)
	for i = 0, 3 do
		cyl(m, 0.9, 0.7, b * CF(-1 + i * 1.3, 4.45, -2.6), WHITE)
		cyl(m, 0.2, 0.6, b * CF(-1 + i * 1.3, 4.85, -2.6), yellow)
	end
	box(m, V(3.2, 1.6, 2.4), b * CF(8.9, 0.8, -2), DARK_WOOD, M.WoodPlanks)
	for i = 0, 2 do
		blob(m, V(1.2, 0.9, 0.9), b * CF(8 + i * 0.9, 2, -2), yellow)
	end
	if L >= 3 then
		cafeTable(m, b * CF(-8.5, 0, -9), yellow)
	end
	if L >= 5 then
		cafeTable(m, b * CF(8.5, 0, -9), Color3.fromRGB(255, 150, 60))
		box(m, V(0.3, 3, 0.3), b * CF(-10, 1.5, -3), DARK_WOOD)
		sign(m, V(3, 2, 0.2), b * CF(-10, 3.5, -3), "FRESH!\n$1", INK, yellow)
	end
	if L >= 7 then
		-- lemon tree
		cyl(m, 6, 0.9, b * CF(-10, 3, 4), DARK_WOOD, M.Wood)
		blob(m, V(6, 5, 6), b * CF(-10, 7.5, 4), Color3.fromRGB(70, 175, 70), M.Grass)
		for i = 1, 5 do
			local a = i * 1.25
			blob(m, V(0.9, 0.7, 0.7), b * CF(-10 + math.cos(a) * 2.8, 7 + (i % 2), 4 + math.sin(a) * 2.8), yellow)
		end
	end
	return 18.5
end

function Models.SurfShack(m, b, def, L)
	local bamboo = Color3.fromRGB(205, 165, 95)
	local straw = Color3.fromRGB(230, 200, 110)
	-- bamboo hut
	box(m, V(14, 8, 10), b * CF(0, 4, 1), bamboo, M.Wood)
	for i = -3, 3 do
		cyl(m, 8, 0.6, b * CF(i * 2, 4, -4.1), Color3.fromRGB(180, 140, 75), M.Wood)
	end
	-- service window
	box(m, V(8, 3.5, 0.3), b * CF(0, 4.8, -4.4), INK)
	box(m, V(9, 0.4, 1.6), b * CF(0, 3, -4.8), DARK_WOOD, M.WoodPlanks)
	-- thatched A-frame roof
	for _, side in { -1, 1 } do
		box(m, V(17, 0.8, 7.5), b * CF(0, 10, 1 + side * 3) * CFrame.Angles(side * math.rad(35), 0, 0), straw, M.Fabric)
	end
	sign(m, V(11, 2.4, 0.3), b * CF(0, 7.6, -4.6), "🏄 SURF SHACK", Color3.fromRGB(30, 150, 230), WHITE)
	-- surfboards leaning on the front
	local colors = {
		{ Color3.fromRGB(255, 80, 80), WHITE },
		{ Color3.fromRGB(255, 220, 60), Color3.fromRGB(255, 120, 40) },
		{ Color3.fromRGB(60, 220, 230), WHITE },
		{ Color3.fromRGB(255, 120, 200), Color3.fromRGB(150, 60, 220) },
	}
	for i, x in { -7.5, -5.5, 5.5, 7.5 } do
		surfboard(m, b * CF(x, 3.6, -5.2) * CFrame.Angles(math.rad(-12), 0, 0), colors[i][1], colors[i][2])
	end
	torch(m, b * CF(-9.5, 0, -7))
	torch(m, b * CF(9.5, 0, -7))
	if L >= 3 then
		-- board rack
		box(m, V(0.5, 6, 0.5), b * CF(10, 3, 0), DARK_WOOD)
		box(m, V(0.5, 6, 0.5), b * CF(10, 3, 5), DARK_WOOD)
		for i = 0, 2 do
			box(m, V(1.6, 0.3, 7), b * CF(10, 1.5 + i * 1.8, 2.5), colors[i + 1][1])
		end
	end
	if L >= 5 then
		-- kayaks on the sand
		blob(m, V(2, 1, 9), b * CF(-10.5, 0.5, 2), Color3.fromRGB(255, 140, 30))
		blob(m, V(2, 1, 9), b * CF(-12.5, 0.5, 2), Color3.fromRGB(60, 200, 90))
	end
	if L >= 7 then
		sign(m, V(5, 2, 0.2), b * CF(-9.5, 8.5, -6.6), "SURF LESSONS", WHITE, Color3.fromRGB(30, 150, 230))
	end
	return 14
end

function Models.IceCream(m, b, def, L)
	local pink = Color3.fromRGB(255, 175, 210)
	local cone = Color3.fromRGB(225, 170, 95)
	local floors = if L >= 5 then 2 else 1
	local top = shopBox(m, b, 16, 8, 12, pink, WHITE, floors)
	awning(m, b * CF(0, 7.6, -6), 16, 3.5, 1.5, Color3.fromRGB(255, 110, 170), WHITE, 8)
	sign(m, V(12, 2.6, 0.3), b * CF(0, top + 1.8, -5.5), "🍦 ICE CREAM 🍦", WHITE, Color3.fromRGB(230, 60, 140))
	-- giant cone on the roof (stack of shrinking discs, point down)
	local coneBase = b * CF(0, top + 3.5, 1.5)
	for i = 0, 5 do
		cyl(m, 1.1, 1 + i * 0.8, coneBase * CF(0, i * 1.05, 0), cone, M.WoodPlanks)
	end
	local scoopY = 5 * 1.05 + 2.4
	blob(m, V(5.4, 4.4, 5.4), coneBase * CF(0, scoopY, 0), Color3.fromRGB(255, 140, 190))
	if L >= 3 then
		blob(m, V(4.6, 3.8, 4.6), coneBase * CF(0, scoopY + 3.2, 0), Color3.fromRGB(255, 250, 235))
	end
	blob(m, V(1.2, 1.2, 1.2), coneBase * CF(0, scoopY + (if L >= 3 then 5.4 else 2.6), 0), Color3.fromRGB(220, 20, 40))
	-- tables
	cafeTable(m, b * CF(-6, 0, -10), Color3.fromRGB(255, 120, 180))
	cafeTable(m, b * CF(6, 0, -10), Color3.fromRGB(120, 200, 255))
	if L >= 7 then
		-- ice cream cart
		box(m, V(4, 3, 2.5), b * CF(-10.5, 2, 0), WHITE)
		cyl(m, 1, 1.6, b * CF(-12, 0.5, -1.3), INK)
		Build.umbrella(m, b * CF(-10.5, 0, 0), pink)
	end
	return top + scoopY + 8
end

function Models.Cafe(m, b, def, L)
	local wall = Color3.fromRGB(255, 205, 130)
	local green = Color3.fromRGB(40, 150, 90)
	local floors = if L >= 5 then 2 else 1
	local top = shopBox(m, b, 16, 8, 10, wall, green, floors)
	awning(m, b * CF(0, 7.6, -5), 16, 3.5, 1.5, green, WHITE, 8)
	sign(m, V(12, 2.6, 0.3), b * CF(0, top + 1.8, -4.5), "☕ BEACH CAFE", green, WHITE)
	-- giant coffee cup with steam
	local cup = b * CF(0, top + 3.2, 1.5)
	cyl(m, 4, 5, cup * CF(0, 2, 0), WHITE)
	cyl(m, 0.2, 4.6, cup * CF(0, 4, 0), Color3.fromRGB(110, 60, 30))
	box(m, V(0.6, 2.4, 0.6), cup * CF(3.1, 2, 0), WHITE)
	box(m, V(1.2, 0.6, 0.6), cup * CF(2.7, 3.1, 0), WHITE)
	box(m, V(1.2, 0.6, 0.6), cup * CF(2.7, 0.9, 0), WHITE)
	cyl(m, 0.3, 6.5, cup * CF(0, 0.15, 0), WHITE)
	local steam = Instance.new("ParticleEmitter")
	steam.Color = ColorSequence.new(WHITE)
	steam.Transparency = NumberSequence.new(0.4, 1)
	steam.Size = NumberSequence.new(0.8, 2)
	steam.Speed = NumberRange.new(2, 3)
	steam.Lifetime = NumberRange.new(1.5)
	steam.Rate = 6
	steam.EmissionDirection = Enum.NormalId.Right -- cylinder's +X is world up
	steam.Parent = cyl(m, 0.1, 3, cup * CF(0, 4.2, 0), WHITE, M.SmoothPlastic, { Transparency = 1, CanCollide = false })
	-- wooden terrace with tables
	box(m, V(22, 0.4, 7), b * CF(0, 0.2, -8.5), WOOD, M.WoodPlanks)
	cafeTable(m, b * CF(-6.5, 0.4, -8.5), nil)
	cafeTable(m, b * CF(6.5, 0.4, -8.5), nil)
	if L >= 3 then
		cafeTable(m, b * CF(0, 0.4, -9), green)
	end
	if L >= 7 then
		box(m, V(0.3, 3, 0.3), b * CF(10, 1.5, -5.5), DARK_WOOD)
		sign(m, V(3, 2.4, 0.2), b * CF(10, 3.8, -5.5), "MENU\nCoffee $2", INK, WHITE)
	end
	return top + 10
end

function Models.Souvenir(m, b, def, L)
	local wall = Color3.fromRGB(120, 225, 165)
	local trim = Color3.fromRGB(30, 120, 90)
	local floors = if L >= 5 then 2 else 1
	local top = shopBox(m, b, 16, 8, 11, wall, trim, floors)
	awning(m, b * CF(0, 7.6, -5.5), 16, 3.5, 1.5, Color3.fromRGB(255, 120, 80), WHITE, 8)
	sign(m, V(13, 2.6, 0.3), b * CF(0, top + 1.8, -5), "🎁 SOUVENIRS", WHITE, trim)
	sign(m, V(10, 4, 0.4), b * CF(0, top + 5, 2), "I ❤ ISLAND", Color3.fromRGB(255, 80, 110), WHITE)
	-- postcard rack
	cyl(m, 4.5, 0.4, b * CF(-9.5, 2.25, -6), INK)
	for i = 0, 2 do
		for j = 0, 1 do
			box(m, V(1.1, 1.4, 0.15), b * CF(-10 + j * 1.2, 2.2 + i * 1.5, -6.3), Color3.fromHSV((i * 2 + j) / 6, 0.6, 1))
		end
	end
	-- beach balls
	for i, c in { Color3.fromRGB(255, 60, 60), Color3.fromRGB(60, 140, 255), Color3.fromRGB(255, 210, 40) } do
		local ballPart = box(m, V(1.8, 1.8, 1.8), b * CF(7 + i * 1.5, 0.9, -7), c)
		ballPart.Shape = Enum.PartType.Ball
	end
	if L >= 3 then
		-- T-shirts on a rail
		box(m, V(7, 0.3, 0.3), b * CF(-8.5, 6, -7.5), INK)
		for i = 0, 2 do
			local c = Color3.fromHSV(i / 3 + 0.1, 0.7, 1)
			box(m, V(1.8, 2.2, 0.2), b * CF(-11 + i * 2.4, 4.6, -7.5), c)
			box(m, V(3, 0.8, 0.2), b * CF(-11 + i * 2.4, 5.4, -7.5), c)
		end
	end
	if L >= 7 then
		-- straw hat stand
		cyl(m, 3, 0.3, b * CF(10, 1.5, 0), INK)
		cyl(m, 0.2, 3, b * CF(10, 3.1, 0), Color3.fromRGB(235, 205, 120))
		cyl(m, 0.8, 1.6, b * CF(10, 3.5, 0), Color3.fromRGB(235, 205, 120))
	end
	return top + 8
end

function Models.Seafood(m, b, def, L)
	local wall = Color3.fromRGB(80, 140, 255)
	local floors = if L >= 5 then 2 else 1
	local top = shopBox(m, b, 18, 9, 13, wall, WHITE, floors)
	awning(m, b * CF(0, 8.6, -6.5), 18, 3.5, 1.5, Color3.fromRGB(30, 70, 180), WHITE, 9)
	sign(m, V(13, 2.6, 0.3), b * CF(0, top + 1.8, -6), "🦞 SEAFOOD", WHITE, Color3.fromRGB(30, 70, 180))
	-- giant fish on the roof
	local fish = b * CF(0, top + 6, 2)
	local orange = Color3.fromRGB(255, 140, 50)
	blob(m, V(10, 4.5, 2.6), fish, orange)
	box(m, V(3, 4, 0.6), fish * CF(-5.8, 0, 0) * CFrame.Angles(0, 0, math.rad(45)), orange)
	box(m, V(2.5, 1.4, 0.4), fish * CF(0, 2.4, 0) * CFrame.Angles(0, 0, math.rad(-15)), orange)
	blob(m, V(1, 1, 2.8), fish * CF(3.4, 0.6, 0), WHITE)
	blob(m, V(0.5, 0.5, 2.9), fish * CF(3.5, 0.6, 0), INK)
	box(m, V(0.6, 3, 0.6), b * CF(0, top + 2.2, 2), INK)
	-- barrels + a lobster
	for i = 0, 1 do
		cyl(m, 2.4, 2, b * CF(-10 + i * 2.2, 1.2, -5), DARK_WOOD, M.Wood)
	end
	local red = Color3.fromRGB(220, 40, 30)
	blob(m, V(1.4, 1.2, 2.6), b * CF(-9, 3.1, -5), red)
	blob(m, V(0.9, 0.7, 1), b * CF(-9.8, 3.2, -6.5), red)
	blob(m, V(0.9, 0.7, 1), b * CF(-8.2, 3.2, -6.5), red)
	cafeTable(m, b * CF(-4, 0, -11), Color3.fromRGB(30, 70, 180))
	cafeTable(m, b * CF(5, 0, -11), WHITE)
	if L >= 7 then
		-- anchor
		box(m, V(0.6, 4, 0.6), b * CF(10.5, 2.4, -5), INK, M.Metal)
		box(m, V(3, 0.6, 0.6), b * CF(10.5, 3.8, -5), INK, M.Metal)
		box(m, V(3.4, 0.6, 0.6), b * CF(10.5, 0.6, -5), INK, M.Metal)
	end
	return top + 10
end

function Models.Hotel(m, b, def, L)
	local floors = 3 + L
	local fh = 6.5
	local wall = def.color
	local accent = def.accent
	box(m, V(18, 1, 16), b * CF(0, 0.5, 0), accent)
	for f = 0, floors - 1 do
		local y = 1 + f * fh
		box(m, V(16, fh, 14), b * CF(0, y + fh / 2, 0), wall)
		if f > 0 then
			-- balconies
			for _, x in { -4, 4 } do
				box(m, V(6, 0.4, 2), b * CF(x, y + 0.2, -8), WHITE)
				box(m, V(6, 1.6, 0.2), b * CF(x, y + 1, -9), GLASS, M.Glass, { Transparency = 0.4 })
				box(m, V(5, 3.4, 0.3), b * CF(x, y + 2.6, -7.1), GLASS, M.Glass, { Transparency = 0.15, Reflectance = 0.2 })
			end
		end
	end
	local top = 1 + floors * fh
	box(m, V(17, 1, 15), b * CF(0, top + 0.5, 0), accent)
	-- entrance: canopy, red carpet, stars
	box(m, V(8, 0.6, 5), b * CF(0, 5.5, -9.5), accent)
	for _, x in { -3.6, 3.6 } do
		cyl(m, 5, 0.4, b * CF(x, 3, -11.6), GOLD, M.Metal)
	end
	box(m, V(4, 0.1, 9), b * CF(0, 1.05, -11), Color3.fromRGB(200, 20, 40), M.Fabric)
	door(m, b * CF(0, 1, -7.15), GOLD)
	sign(m, V(7, 1.4, 0.2), b * CF(0, 6.6, -12), "★★★★★", accent, GOLD)
	-- tall vertical neon HOTEL sign on the corner
	local signHeight = math.min(top - 6, 20)
	sign(m, V(2.6, signHeight, 1), b * CF(-9.2, 6 + signHeight / 2, -6), "H\nO\nT\nE\nL", Color3.fromRGB(255, 70, 90), WHITE, true)
	if L >= 6 then
		-- rooftop pool
		box(m, V(10, 0.4, 6), b * CF(0, top + 1.2, 1), Color3.fromRGB(60, 200, 255), M.Glass, { Transparency = 0.2 })
		Build.umbrella(m, b * CF(6, top + 1, -4), Color3.fromRGB(255, 90, 90))
	end
	return top + 4
end

function Models.Marina(m, b, def, L)
	local navy = def.accent
	local top = shopBox(m, b * CF(0, 0, 5), 20, 8, 10, WHITE, navy, if L >= 5 then 2 else 1)
	sign(m, V(14, 2.6, 0.3), b * CF(0, top + 1.8, 0), "⚓ YACHT MARINA", navy, WHITE)
	-- water basin with piers and boats
	box(m, V(24, 0.3, 11), b * CF(0, 0.15, -6), Color3.fromRGB(50, 170, 230), M.Glass, { Transparency = 0.1 })
	for i, x in { -8, 0, 8 } do
		box(m, V(2.4, 0.5, 10), b * CF(x, 0.6, -6), WOOD, M.WoodPlanks)
		if i <= math.min(3, 1 + L // 3) then
			local boat = b * CF(x + 3.6, 0.9, -6)
			blob(m, V(2.6, 1.6, 8), boat, WHITE)
			box(m, V(2, 1.4, 3), boat * CF(0, 1.2, 0.5), WHITE)
			box(m, V(2.1, 0.6, 2), boat * CF(0, 1.3, -0.5), navy, M.Glass)
		end
	end
	if L >= 5 then
		-- lighthouse
		for i = 0, 5 do
			cyl(m, 2, 3.4 - i * 0.25, b * CF(11, 1 + i * 2, 6), if i % 2 == 0 then Color3.fromRGB(230, 40, 40) else WHITE)
		end
		blob(m, V(2.2, 2.2, 2.2), b * CF(11, 13.5, 6), Color3.fromRGB(255, 240, 150), M.Neon)
	end
	return top + 6
end

function Models.Resort(m, b, def, L)
	local wall = def.color
	local accent = def.accent
	local floors = 1 + L // 3
	local fh = 6
	-- U-shaped wings around a pool
	for f = 0, floors - 1 do
		local y = f * fh
		box(m, V(24, fh, 6), b * CF(0, y + fh / 2, 7), wall)
		box(m, V(5, fh, 10), b * CF(-9.5, y + fh / 2, -1), wall)
		box(m, V(5, fh, 10), b * CF(9.5, y + fh / 2, -1), wall)
		box(m, V(20, 2.6, 0.3), b * CF(0, y + fh / 2 + 0.4, 3.9), GLASS, M.Glass, { Transparency = 0.15 })
		box(m, V(24.6, 0.5, 6.6), b * CF(0, y + fh, 7), accent)
	end
	local top = floors * fh
	sign(m, V(14, 2.8, 0.3), b * CF(0, top + 1.9, 4.2), "🌺 LUXURY RESORT", accent, WHITE)
	-- pool, loungers, cabana
	box(m, V(13, 0.4, 7), b * CF(0, 0.2, -1), Color3.fromRGB(240, 240, 240))
	box(m, V(12, 0.45, 6), b * CF(0, 0.25, -1), Color3.fromRGB(60, 210, 255), M.Glass, { Transparency = 0.15 })
	for i = 0, 2 do
		box(m, V(1.6, 0.4, 3.6), b * CF(-4 + i * 4, 0.9, -7.5) * CFrame.Angles(math.rad(15), 0, 0), WHITE)
	end
	Build.umbrella(m, b * CF(-6, 0, -9.5), accent)
	if L >= 4 then
		palm(m, b * CF(10, 0, -9))
	end
	if L >= 7 then
		-- waterslide: a spiral of tilted segments into the pool
		for i = 0, 7 do
			local a = i * 0.8
			box(m, V(2.4, 0.4, 3), b * CF(4 + math.cos(a) * 2.5, 9 - i, 1 + math.sin(a) * 2.5) * CFrame.Angles(math.rad(-20), a, 0), Color3.fromRGB(255, 220, 40))
		end
	end
	return top + 6
end

function Models.Casino(m, b, def, L)
	local gold = def.color
	local red = def.accent
	local floors = 2 + L
	local fh = 6
	box(m, V(19, 1, 17), b * CF(0, 0.5, 0), red)
	for f = 0, floors - 1 do
		local y = 1 + f * fh
		box(m, V(16, fh, 14), b * CF(0, y + fh / 2, 0), gold, M.Metal)
		box(m, V(14, 2.6, 0.3), b * CF(0, y + fh / 2 + 0.4, -7.1), Color3.fromRGB(255, 240, 180), M.Glass, { Reflectance = 0.3 })
	end
	local top = 1 + floors * fh
	-- neon CASINO sign framed by marquee lights
	local signCf = b * CF(0, 8, -7.8)
	sign(m, V(14, 3.4, 0.4), signCf, "🎰 CASINO 🎰", red, Color3.fromRGB(255, 230, 90), true)
	for i = 0, 7 do
		blob(m, V(0.7, 0.7, 0.7), signCf * CF(-7 + i * 2, 2.1, -0.2), WHITE, M.Neon)
		blob(m, V(0.7, 0.7, 0.7), signCf * CF(-7 + i * 2, -2.1, -0.2), WHITE, M.Neon)
	end
	box(m, V(4, 0.1, 10), b * CF(0, 1.05, -12), Color3.fromRGB(200, 20, 40), M.Fabric)
	door(m, b * CF(0, 1, -7.15), red)
	-- stacks of poker chips
	for i, c in { red, INK, Color3.fromRGB(30, 90, 220) } do
		for h = 0, 2 + i do
			cyl(m, 0.4, 2, b * CF(6 + i * 1.2, 1.2 + h * 0.42, -12), c)
		end
	end
	-- giant dice on the roof
	local function dice(cf: CFrame, faces: number)
		box(m, V(5, 5, 5), cf, WHITE)
		for i = 1, faces do
			blob(m, V(0.9, 0.9, 0.3), cf * CF(-1.5 + ((i - 1) % 3) * 1.5, 1.2 - ((i - 1) // 3) * 2.4, -2.55), red)
		end
	end
	dice(b * CF(-3, top + 2.5, 0) * CFrame.Angles(0, math.rad(15), 0), 5)
	dice(b * CF(3.5, top + 2.5, 1) * CFrame.Angles(0, math.rad(-20), 0), 3)
	return top + 6
end

function Models.SkyLounge(m, b, def, L)
	local purple = def.color
	local floors = 2 + L
	local fh = 6
	box(m, V(16, 1, 16), b * CF(0, 0.5, 0), INK)
	for f = 0, floors - 1 do
		local y = 1 + f * fh
		box(m, V(12, fh, 12), b * CF(0, y + fh / 2, 0), purple, M.Glass, { Transparency = 0.1, Reflectance = 0.25 })
		box(m, V(12.4, 0.4, 12.4), b * CF(0, y + fh, 0), Color3.fromRGB(255, 220, 255), M.Neon)
	end
	local top = 1 + floors * fh
	-- flying-saucer lounge with a glass dome
	cyl(m, 2, 22, b * CF(0, top + 1, 0), WHITE)
	cyl(m, 0.4, 22.4, b * CF(0, top - 0.2, 0), Color3.fromRGB(255, 120, 255), M.Neon)
	blob(m, V(14, 8, 14), b * CF(0, top + 2, 0), Color3.fromRGB(200, 170, 255), M.Glass).Transparency = 0.5
	sign(m, V(8, 3, 0.4), b * CF(0, 6, -6.3), "👑 VIP", INK, GOLD, false)
	-- velvet ropes
	for _, x in { -4, -1.5, 1.5, 4 } do
		cyl(m, 2.6, 0.4, b * CF(x, 1.3, -10), GOLD, M.Metal)
	end
	box(m, V(2.4, 0.3, 0.3), b * CF(-2.75, 2.2, -10), Color3.fromRGB(180, 0, 40), M.Fabric)
	box(m, V(2.4, 0.3, 0.3), b * CF(2.75, 2.2, -10), Color3.fromRGB(180, 0, 40), M.Fabric)
	door(m, b * CF(0, 1, -6.15), GOLD)
	return top + 8
end

function Models.Mansion(m, b, def, L)
	local _, height = Build.building(def, L, b, m)
	-- gold gates + fountain in front
	for _, x in { -8, 8 } do
		box(m, V(1.4, 5, 1.4), b * CF(x, 2.5, -14), WHITE, M.Marble)
		blob(m, V(1.6, 1.6, 1.6), b * CF(x, 5.6, -14), GOLD, M.Metal)
	end
	for i = -3, 3 do
		box(m, V(0.3, 4, 0.3), b * CF(i * 1.8 + (if i < 0 then -1 else 1) * 1.2, 2, -14), GOLD, M.Metal)
	end
	return height
end
Models.GoldMansion = Models.Mansion

---------------------------------------------------------------------------
-- entry point
---------------------------------------------------------------------------
function Models.building(def, level: number, base: CFrame): (Model, number)
	local generator = Models[def.id]
	if not generator then
		return Build.building(def, level, base)
	end
	local model = Instance.new("Model")
	model.Name = def.id
	local height = generator(model, base, def, level)
	if level >= 10 then
		-- max level: golden sparkles
		local emitter = Instance.new("ParticleEmitter")
		emitter.Color = ColorSequence.new(GOLD)
		emitter.LightEmission = 1
		emitter.Size = NumberSequence.new(0.6, 0)
		emitter.Lifetime = NumberRange.new(1.5)
		emitter.Rate = 15
		emitter.Speed = NumberRange.new(1, 3)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Parent = box(model, V(14, 1, 14), base * CF(0, height * 0.6, 0), GOLD, M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false })
	end
	return model, height
end

-- shared primitives for other generators (House.luau)
Models.prim = {
	box = box,
	blob = blob,
	cyl = cyl,
	sign = sign,
	awning = awning,
	windowStrip = windowStrip,
	door = door,
	cafeTable = cafeTable,
	torch = torch,
	palm = palm,
}

return Models
