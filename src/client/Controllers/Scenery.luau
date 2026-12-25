-- The scrapyard and the garage, painted in layers: a hazy background, junk in the middle,
-- the floor where the action is, and dark shapes close to the camera.
-- Built on each player's own device, so everyone can fight at the same time.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)
local Paint = require(script.Parent.Paint)

local Scenery = {
	ARENA = CFrame.new(0, 0, 0),
	GARAGE = CFrame.new(600, 0, 0),
}

local rgb = Color3.fromHex
local INK, VIOLET = rgb("2b2138"), rgb("3b2a5c")
local ORANGE, YELLOW, RED, TEAL, GREEN = rgb("f0801a"), rgb("ffbe1a"), rgb("d8321f"), rgb("3aa79c"), rgb("8aa82c")
local CARD, CARD_DARK, STEEL, CREAM = rgb("d99a52"), rgb("a8642e"), rgb("a5adc4"), rgb("f3e6cc")

local function canvas(parent: Instance, name: string)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return Paint.new(model), model
end

-- A surface with a smooth colour run, for walls, sky and light on the floor.
-- stops = { position, colour, transparency, ... } from left to right, turned by rotation
local function gradient(parent: Instance, cf: CFrame, w: number, h: number, rotation: number, stops: { any })
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(w, h, 0.05)
	part.CFrame = cf
	part.Parent = parent
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Back -- the side that looks at the camera
	surface.LightInfluence = 0
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	surface.CanvasSize = Vector2.new(200, 200)
	surface.Parent = part
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.Parent = surface
	local colors, clear = {}, {}
	for i = 1, #stops, 3 do
		table.insert(colors, ColorSequenceKeypoint.new(stops[i], stops[i + 1]))
		table.insert(clear, NumberSequenceKeypoint.new(stops[i], stops[i + 2]))
	end
	local run = Instance.new("UIGradient")
	run.Rotation = rotation
	run.Color = ColorSequence.new(colors)
	run.Transparency = NumberSequence.new(clear)
	run.Parent = frame
end

-- Darker towards the sides, warm in the middle, like a spotlight on the floor
local function floorLight(parent: Instance, at: CFrame, width: number)
	local flat = at * CFrame.new(0, 0.02, 2) * CFrame.Angles(-math.pi / 2, 0, 0)
	gradient(parent, flat, width, 80, 0, {
		0, VIOLET, 0.25,
		0.3, VIOLET, 0.85,
		0.5, rgb("ffe9b0"), 0.75,
		0.7, VIOLET, 0.85,
		1, VIOLET, 0.25,
	})
end

---------------------------------------------------------------- junk

local function bin(c, x, y, color)
	c:poly({ -1.5, 0, 1.4, 0, 1.8, 3.7, -1.8, 3.7 }, 3, color, { x = x, y = y, contrast = 0.5 })
	c:poly({ -2.1, 3.6, 2.1, 3.5, 2, 4.1, -2, 4.2 }, 3.2, color, { x = x, y = y, tone = 0.2 })
end

local function sack(c, x, y)
	c:poly({ -1.6, 0, 1.5, 0, 1.8, 1.2, 1, 2.3, 0.3, 2.5, 0.9, 3.3, 0.1, 2.9, -0.5, 3.5, -0.4, 2.5, -1.3, 2.1, -1.8, 1 }, 2.6, rgb("4a4358"), { x = x, y = y, contrast = 0.55 })
end

local function carton(c, x, y, w, h, color, turn)
	c:poly({ -w / 2, 0, w / 2, 0, w / 2, h, -w / 2, h }, 3.4, color or CARD, { x = x, y = y, contrast = 0.45, turn = turn })
	c:box(x, y + h * 0.5, w * 0.16, h * 0.98, 3.6, Paint.shade(color or CARD, 0.35), turn)
end

local function drum(c, x, y, color)
	c:poly({ -1.4, 0, 1.4, 0, 1.4, 3.8, -1.4, 3.8 }, 2.8, color, { x = x, y = y, contrast = 0.55 })
	c:box(x, y + 1.3, 3, 0.25, 3, Paint.shade(color, -0.4))
	c:box(x, y + 2.6, 3, 0.25, 3, Paint.shade(color, -0.4))
end

local function tyres(c, x, y, count)
	for i = 0, count - 1 do
		c:poly({ -1.8, 0, 1.8, 0, 2, 0.45, 1.8, 0.95, -1.8, 0.95, -2, 0.45 }, 3, rgb("3a3048"), { x = x + math.sin(i * 7) * 0.25, y = y + i * 0.95, contrast = 0.5 })
	end
end

local function deadCar(c, x, y, color)
	c:poly({ -5.5, 0.6, 5.4, 0.5, 5.7, 2, 3.2, 2.6, 1.6, 4.3, -2.4, 4.4, -4, 2.7, -5.6, 2.4 }, 3.5, color, { x = x, y = y, contrast = 0.55 })
	c:poly({ -2, 2.7, 1.9, 2.6, 1.1, 3.8, -1.7, 3.9 }, 3.7, VIOLET, { x = x, y = y, contrast = 0.4 })
	c:disc(x - 3.2, y + 0.7, 2.2, 3.8, INK)
	c:disc(x + 3.2, y + 0.7, 2.2, 3.8, INK)
end

-- a raccoon looking over the fence, simple because it stays out of focus
local function fan(c, x, y, shirt: Color3)
	c:poly({ -1.3, 0, 1.3, 0, 1, 2, -1, 2 }, 1.4, shirt, { x = x, y = y, contrast = 0.3 })
	c:poly({ -1.8, 2.5, -1, 1.8, 1, 1.8, 1.8, 2.5, 1.5, 3.4, 1.5, 4.5, 0.8, 3.9, -0.8, 3.9, -1.5, 4.5, -1.5, 3.4 }, 1.6, rgb("8d86a0"), { x = x, y = y, contrast = 0.3 })
	c:poly({ -1.7, 2.6, -0.3, 2.4, 0.3, 2.4, 1.7, 2.6, 1.4, 3.2, 0, 3, -1.4, 3.2 }, 1.8, rgb("352a45"), { x = x, y = y, contrast = 0.1 })
	for _, side in { -0.7, 0.7 } do
		c:box(x + side, y + 2.8, 0.42, 0.26, 1.95, CREAM, side * -14)
	end
	c:poly({ -0.5, 1.9, 0.5, 1.9, 0.35, 2.45, -0.35, 2.45 }, 1.9, CREAM, { x = x, y = y, contrast = 0.1 })
end

---------------------------------------------------------------- shared floor and light

-- Slabs that run away from the camera, each in its own shade
local function floor(parent: Instance, at: CFrame, color: Color3, width: number, count: number, back: number, front: number)
	local c = canvas(parent, "Floor")
	local depth = front - back
	for i = 0, count - 1 do
		local w = width / count
		local x = -width / 2 + (i + 0.5) * w
		c.at = at * CFrame.new(x, -1, (front + back) / 2)
		local tone = math.sin(i * 12.9) * 0.16
		local part = c:add(Instance.new("Part"), Vector3.new(w - 0.14, 2, depth), CFrame.identity, Paint.shade(color, tone))
		part.CanCollide = true
		-- one joint across every slab, at a different place
		c.at = at * CFrame.new(x, 0.005, back + depth * (0.3 + (i * 0.37) % 0.5))
		c:add(Instance.new("Part"), Vector3.new(w, 0.02, 0.16), CFrame.identity, Paint.shade(color, -0.65))
	end
	c.at = at * CFrame.new(0, -1.1, (front + back) / 2)
	c:add(Instance.new("Part"), Vector3.new(width, 2, depth), CFrame.identity, Paint.shade(color, -0.75))
	c.at = at
	return c
end

-- Paints flat on the floor
local function onFloor(c, at: CFrame, x: number, z: number, turn: number)
	c.at = at * CFrame.new(x, 0.03, z) * CFrame.Angles(0, math.rad(turn), 0) * CFrame.Angles(-math.pi / 2, 0, 0)
end

local function newspaper(c, at, x, z, turn)
	onFloor(c, at, x, z, turn)
	c:poly({ -1.6, -1, 1.5, -1.1, 1.6, 0.9, -1.4, 1.1 }, 0.04, CREAM, { contrast = 0.25 })
	for i = 0, 3 do
		c:box(-0.7, 0.6 - i * 0.4, 1.2, 0.14, 0.09, rgb("a79c94"))
		c:box(0.75, 0.6 - i * 0.4, 1.1, 0.14, 0.09, rgb("a79c94"))
	end
end

local blur
function Scenery.setLight()
	Lighting.Ambient = rgb("c9bccb")
	Lighting.OutdoorAmbient = rgb("d2c6cc")
	Lighting.Brightness = 1
	Lighting.ShadowSoftness = 0.5
	blur = Instance.new("DepthOfFieldEffect")
	blur.FarIntensity = 1
	blur.NearIntensity = 0.9
	blur.InFocusRadius = 6
	blur.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.3
	bloom.Size = 24
	bloom.Threshold = 1.3
	bloom.Parent = Lighting
	local tint = Instance.new("ColorCorrectionEffect")
	tint.TintColor = rgb("fff4e4")
	tint.Contrast = 0.08
	tint.Saturation = 0.12
	tint.Parent = Lighting
end

-- keeps the cars sharp and everything in front and behind soft
function Scenery.focus(distance: number)
	blur.FocusDistance = distance
end

---------------------------------------------------------------- arena

function Scenery.buildArena(parent: Instance)
	local folder = Instance.new("Model")
	folder.Name = "Arena"
	folder.Parent = parent
	local at = Scenery.ARENA

	-- sky and far away shapes, pale so they look distant
	local c = canvas(folder, "Far")
	c.at = at * CFrame.new(0, 0, -150)
	gradient(folder, c.at * CFrame.new(0, 50, 0), 440, 130, 90, { 0, rgb("6fb7c9"), 0, 0.55, rgb("cfe3cf"), 0, 0.8, rgb("ffe2a8"), 0, 1, rgb("ffc987"), 0 })
	c:gem(48, 40, 11, 12, 3, rgb("fff6d2"), 0.1)
	c.at = at * CFrame.new(0, 0, -120)
	for i, h in { 26, 38, 20, 44, 30, 16, 35, 50, 24, 40, 22, 33, 18, 29 } do
		local x = -118 + i * 16
		c:poly({ -7, 0, 7, 0, 7, h, 2, h + 3, 1, h, -7, h - 2 }, 3, rgb("a9cbd0"), { x = x, contrast = 0.12 })
	end
	c.at = at * CFrame.new(0, 0, -85)
	-- bridge
	c:poly({ -130, 17, 130, 21, 130, 24, -130, 20 }, 3, rgb("7fa9b4"), { contrast = 0.15 })
	for _, x in { -62, -8, 52 } do
		c:poly({ x - 3, 0, x + 3, 0, x + 2, 36, x - 2, 36 }, 4, rgb("7fa9b4"), { contrast = 0.2 })
	end
	-- river and far bank
	c.at = at * CFrame.new(0, -1.4, -70)
	c:add(Instance.new("Part"), Vector3.new(300, 1, 110), CFrame.identity, rgb("9fd0cf"))
	c.at = at * CFrame.new(0, 0, -46)
	for i, color in { TEAL, ORANGE, rgb("7a6bb0"), GREEN, RED, TEAL, YELLOW, rgb("7a6bb0"), ORANGE, TEAL } do
		local x = -72 + i * 13.4
		local soft = color:Lerp(rgb("d8d8c4"), 0.45)
		c:poly({ -6, 0, 6, 0, 6, 5, -6, 5 }, 5, soft, { x = x, contrast = 0.25 })
		if i % 3 ~= 0 then
			c:poly({ -6, 5, 6, 5, 6, 10, -6, 10 }, 5, soft, { x = x + 1.5, contrast = 0.25, tone = 0.1 })
		end
	end

	-- junk behind the fight
	c = canvas(folder, "Junk")
	c.at = at * CFrame.new(0, 0, -20)
	deadCar(c, -24, 0, TEAL)
	deadCar(c, -23, 4.2, YELLOW)
	carton(c, -36, 0, 7, 8, CARD)
	drum(c, -13.5, 0, RED)
	drum(c, -10.2, 0, rgb("5a76b8"))
	tyres(c, 13, 0, 4)
	bin(c, 18.5, 0, rgb("35a06a"))
	sack(c, 18.5, 4)
	deadCar(c, 28, 0, rgb("c4568a"))
	carton(c, 38, 0, 8, 6, CARD_DARK)
	carton(c, 37, 6, 5, 4.4, CARD, 4)
	c.at = at * CFrame.new(0, 0, -15)
	c:box(0, 1.6, 21, 0.5, 0.6, rgb("8a5a3a"), 0.6)
	c:box(0, 2.9, 21, 0.5, 0.6, rgb("9c6842"), -0.5)
	for i = -2, 2 do
		c:box(i * 4.9, 1.8, 0.6, 3.8, 0.8, rgb("7a4c34"), i * 1.5)
	end
	local fans = {}
	for i, color in { RED, TEAL, YELLOW, rgb("7a6bb0"), GREEN } do
		local group, model = canvas(folder, "Fan")
		group.at = at * CFrame.new(-12 + i * 4 + math.sin(i * 5), 0.9, -17)
		fan(group, 0, 0, color)
		table.insert(fans, { model = model, pivot = model:GetPivot(), phase = i * 1.7 })
	end

	-- soft light between the junk and the far bank
	gradient(folder, at * CFrame.new(0, 14, -30), 220, 30, 90, { 0, rgb("ffe9c0"), 1, 0.7, rgb("ffe9c0"), 0.45, 1, rgb("ffe9c0"), 0.15 })
	floorLight(folder, at, 130)

	-- the floor
	c = floor(folder, at, rgb("d3ab7c"), 130, 17, -40, 45)
	newspaper(c, at, -9, 2.6, 14)
	newspaper(c, at, 14, -4, -25)
	newspaper(c, at, 3, -9, 50)
	for _, x in { -1.1, 1.1 } do
		onFloor(c, at, x, -13, 0)
		c:poly({ -0.4, -58, 0.4, -58, 0.4, 26, -0.4, 26 }, 0.03, rgb("fff0c8"), { contrast = 0.15 })
	end
	onFloor(c, at, -19, -1, 0)
	c:poly({ -3, -0.8, 0, -1.6, 3.2, -0.9, 3, 0.8, 0.4, 1.5, -2.4, 1 }, 0.04, rgb("b98f6a"), { contrast = 0.2 })

	-- dark shapes close to the camera
	c = canvas(folder, "Front")
	c.at = at * CFrame.new(0, -3.4, 15)
	for _, side in { -1, 1 } do
		c:poly({ side * 12, 0, side * 16, 0, side * 15.5, 3.4, side * 12.5, 3 }, 2, VIOLET, { contrast = 0.35 })
		c:poly({ side * 15, 0, side * 27, 0, side * 27, 6.6, side * 21, 6.4, side * 20.4, 4.6, side * 16, 4.4 }, 2.4, rgb("33244f"), { contrast = 0.35 })
		c:poly({ side * 26, 0, side * 44, 0, side * 44, 13, side * 31, 12, side * 30, 8, side * 26, 8 }, 2.6, INK, { contrast = 0.35 })
	end

	-- the closing walls: bales of pressed scrap on a hazard plate
	local walls = {}
	for _, side in { -1, 1 } do
		local wall, model = canvas(folder, "Wall")
		wall.at = at * CFrame.new(side * BattleSim.ARENA_HALF, 0, 0)
		local colors = { ORANGE, CARD, rgb("e0963c"), CARD_DARK, YELLOW }
		for i = 0, 4 do
			local y, o = i * 3.1, math.sin(i * 4 + side) * 0.25
			wall:poly({ side * 0.6 + o, y, side * 6 + o, y, side * 6.1 + o, y + 3, side * 0.5 + o, y + 3.05 }, 9, colors[i + 1], { contrast = 0.6 })
			wall:box(side * 2.6 + o, y + 1.5, 0.35, 3, 9.2, STEEL)
		end
		wall:stripes(side * 0.35, 7.7, 15.4, 0.7, 9.4, YELLOW, INK, 90)
		sack(wall, side * 3.4, 15.5)
		-- steel teeth, so nobody wants to touch it
		for i = 0, 6 do
			local y = 0.4 + i * 2.1
			wall:poly({ side * 0.3, y, side * -1.5, y + 0.9, side * 0.3, y + 1.8 }, 6, STEEL, { contrast = 0.7 })
		end
		wall.at *= CFrame.new(side * 9, 6, 0)
		wall:box(0, 0, 8, 1.6, 3, STEEL)
		wall:box(side * 4, 0, 3, 3, 4, rgb("5a5570"))
		walls[side] = { model = model, pivot = model:GetPivot() }
	end

	local arena = {}
	-- clock makes the fans bounce, excitement is 0 to 1
	function arena.update(wallDistance: number, clock: number, excitement: number)
		for side, wall in walls do
			wall.model:PivotTo(CFrame.new(side * (wallDistance - BattleSim.ARENA_HALF), 0, 0) * wall.pivot)
		end
		for _, item in fans do
			local jump = math.abs(math.sin(clock * 5 + item.phase)) * (0.15 + excitement * 1.6)
			item.model:PivotTo(CFrame.new(0, jump, 0) * item.pivot)
		end
	end
	return arena
end

---------------------------------------------------------------- garage

function Scenery.buildGarage(parent: Instance)
	local folder = Instance.new("Model")
	folder.Name = "Garage"
	folder.Parent = parent
	local at = Scenery.GARAGE

	local c = canvas(folder, "Back")
	c.at = at * CFrame.new(0, -1, -34)
	gradient(folder, c.at * CFrame.new(5, 22, 0), 130, 48, 0, { 0, rgb("2c3560"), 0, 0.35, rgb("4d79a6"), 0, 0.55, rgb("5f95b5"), 0, 1, rgb("353f70"), 0 })
	c:poly({ -60, 0, 60, 0, 60, 5, -60, 5.6 }, 2.6, rgb("40507e"), { contrast = 0.3 })
	c:stripes(0, 5.6, 120, 1.1, 2.9, YELLOW, INK)
	-- big window with warm light
	for i = 0, 2 do
		local x = -13 + i * 13
		gradient(folder, c.at * CFrame.new(x, 18.7, 0.8), 11.4, 16.6, 60, { 0, rgb("ffd98a"), 0, 0.6, rgb("ffb65c"), 0, 1, rgb("e8875a"), 0 })
		c:box(x, 18.5, 0.6, 17, 3.3, rgb("38507a"))
		c:box(x, 19.5, 11.6, 0.6, 3.3, rgb("38507a"))
	end
	c = canvas(folder, "Junk")
	c.at = at * CFrame.new(0, 0, -20)
	carton(c, -21, 0, 8, 7, CARD)
	carton(c, -22, 7, 5.5, 4.6, CARD_DARK, -3)
	drum(c, -13.5, 0, TEAL)
	tyres(c, 21.5, 0, 5)
	deadCar(c, 32, 0, RED)
	drum(c, 15.5, 0, ORANGE)
	carton(c, -33, 0, 10, 12, rgb("7a6bb0"))
	-- workbench with tools on the wall
	c.at = at * CFrame.new(0, 0, -24)
	c:poly({ -8, 5, 10, 5, 10, 5.8, -8, 5.8 }, 4, rgb("9c6842"), { contrast = 0.4 })
	for _, x in { -7, 9 } do
		c:box(x, 2.5, 0.9, 5, 3.4, rgb("6b4030"))
	end
	carton(c, -4, 5.8, 3.4, 2.2, RED)
	bin(c, 5.4, 5.8, GREEN)

	c = floor(folder, at, rgb("8796b2"), 110, 13, -36, 45)
	newspaper(c, at, 9, 3, -18)
	newspaper(c, at, -9, -7, 30)
	floorLight(folder, at, 110)
	-- round mark under the car
	onFloor(c, at, 0, 0, 0)
	c:disc(0, 0, 15, 0.03, YELLOW)
	c:disc(0, 0, 14.2, 0.05, rgb("a3b0c4"))

	c = canvas(folder, "Front")
	c.at = at * CFrame.new(0, -3, 13)
	c:poly({ 10, 0, 30, 0, 30, 5, 22, 5.2, 19, 2.6, 14, 2.6 }, 2, VIOLET, { contrast = 0.35 })
	c:poly({ -12, 0, -34, 0, -34, 5, -21, 4, -20, 2, -14, 2 }, 2, rgb("33244f"), { contrast = 0.35 })
end

return Scenery
