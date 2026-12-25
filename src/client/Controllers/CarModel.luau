-- The look of every part, and the animation of a whole car.
-- Everything is drawn facing right: x is forward, y is up. Bigger depth = closer to the camera.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Build = require(ReplicatedStorage.Shared.Build)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Paint = require(script.Parent.Paint)

local CarModel = {}
CarModel.__index = CarModel

local rgb = Color3.fromHex
local WOOD, WOOD_DARK = rgb("d98a3a"), rgb("6b3528")
local STEEL, IRON, INK = rgb("aeb4c6"), rgb("5a5570"), rgb("2b2138")
local RED, ORANGE, YELLOW, GOLD = rgb("e0301e"), rgb("f27a14"), rgb("ffbe1a"), rgb("f7a80c")
local BLUE, TEAL, GREEN, PURPLE = rgb("3a7bd8"), rgb("2fae9f"), rgb("7fae22"), rgb("7a3fb0")
local CREAM, BREAD = rgb("f3e6cc"), rgb("d8893a")
local FUR, FUR_DARK, FUR_LIGHT = rgb("8d86a0"), rgb("352a45"), rgb("efe4dc")
local NEON = Enum.Material.Neon

-- body slabs are 2.4 deep, details 2.5 and up, wheels 3, weapons 3.2 and up
local function driver(c, x, y, scarf: Color3)
	local function shape(points, depth, color, contrast)
		c:poly(points, depth, color, { x = x, y = y, contrast = contrast or 0.3 })
	end
	shape({ -0.75, -0.2, 0.7, -0.2, 0.55, 1, -0.6, 1 }, 1.4, FUR)
	shape({ -1.7, 0.35, -0.5, 0.55, -0.5, 1, -1.5, 1.05 }, 1.3, scarf, 0.5)
	shape({ -0.85, 0.65, 0.8, 0.6, 0.75, 1.1, -0.8, 1.15 }, 1.6, scarf, 0.5)
	-- ears
	shape({ -1.05, 2.3, -0.35, 2.75, -1.15, 3.55 }, 1.5, FUR_DARK)
	shape({ 0.2, 2.75, 0.95, 2.35, 0.95, 3.5 }, 1.5, FUR_DARK)
	shape({ -0.9, 2.5, -0.5, 2.7, -1, 3.2 }, 1.55, rgb("c98a8e"), 0.1)
	-- head with pointed cheeks
	shape({ -1.55, 1.75, -1.05, 1.15, -0.2, 0.9, 0.75, 0.95, 1.3, 1.35, 1.25, 2.2, 0.8, 2.75, 0, 2.95, -0.85, 2.7, -1.2, 2.25 }, 1.7, FUR, 0.4)
	-- mask, pale brow, muzzle
	shape({ -1.1, 1.85, -0.3, 1.45, 0.6, 1.5, 1.32, 1.6, 1.28, 2.2, 0.4, 2.1, -0.5, 2.3 }, 1.8, FUR_DARK, 0.15)
	shape({ -0.75, 2.35, 0.1, 2.15, 1.15, 2.25, 0.85, 2.6, 0, 2.55 }, 2.02, FUR_LIGHT, 0.2)
	shape({ 0.35, 1, 1.2, 1.05, 1.6, 1.4, 1.5, 1.65, 0.8, 1.7, 0.4, 1.45 }, 1.9, FUR_LIGHT, 0.2)
	shape({ 1.3, 1.5, 1.68, 1.45, 1.7, 1.75, 1.38, 1.78 }, 2, INK, 0.1)
	-- grumpy eyes: flat on top, slanted towards the nose
	shape({ -0.3, 1.72, 0.1, 1.62, 0.35, 1.8, 0.3, 1.95, -0.35, 2.14 }, 1.95, rgb("fffbe8"), 0.05)
	shape({ 0.72, 1.76, 1.05, 1.74, 1.18, 2.12, 0.72, 1.94 }, 1.95, rgb("fffbe8"), 0.05)
	c:box(x + 0.12, y + 1.84, 0.16, 0.22, 2, INK)
	c:box(x + 0.92, y + 1.86, 0.14, 0.2, 2, INK)
end

local BODY = {}

function BODY.crate_cart(c)
	c:poly({ -3.5, -1.1, 3.3, -1.2, 3.6, 1.05, -3.3, 1.3 }, 2.4, WOOD)
	for i, y in { -0.35, 0.5 } do
		c:box(0, y, 6.7, 0.09, 2.5, WOOD_DARK, if i == 1 then -0.6 else 0.7)
	end
	c:poly({ -3.75, 0.95, 3.75, 0.75, 3.8, 1.3, -3.55, 1.6 }, 2.55, WOOD_DARK)
	c:poly({ -3.6, -1.4, 3.6, -1.45, 3.45, -0.95, -3.7, -0.85 }, 2.55, WOOD_DARK)
	c:poly({ -3.7, -1, -2.95, -1.1, -2.75, 1.2, -3.45, 1.3 }, 2.6, rgb("8a4a2c"))
	c:poly({ 2.75, -1.1, 3.4, -1.1, 3.7, 1, 3, 1.1 }, 2.6, rgb("8a4a2c"))
	-- a painted star and a patch
	c:poly({ -0.5, -0.55, 0.05, -0.15, 0.6, -0.6, 0.4, 0.05, 0.9, 0.45, 0.25, 0.4, 0, 0.95, -0.2, 0.4, -0.85, 0.4, -0.35, 0 }, 2.6, CREAM, { contrast = 0.15 })
	c:poly({ 1.2, -0.7, 2.4, -0.55, 2.3, 0.2, 1.3, 0.05 }, 2.62, STEEL)
	c:bolt(1.4, -0.5, 0.24, 2.7, IRON)
	c:bolt(2.15, 0, 0.24, 2.7, IRON, 80)
	c:bolt(-3.2, 0.1, 0.5, 2.7, STEEL)
end

function BODY.doorstop(c)
	c:poly({ -3.7, -1.1, 4.5, -1.1, 4.6, -0.8, 1.2, 0.55, -1.6, 1.75, -3.3, 1.65 }, 2.4, RED, { contrast = 0.6 })
	c:poly({ -3.8, -1.35, 4.9, -1.25, 4.4, -0.8, -3.7, -0.8 }, 2.55, IRON)
	c:poly({ 3.4, -1.3, 5, -1.25, 4.5, -0.65, 3.2, -0.4 }, 2.65, STEEL)
	c:poly({ -1.4, 1.45, -0.4, 1.05, 0.9, 0.4, -1.5, 0.45 }, 2.5, rgb("8fd6e8"), { contrast = 0.6 })
	c:stripes(-1.3, -0.35, 3.6, 0.5, 2.5, YELLOW, INK)
	c:poly({ -3.9, 0.5, -3.2, 0.4, -3, 1.4, -3.6, 1.9 }, 2.6, WOOD_DARK)
	c:bolt(-2.7, 0.6, 0.7, 2.7, STEEL)
	c:bolt(2.7, -1.02, 0.35, 2.75, STEEL, 100)
end

function BODY.bathtub(c)
	c:poly({ -2.7, -1.4, 2.5, -1.4, 3.6, -0.2, 3.9, 1.1, -3.8, 1.1, -3.5, -0.4 }, 2.4, rgb("e9e2ee"), { contrast = 0.5, tone = -0.1 })
	-- dirty lower half
	c:poly({ -2.7, -1.45, 2.5, -1.45, 3.2, -0.75, 0.8, -0.45, -1.2, -0.85, -3.1, -0.55 }, 2.48, rgb("5a86c4"), { contrast = 0.4 })
	c:poly({ -4.2, 0.9, 4.2, 0.85, 4.35, 1.3, 3.9, 1.55, -4, 1.6, -4.4, 1.25 }, 2.7, rgb("f6efe6"), { contrast = 0.4 })
	-- foam
	for i, x in { -2.7, 1.1, 2, 2.9 } do
		c:gem(x, 1.75 + i % 2 * 0.15, 0.55 + i % 2 * 0.15, 6, 2.2, rgb("d9f0f5"), 0.3)
	end
	c:poly({ -4.1, 1.4, -3.6, 1.4, -3.6, 2.7, -2.7, 2.7, -2.7, 2.4, -2.5, 2.4, -2.5, 3.1, -4, 3.15 }, 1.2, GOLD, { contrast = 0.6 })
	c:poly({ -0.6, -0.2, 0.9, -0.3, 1, 0.55, -0.5, 0.6 }, 2.6, ORANGE, { turn = -4 })
	for _, p in { { -0.35, -0.05 }, { 0.75, -0.1 }, { 0.8, 0.35 }, { -0.35, 0.45 } } do
		c:bolt(p[1], p[2], 0.22, 2.7, IRON)
	end
end

function BODY.toaster(c)
	c:poly({ -2.6, -1.7, 2.5, -1.8, 2.8, 1.2, 2, 2.2, -2, 2.3, -2.8, 1.3 }, 2.4, rgb("8f9bc4"), { contrast = 0.65 })
	c:poly({ -1.7, 1.8, -0.5, 1.8, -0.4, 3.1, -0.8, 3.45, -1.6, 3.4, -1.95, 3 }, 1.4, BREAD, { contrast = 0.5 })
	c:poly({ -2.2, 1.95, 2.1, 1.9, 2, 2.4, -2.1, 2.5 }, 2.55, IRON)
	c:poly({ -2.8, -2.1, 2.8, -2.1, 2.6, -1.5, -2.7, -1.45 }, 2.6, INK, { contrast = 0.25 })
	c:poly({ -1.9, -0.2, 1.7, -0.35, 1.8, 1, -1.8, 1.1 }, 2.5, ORANGE, { contrast = 0.6 })
	-- glowing slits
	for i = 0, 2 do
		c:box(-1.1 + i * 1.05, 0.4, 0.6, 0.85, 2.6, rgb("7a2015"), 8)
		c:box(-1.1 + i * 1.05, 0.4, 0.3, 0.6, 2.65, YELLOW, 8, NEON)
	end
	c:bolt(1.4, -0.95, 0.9, 2.65, RED, 70)
	c:stripes(-0.9, -0.95, 2.4, 0.42, 2.6, YELLOW, INK)
end

function BODY.pancake(c)
	c:poly({ -4.2, -0.75, 4.2, -0.8, 4.7, -0.3, 3.5, 0.35, -3.9, 0.4, -4.6, -0.2 }, 2.4, BREAD, { contrast = 0.6 })
	c:poly({ -4, 0.2, 3.7, 0.15, 3.1, 0.75, -3.4, 0.8 }, 2.5, rgb("f4c25a"), { contrast = 0.5 })
	-- syrup
	c:poly({ -3.2, 0.72, 1.5, 0.7, 1.3, -0.1, 0.9, -0.55, 0.6, 0, -0.2, 0.05, -0.5, -0.4, -0.9, 0.05, -2, 0.1, -2.4, -0.65, -2.8, 0 }, 2.6, rgb("8c2f14"), { contrast = 0.4 })
	c:poly({ -3.1, 0.7, -1.9, 0.7, -2, 1.2, -3, 1.25 }, 1.6, rgb("ffe27a"), { contrast = 0.4 })
	c:poly({ 3.2, -0.75, 4.9, -0.75, 4.7, -0.15, 3.3, 0.15 }, 2.62, STEEL)
	c:bolt(3.7, -0.35, 0.36, 2.75, IRON)
end

function BODY.boiler(c)
	c:poly({ -3.4, -1.5, 3.4, -1.5, 4.1, -0.4, 4, 0.7, 3.3, 1.6, -3.3, 1.7, -4, 0.7, -4.1, -0.4 }, 2.4, TEAL, { contrast = 0.6 })
	for _, x in { -2.5, 2.3 } do
		c:poly({ x - 0.35, -1.65, x + 0.35, -1.65, x + 0.3, 1.8, x - 0.3, 1.85 }, 2.55, GOLD, { contrast = 0.6 })
		c:bolt(x, 1.35, 0.3, 2.65, WOOD_DARK)
		c:bolt(x, -1.15, 0.3, 2.65, WOOD_DARK, 90)
	end
	c:poly({ 1.2, 1.5, 2.1, 1.5, 2, 3, 2.35, 3.05, 2.2, 3.5, 1, 3.5, 0.9, 3.05, 1.3, 3 }, 1.4, IRON, { contrast = 0.6 })
	c:disc(0, 0.05, 2.1, 2.55, IRON)
	c:gem(0, 0.05, 0.86, 9, 2.6, rgb("ff8a1e"), 0.9)
	for i = -1, 1 do
		c:box(i * 0.5, 0.05, 0.16, 1.9, 2.7, INK)
	end
	c:poly({ -3.3, -1.85, 3.3, -1.85, 3.5, -1.35, -3.5, -1.3 }, 2.55, INK, { contrast = 0.25 })
	c:poly({ 3.55, -0.5, 4.3, -0.5, 4.3, 0.6, 3.55, 0.7 }, 2.6, IRON)
end

function BODY.junk_throne(c)
	-- high back with a ragged crown
	c:poly({ -4.3, 1, -2.7, 1, -2.7, 4.2, -3, 3.9, -3.35, 4.9, -3.75, 4, -4.2, 5, -4.4, 3.8 }, 1.8, GOLD, { contrast = 0.7 })
	c:poly({ -4, 1.4, -3, 1.4, -3, 3.4, -4, 3.5 }, 1.95, RED, { contrast = 0.5 })
	c:poly({ -4.2, -1.4, 3.8, -1.4, 4.4, -0.3, 2.9, 1.2, 0.8, 1.75, -4.1, 1.7 }, 2.4, PURPLE, { contrast = 0.65 })
	c:poly({ -4.3, -1.65, 4, -1.6, 4.2, -1, -4.2, -0.9 }, 2.55, INK, { contrast = 0.3 })
	c:poly({ -4.2, 1.35, 0.9, 1.4, 3.2, 0.7, 3.3, 1.15, 1, 1.95, -4.1, 1.95 }, 2.55, GOLD, { contrast = 0.7 })
	c:stripes(0.4, -0.45, 4, 0.55, 2.55, YELLOW, INK)
	c:gem(-2.6, 0.2, 0.75, 6, 2.65, rgb("ff4a3a"), 0.8)
	c:gem(-0.8, 0.55, 0.42, 6, 2.65, rgb("46d5e8"), 0.8)
	c:gem(0.5, 0.55, 0.42, 6, 2.65, rgb("46d5e8"), 0.8)
	c:bolt(3.2, -0.2, 0.7, 2.7, STEEL)
end

-- Wheels are drawn around (0, 0) with radius r.
local WHEELS = {}

local function tyre(c, r, color)
	c:disc(0, 0, r * 2, 3, color)
	c:disc(0, 0, r * 1.72, 3.05, Paint.shade(color, 0.16))
end

local function treads(c, r, count, width, height, color)
	for i = 0, count - 1 do
		local a = i / count * 360
		local rad = math.rad(a)
		c:box(math.cos(rad) * r * 0.93, math.sin(rad) * r * 0.93, height, width, 2.95, Paint.shade(color, (i % 3 - 1) * 0.2), a)
	end
end

function WHEELS.scooter(c, r)
	tyre(c, r, INK)
	c:disc(0, 0, r * 1.4, 3.1, CREAM)
	c:gem(0, 0, r * 0.6, 6, 3.15, RED, 0.8)
	c:bolt(0, 0, r * 0.45, 3.2, STEEL)
end

function WHEELS.caster(c, r)
	local group = c.group
	c.group = "body" -- the bracket does not turn with the wheel
	c:poly({ -0.45, 0, 0.45, 0, 0.8, 1.2, -0.8, 1.2 }, 2.8, STEEL, { contrast = 0.5 })
	c.group = group
	c:disc(0, 0, r * 2, 3, rgb("3c4a6e"))
	c:disc(0, 0, r * 1.3, 3.1, rgb("8fa3c8"))
	c:bolt(0, 0, r * 0.8, 3.2, STEEL)
end

function WHEELS.penny(c, r)
	c:disc(0, 0, r * 2, 3, INK)
	c:disc(0, 0, r * 1.84, 3.1, rgb("e8b26a"))
	c:disc(0, 0, r * 1.72, 3.2, rgb("5b7fa8"))
	for i = 0, 5 do
		c:box(0, 0, r * 1.74, 0.09, 3.3, CREAM, i * 30 + 8)
	end
	c:disc(0, 0, r * 0.4, 3.4, RED)
	c:bolt(0, 0, r * 0.26, 3.5, GOLD)
end

function WHEELS.tractor(c, r)
	treads(c, r, 10, r * 0.34, r * 0.26, INK)
	c:disc(0, 0, r * 1.8, 3, INK)
	c:disc(0, 0, r * 1.5, 3.05, Paint.shade(INK, 0.16))
	c:gem(0, 0, r * 0.66, 8, 3.12, YELLOW, 0.8)
	c:bolt(0, 0, r * 0.5, 3.25, WOOD_DARK)
end

function WHEELS.slicks(c, r)
	tyre(c, r, rgb("251c33"))
	c:disc(0, 0, r * 1.5, 3.08, RED)
	c:disc(0, 0, r * 1.38, 3.12, rgb("251c33"))
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		local function at(angle, radius)
			return Vector2.new(math.cos(angle) * radius, math.sin(angle) * radius)
		end
		c:triangle(Vector2.zero, at(a - 0.32, r * 0.66), at(a + 0.32, r * 0.66), 3.2, Paint.shade(rgb("ff5a1e"), i % 2 * 0.5))
	end
	c:bolt(0, 0, r * 0.4, 3.3, STEEL)
end

function WHEELS.spiked(c, r)
	for i = 0, 8 do
		local a = i / 9 * math.pi * 2
		local function at(angle, radius)
			return Vector2.new(math.cos(angle) * radius, math.sin(angle) * radius)
		end
		c:triangle(at(a - 0.24, r * 0.72), at(a + 0.24, r * 0.72), at(a, r * 1.08), 2.8, Paint.shade(STEEL, i % 3 * 0.4 - 0.2))
	end
	c:disc(0, 0, r * 1.6, 3, IRON)
	c:gem(0, 0, r * 0.62, 7, 3.1, ORANGE, 0.8)
	c:bolt(0, 0, r * 0.5, 3.25, INK)
end

function WHEELS.monster(c, r)
	treads(c, r, 12, r * 0.36, r * 0.3, rgb("30253e"))
	c:disc(0, 0, r * 1.76, 3, rgb("30253e"))
	c:disc(0, 0, r * 1.36, 3.05, Paint.shade(rgb("30253e"), 0.18))
	c:gem(0, 0, r * 0.6, 8, 3.12, GREEN, 0.9)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + 0.4
		c:disc(math.cos(a) * r * 0.42, math.sin(a) * r * 0.42, r * 0.14, 3.2, INK)
	end
	c:bolt(0, 0, r * 0.4, 3.3, GOLD)
end

function WHEELS.turbine(c, r)
	c:disc(0, 0, r * 2, 3, rgb("4a2a66"))
	c:disc(0, 0, r * 1.8, 3.05, GOLD)
	c:disc(0, 0, r * 1.56, 3.1, INK)
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		local function at(angle, radius)
			return Vector2.new(math.cos(angle) * radius, math.sin(angle) * radius)
		end
		c:triangle(at(a, r * 0.15), at(a + 0.1, r * 0.74), at(a + 0.6, r * 0.7), 3.18, Paint.shade(rgb("3fd6ee"), i % 3 * 0.4 - 0.3))
	end
	c:bolt(0, 0, r * 0.5, 3.3, GOLD)
end

-- Weapons and gadgets are drawn from their mounting point at (0, 0).
-- "move" is the part that spins or swings around moveAt.
local GEAR = {}

local function blade(c, x, r, teeth, color)
	c.group, c.moveAt, c.moveAxis = "move", Vector3.new(x, 0, 0), "spin"
	for i = 0, teeth - 1 do
		local a = i / teeth * math.pi * 2
		local step = math.pi * 2 / teeth
		local function at(angle, radius)
			return Vector2.new(x + math.cos(angle) * radius, math.sin(angle) * radius)
		end
		local tone = math.sin(a * 2 + 0.6) * 0.5
		-- hooked tooth, leaning in the direction it turns
		c:triangle(at(a, r * 0.78), at(a + step, r * 0.78), at(a - step * 0.1, r * 1.04), 3.2, Paint.shade(color, tone + 0.35))
		c:triangle(Vector2.new(x, 0), at(a, r * 0.8), at(a + step, r * 0.8), 3.22 + i % 2 * 0.01, Paint.shade(color, tone))
	end
	c:disc(x, 0, r * 0.95, 3.3, Paint.shade(color, -0.75))
	c:disc(x, 0, r * 0.82, 3.35, Paint.shade(color, 0.15))
end

function GEAR.buzzsaw(c)
	blade(c, 1.9, 1.2, 9, rgb("a9b6d2"))
	c.group = "body"
	c:poly({ -0.4, -0.45, 0.4, -0.45, 2, -0.2, 2.1, 0.2, 0.4, 0.45, -0.3, 0.5 }, 3.4, ORANGE, { contrast = 0.7 })
	c:bolt(0, 0, 0.85, 3.55, IRON)
	c:bolt(1.9, 0, 0.5, 3.55, GOLD, 80)
end

function GEAR.megasaw(c)
	blade(c, 2.7, 2, 12, rgb("ffd45a"))
	c.group = "body"
	c:poly({ -0.6, -0.7, 0.5, -0.7, 2.9, -0.35, 3, 0.35, 0.6, 0.7, -0.5, 0.7 }, 3.4, PURPLE, { contrast = 0.7 })
	c:stripes(1.35, 0, 1.7, 0.5, 3.5, YELLOW, INK)
	c:bolt(0, 0, 1.25, 3.55, IRON)
	c:bolt(2.7, 0, 0.95, 3.55, RED, 80)
end

function GEAR.hammer(c)
	c.group, c.moveAt, c.moveAxis = "move", Vector3.zero, "swing"
	c:poly({ 0, -0.2, 2.6, -0.24, 2.6, 0.24, 0, 0.2 }, 3.2, WOOD, { contrast = 0.6 })
	c:poly({ 2.35, -1.15, 3.6, -1.25, 3.75, 1.1, 2.45, 1.25 }, 3.4, RED, { contrast = 0.7 })
	c:poly({ 2.2, -1.55, 3.8, -1.6, 3.7, -0.95, 2.25, -0.9 }, 3.5, STEEL, { contrast = 0.6 })
	c:poly({ 2.3, 0.95, 3.8, 0.85, 3.85, 1.45, 2.35, 1.6 }, 3.5, STEEL, { contrast = 0.6 })
	c.group = "body"
	c:bolt(0, 0, 1.05, 3.6, IRON)
end

function GEAR.drill(c)
	c.group, c.moveAt, c.moveAxis = "move", Vector3.zero, "drill"
	c:poly({ 0.9, -0.65, 3.5, 0, 0.9, 0.65 }, 3.2, STEEL, { contrast = 0.8 })
	for i = 0, 2 do
		local x, h = 1.25 + i * 0.65, 0.62 - i * 0.16
		c:triangle(Vector2.new(x - 0.15, -h), Vector2.new(x + 0.12, -h), Vector2.new(x + 0.3, h), 3.28, IRON)
	end
	c.group = "body"
	c:poly({ -0.5, -0.75, 0.9, -0.85, 1.1, 0.8, -0.4, 0.75 }, 3.4, YELLOW, { contrast = 0.7 })
	c:poly({ 0.75, -0.95, 1.2, -0.95, 1.25, 0.95, 0.8, 0.95 }, 3.5, INK, { contrast = 0.3 })
	c:bolt(0.1, 0, 0.7, 3.55, WOOD_DARK)
end

function GEAR.fork(c)
	c.group, c.moveAt, c.moveAxis = "move", Vector3.zero, "lift"
	c:poly({ 0.2, -0.95, 3, -0.9, 3.15, -0.7, 0.75, -0.55, 0.7, 1.1, 0.25, 1.1 }, 3.3, STEEL, { contrast = 0.7 })
	c.group = "body"
	c:poly({ -0.45, -0.8, 0.35, -0.9, 0.45, 0.9, -0.35, 1 }, 3.4, GREEN, { contrast = 0.7 })
	c:bolt(0, 0.45, 0.45, 3.5, IRON)
	c:bolt(0, -0.35, 0.45, 3.5, IRON, 90)
end

function GEAR.nailer(c)
	c:poly({ -0.7, -0.35, -0.1, -0.35, -0.3, -1.25, -0.9, -1.2 }, 3.3, INK, { contrast = 0.3 })
	c:poly({ 0.7, -0.24, 1.8, -0.2, 1.8, 0.24, 0.7, 0.3 }, 3.25, STEEL, { contrast = 0.7 })
	c:poly({ -0.9, -0.5, 0.8, -0.55, 1, 0.5, -0.3, 0.7, -0.9, 0.5 }, 3.4, BLUE, { contrast = 0.7 })
	c:poly({ -0.5, 0.55, 0.5, 0.45, 0.45, 0.95, -0.4, 1 }, 3.35, YELLOW, { contrast = 0.6 })
	c:poly({ 1.65, -0.4, 1.95, -0.4, 1.95, 0.4, 1.65, 0.4 }, 3.4, INK, { contrast = 0.2 })
	c:bolt(0, 0, 0.5, 3.5, IRON)
end

function GEAR.rocket(c)
	c:poly({ 2, -0.4, 2.7, -0.05, 3, 0.3, 2.7, 0.65, 2, 0.95 }, 3.2, RED, { contrast = 0.8 })
	c:poly({ -1, -0.5, 2.1, -0.55, 2.1, 1.05, -1, 1.1 }, 3.4, GREEN, { contrast = 0.7 })
	c:poly({ 1.8, -0.75, 2.3, -0.75, 2.3, 1.25, 1.8, 1.25 }, 3.5, IRON, { contrast = 0.5 })
	c:poly({ -1.3, -0.7, -0.8, -0.7, -0.8, 1.25, -1.3, 1.2 }, 3.5, IRON, { contrast = 0.5 })
	c:stripes(0.5, 0.28, 1.9, 0.45, 3.5, CREAM, RED)
	c:bolt(0, -0.35, 0.6, 3.6, STEEL)
end

function GEAR.flamer(c)
	c.group, c.moveAt, c.moveAxis = "move", Vector3.new(1.8, 0, 0), "flame"
	c:poly({ 1.8, -0.3, 3.4, -1, 4.4, -0.7, 6, -0.9, 5.2, 0, 6.2, 0.8, 4.6, 0.8, 3.6, 1.2, 1.8, 0.3 }, 3.2, rgb("ff5a10"), { contrast = 0.5 })
	c:poly({ 1.8, -0.2, 3.3, -0.6, 4.9, -0.2, 4.6, 0.4, 3.3, 0.65, 1.8, 0.2 }, 3.3, rgb("ffc21a"), { contrast = 0.4 })
	c.group = "body"
	c:poly({ -0.7, 0.4, 0.2, 0.4, 0.25, 1.7, -0.1, 2, -0.6, 1.9, -0.8, 1.6 }, 3.3, RED, { contrast = 0.7 })
	c:poly({ -0.7, -0.45, 1.3, -0.4, 1.3, 0.45, -0.6, 0.55 }, 3.4, IRON, { contrast = 0.6 })
	c:poly({ 1.1, -0.35, 1.95, -0.7, 1.95, 0.7, 1.1, 0.4 }, 3.5, GOLD, { contrast = 0.7 })
	c:bolt(0.1, 0, 0.6, 3.55, STEEL)
end

function GEAR.zapper(c)
	c:poly({ -0.5, -0.5, 1.3, -0.5, 1.1, 0.25, -0.2, 0.3 }, 3.4, IRON, { contrast = 0.5 })
	c:poly({ 0.15, 0.1, 1, 0.1, 0.85, 1.6, 0.35, 1.6 }, 3.2, PURPLE, { contrast = 0.6 })
	for i = 0, 2 do
		c:box(0.6, 0.4 + i * 0.42, 1.35 - i * 0.2, 0.2, 3.35, Paint.shade(GOLD, i * 0.3), 6)
	end
	c:gem(0.6, 1.95, 0.6, 7, 3.35, rgb("58e4ff"), 0.6)
	c:bolt(0, -0.1, 0.5, 3.5, STEEL)
end

function GEAR.plating(c)
	c:poly({ -0.7, -1.1, 0.1, -1, 0.25, 0.9, -0.6, 1.15, -0.95, 0 }, 3.3, STEEL, { contrast = 0.7 })
	c:bolt(-0.3, 0.6, 0.35, 3.45, WOOD_DARK)
	c:bolt(-0.3, -0.6, 0.35, 3.45, WOOD_DARK, 90)
end

function GEAR.booster(c)
	c.group, c.moveAt, c.moveAxis = "move", Vector3.new(-1.7, 0.3, 0), "burst"
	c:poly({ -1.4, -0.2, -1.4, 0.8, -2.8, 0.9, -4.4, 0.3, -2.9, -0.4 }, 2.4, rgb("ff9414"), { contrast = 0.7 })
	c.group = "body"
	c:poly({ -1.4, -0.35, 0.3, -0.3, 0.75, 0.3, 0.3, 0.9, -1.4, 0.95 }, 3.3, RED, { contrast = 0.7 })
	c:poly({ -1.9, -0.5, -1.25, -0.3, -1.25, 0.9, -1.9, 1.1 }, 3.4, IRON, { contrast = 0.6 })
	c:poly({ -1.1, 0.8, -0.2, 0.75, -1.3, 1.6 }, 3.2, CREAM, { contrast = 0.4 })
	c:bolt(-0.4, 0.3, 0.55, 3.45, GOLD)
end

function GEAR.spring(c)
	for i = 0, 3 do
		c:box(0, 0.15 + i * 0.33, 1.15, 0.17, 2.6, Paint.shade(STEEL, i % 2 * 0.6 - 0.3), if i % 2 == 0 then 14 else -14)
	end
	c:poly({ -0.8, -0.3, 0.8, -0.3, 0.7, 0.1, -0.7, 0.1 }, 3, INK, { contrast = 0.3 })
	c:poly({ -0.95, 1.35, 0.95, 1.3, 0.8, 1.85, -0.75, 1.9 }, 3, ORANGE, { contrast = 0.7 })
end

function GEAR.repair(c)
	c:poly({ -0.9, 0, 0.5, -0.05, 0.65, 1.2, 0.3, 1.45, -0.7, 1.5, -1, 1.2 }, 3, CREAM, { contrast = 0.5 })
	c:box(-0.35, 0.6, 0.7, 0.24, 3.15, RED)
	c:box(-0.35, 0.6, 0.24, 0.7, 3.15, RED)
	c:box(0.4, 1.02, 0.3, 0.26, 3.15, rgb("46d5e8"), 0, NEON)
	c:box(-0.2, 1.75, 0.1, 0.6, 1, INK, 8)
	c:gem(-0.24, 2.1, 0.22, 6, 1.4, RED, 0.7)
end

function GEAR.magnet(c)
	c:poly({ -0.4, 0, 0.3, 0, 0.2, 0.8, -0.3, 0.8 }, 2.6, IRON, { contrast = 0.5 })
	c:poly({ 0.9, 0.7, 0.9, 1.15, -0.05, 1.2, -0.05, 1.8, 0.9, 1.8, 0.9, 2.3, -0.3, 2.35, -0.75, 1.9, -0.75, 1.1, -0.3, 0.7 }, 3, RED, { contrast = 0.6 })
	c:poly({ 0.8, 0.65, 1.35, 0.65, 1.35, 1.15, 0.8, 1.2 }, 3.1, CREAM, { contrast = 0.4 })
	c:poly({ 0.8, 1.78, 1.35, 1.75, 1.35, 2.3, 0.8, 2.35 }, 3.1, CREAM, { contrast = 0.4 })
end

function GEAR.overdrive(c)
	c:poly({ -1.1, -0.2, 0.7, -0.2, 0.5, 0.35, -0.9, 0.35 }, 3, IRON, { contrast = 0.5 })
	c:gem(-0.2, 1.1, 0.8, 7, 3, rgb("ff4fc4"), 0.8)
	c:poly({ -1.15, 0.2, -0.85, 0.25, -0.75, 1.9, -1.1, 2.2 }, 3.1, GOLD, { contrast = 0.6 })
	c:poly({ 0.45, 0.25, 0.75, 0.2, 0.7, 2.2, 0.35, 1.9 }, 3.1, GOLD, { contrast = 0.6 })
end

-- One loose part, for icons.
function CarModel.icon(id: string, c)
	c.thin = 0.4
	local part = Catalog.byId[id]
	if part.kind == "body" then
		BODY[id](c)
	elseif part.kind == "wheels" then
		WHEELS[id](c, part.radius)
	else
		GEAR[id](c)
	end
end

function CarModel.new(build, parent: Instance, scarf: Color3)
	local model = Instance.new("Model")
	model.Name = "BattleCar"
	model.Parent = parent
	local c = Paint.new(model)
	c.thin = 0.4 -- flat, like cut-outs
	local body = Catalog.byId[build.body]
	local angle, height = Build.stance(build)
	BODY[build.body](c)
	driver(c, body.driver[1], body.driver[2], scarf)

	local groups = {}
	for i, axle in body.axles do
		c.group, c.at = "wheel" .. i, CFrame.new(axle[1], axle[2], 0)
		local radius = Catalog.byId[build.wheels[i]].radius
		groups[c.group] = { axis = "wheel", at = Vector3.new(axle[1], axle[2], 0), radius = radius, roll = 0 }
		WHEELS[build.wheels[i]](c, radius)
	end
	for i, id in build.slots do
		if id ~= "" then
			local at = Vector3.new(body.slots[i].x, body.slots[i].y, 0)
			-- weapons stay level when a big front wheel lifts the nose
			local level = if Catalog.byId[id].kind == "weapon" then CFrame.Angles(0, 0, -angle) else CFrame.identity
			c.at = CFrame.new(at) * level
			c.group, c.moveAt = "body", nil
			local first = #c.items + 1
			GEAR[id](c)
			if c.moveAt then
				local name = "slot" .. i
				groups[name] = { axis = c.moveAxis, at = (c.at * CFrame.new(c.moveAt)).Position, action = 0 }
				for k = first, #c.items do
					if c.items[k].group == "move" then
						c.items[k].group = name
					end
				end
			end
		end
	end

	local parts = {}
	for i, item in c.items do
		parts[i] = item.part
	end
	return setmetatable({
		model = model, items = c.items, parts = parts, groups = groups,
		clock = 0,
		height = height, -- how high the centre is when standing on the ground
		angle = angle, -- and how far it leans back
	}, CarModel)
end

-- Starts the swing or burst animation of a slot.
function CarModel:act(slot: number)
	local group = self.groups["slot" .. slot]
	if group then
		group.action = 1
	end
end

-- Moves the car. origin is the middle of the arena floor, yaw 0 faces right and pi faces left.
function CarModel:update(dt: number, origin: CFrame, x: number, y: number, angle: number, yaw: number, rollDistance: number)
	self.clock += dt
	local base = origin * CFrame.new(x, y, 0) * CFrame.Angles(0, 0, angle) * CFrame.Angles(0, yaw, 0)

	local moves = {}
	for name, group in self.groups do
		local turn = CFrame.identity
		local axis = group.axis
		if group.action then
			group.action = math.max(0, group.action - dt * 3)
		end
		if axis == "wheel" then
			group.roll -= rollDistance / group.radius
			turn = CFrame.Angles(0, 0, group.roll)
		elseif axis == "spin" then
			turn = CFrame.Angles(0, 0, -self.clock * 18)
		elseif axis == "drill" then
			turn = CFrame.new(math.sin(self.clock * 45) * 0.14, 0, 0)
		elseif axis == "swing" then
			-- rests raised, slams down in the first part of the action, then rises again
			local a = 1 - group.action
			local down = if group.action == 0 then 0 elseif a < 0.5 then (a / 0.5) ^ 2 else 1 - (a - 0.5) / 0.5
			turn = CFrame.Angles(0, 0, math.rad(75 - 85 * down))
		elseif axis == "lift" then
			turn = CFrame.new(0, math.sin(group.action * math.pi) * 1.6, 0) * CFrame.Angles(0, 0, math.sin(group.action * math.pi) * 0.5)
		elseif axis == "flame" then
			turn = CFrame.new(math.sin(self.clock * 37) * 0.25, math.sin(self.clock * 23) * 0.15, 0) * CFrame.Angles(0, 0, math.sin(self.clock * 31) * 0.07)
		elseif axis == "burst" then
			-- the flame hides inside the tube when it is off
			turn = CFrame.new((1 - math.min(1, group.action * 2)) * 2.9, 0, 0)
		end
		moves[name] = base * CFrame.new(group.at) * turn * CFrame.new(-group.at)
	end

	local cframes = table.create(#self.items)
	for i, item in self.items do
		cframes[i] = (moves[item.group] or base) * item.offset
	end
	workspace:BulkMoveTo(self.parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

function CarModel:destroy()
	self.model:Destroy()
end

return CarModel
