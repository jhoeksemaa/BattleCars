-- Paints flat shapes that look cut out of coloured paper: every shape has a light plane on top,
-- its own colour in the middle and a shadow plane below. Light is warm and yellow, shadow is violet.
-- Shapes are slabs centred on z = 0, so they look the same from both sides.
-- A shape with a larger depth lies on top of a shape with a smaller depth.
local Paint = {}
Paint.__index = Paint

local rgb = Color3.fromHex
local LIGHT, SHADOW = rgb("fff3a6"), rgb("3a1a52")

function Paint.new(parent: Instance)
	return setmetatable({ parent = parent, items = {}, group = "body", at = CFrame.identity, thin = 1 }, Paint)
end

-- tone from -1 (shadow) to 1 (light)
function Paint.shade(color: Color3, tone: number): Color3
	if tone >= 0 then
		return color:Lerp(LIGHT, math.min(tone, 1) * 0.5)
	end
	return color:Lerp(SHADOW, math.min(-tone, 1) * 0.6)
end

function Paint:add(part: BasePart, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.CFrame = self.at * offset
	part.Parent = self.parent
	table.insert(self.items, { part = part, group = self.group, offset = self.at * offset })
	return part
end

-- One triangle, built from two wedges.
function Paint:triangle(a: Vector2, b: Vector2, c: Vector2, depth: number, color: Color3, material: Enum.Material?)
	local ab, bc, ca = (b - a).Magnitude, (c - b).Magnitude, (a - c).Magnitude
	if bc >= ab and bc >= ca then
		a, b, c = b, c, a
	elseif ca >= ab and ca >= bc then
		a, b, c = c, a, b
	end
	-- a to b is now the longest side, c is the point above it
	local along = (b - a).Unit
	local foot = a + along * (c - a):Dot(along)
	local height = (c - foot).Magnitude
	if height < 0.03 then
		return
	end
	local up = (c - foot).Unit
	local y = Vector3.new(up.X, up.Y, 0)
	for _, corner in { a, b } do
		local length = (foot - corner).Magnitude
		if length > 0.02 then
			local dir = (foot - corner).Unit
			local z = Vector3.new(dir.X, dir.Y, 0)
			local middle = (corner + c) / 2
			-- slightly oversized, so no gaps show between triangles
			self:add(
				Instance.new("WedgePart"),
				Vector3.new(depth * self.thin, height + 0.03, length + 0.03),
				CFrame.fromMatrix(Vector3.new(middle.X, middle.Y, 0), y:Cross(z), y, z),
				color,
				material
			)
		end
	end
end

-- Keeps the part of a shape on one side of a line through (0, height) with a slope.
local function slice(points: { Vector2 }, height: number, slope: number, above: boolean): { Vector2 }
	local function side(p: Vector2): number
		local d = p.Y - (height + p.X * slope)
		return if above then d else -d
	end
	local result = {}
	for i, a in points do
		local b = points[i % #points + 1]
		local da, db = side(a), side(b)
		if da >= 0 then
			table.insert(result, a)
		end
		if (da >= 0) ~= (db >= 0) then
			table.insert(result, a:Lerp(b, da / (da - db)))
		end
	end
	return result
end

local function cross(a: Vector2, b: Vector2, c: Vector2): number
	return (b.X - a.X) * (c.Y - a.Y) - (b.Y - a.Y) * (c.X - a.X)
end

-- Splits a simple shape into triangles by cutting off its corners one by one.
local function triangulate(points: { Vector2 }): { { Vector2 } }
	local left = {}
	local area = 0
	for i, a in points do
		local b = points[i % #points + 1]
		area += a.X * b.Y - b.X * a.Y
		if (a - b).Magnitude > 0.01 then
			table.insert(left, a)
		end
	end
	if area < 0 then
		local flipped = {}
		for i = #left, 1, -1 do
			table.insert(flipped, left[i])
		end
		left = flipped
	end
	local triangles = {}
	while #left > 2 do
		local cut = nil
		for i = 1, #left do
			local a, b, c = left[(i - 2) % #left + 1], left[i], left[i % #left + 1]
			if cross(a, b, c) > 1e-6 then
				local clear = true
				for _, p in left do
					if p ~= a and p ~= b and p ~= c and cross(a, b, p) >= 0 and cross(b, c, p) >= 0 and cross(c, a, p) >= 0 then
						clear = false
						break
					end
				end
				if clear then
					table.insert(triangles, { a, b, c })
					cut = i
					break
				end
			end
		end
		table.remove(left, cut or 1) -- a flat corner has no triangle, it can simply go
	end
	return triangles
end

-- A painted shape. outline is a flat list: { x1, y1, x2, y2, ... }
-- It gets three clean planes: light on top, the plain colour, and shadow below.
-- options: contrast = how strong the planes are (under 0.2 means one flat colour), tone = lighter or darker,
-- turn = degrees, x and y = move the shape
function Paint:poly(outline: { number }, depth: number, color: Color3, options: any?)
	local o = options or {}
	local contrast, tone = o.contrast or 0.45, o.tone or 0
	local turn, ox, oy = math.rad(o.turn or 0), o.x or 0, o.y or 0
	local points = {}
	local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
	for i = 1, #outline, 2 do
		local x, y = outline[i], outline[i + 1]
		local p = Vector2.new(ox + x * math.cos(turn) - y * math.sin(turn), oy + x * math.sin(turn) + y * math.cos(turn))
		table.insert(points, p)
		minX, maxX = math.min(minX, p.X), math.max(maxX, p.X)
		minY, maxY = math.min(minY, p.Y), math.max(maxY, p.Y)
	end
	local function fill(shape: { Vector2 }, extra: number, layer: number)
		local shade = Paint.shade(color, tone + extra)
		for _, t in triangulate(shape) do
			self:triangle(t[1], t[2], t[3], depth + layer * 0.02, shade, o.material)
		end
	end
	local w, h = maxX - minX, maxY - minY
	if contrast < 0.2 or math.min(w, h) < 0.35 then
		fill(points, 0, 0)
		return
	end
	-- the planes are cut at a slight slant, that keeps them from looking like stripes
	local middle = (minX + maxX) / 2
	local slope = math.clamp(h / math.max(w, 0.1) * 0.22, 0.03, 0.25)
	local high, low = minY + h * 0.7, minY + h * 0.3
	local body = slice(points, high - middle * slope, slope, false)
	fill(slice(points, high - middle * slope, slope, true), contrast * 0.75, 2)
	fill(slice(body, low + middle * slope, -slope, true), 0, 0)
	fill(slice(body, low + middle * slope, -slope, false), -contrast * 0.85, 1)
end

-- Straight block, cheap. tilt in degrees.
function Paint:box(x, y, w, h, depth, color: Color3, tilt: number?, material: Enum.Material?)
	return self:add(Instance.new("Part"), Vector3.new(w, h, depth * self.thin), CFrame.new(x, y, 0) * CFrame.Angles(0, 0, math.rad(tilt or 0)), color, material)
end

function Paint:disc(x, y, diameter, depth, color: Color3, material: Enum.Material?)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	return self:add(part, Vector3.new(depth * self.thin, diameter, diameter), CFrame.new(x, y, 0) * CFrame.Angles(0, math.pi / 2, 0), color, material)
end

-- Cut like a gem: slices with alternating shades
function Paint:gem(x, y, radius, sides, depth, color: Color3, contrast: number?)
	local c = contrast or 0.5
	local tones = { 0.7, -0.1, 0.35, -0.6, 0.1, -0.35 }
	for i = 0, sides - 1 do
		local a, b = i / sides * math.pi * 2, (i + 1) / sides * math.pi * 2
		self:triangle(
			Vector2.new(x, y),
			Vector2.new(x + math.cos(a) * radius, y + math.sin(a) * radius),
			Vector2.new(x + math.cos(b) * radius, y + math.sin(b) * radius),
			depth + i % 2 * 0.012,
			Paint.shade(color, tones[i % #tones + 1] * c + math.sin((a + b) / 2) * c * 0.6)
		)
	end
end

-- Big round bolt with a slot, the kind that holds junk together
function Paint:bolt(x, y, diameter, depth, color: Color3, turn: number?)
	self:disc(x, y, diameter, depth, Paint.shade(color, -0.7))
	self:disc(x + diameter * 0.02, y + diameter * 0.04, diameter * 0.84, depth + 0.05, color)
	self:disc(x + diameter * 0.03, y + diameter * 0.06, diameter * 0.62, depth + 0.1, Paint.shade(color, 0.45))
	self:box(x, y, diameter * 0.6, diameter * 0.15, depth + 0.15, Paint.shade(color, -0.95), turn or 35)
end

-- Slanted warning stripes inside a bar from (x, y) with length and height
function Paint:stripes(x, y, length, height, depth, light: Color3, dark: Color3, turn: number?)
	local angle = math.rad(turn or 0)
	local function put(px, py)
		return x + px * math.cos(angle) - py * math.sin(angle), y + px * math.sin(angle) + py * math.cos(angle)
	end
	self:box(x, y, length, height, depth, light, turn)
	local step = height * 1.15
	local count = math.floor(length / (step * 2))
	for i = 1, count do
		local left = -length / 2 + (i - 0.75) * length / count
		local x1, y1 = put(left, -height / 2)
		local x2, y2 = put(left + step, -height / 2)
		local x3, y3 = put(left + step + height * 0.6, height / 2)
		local x4, y4 = put(left + height * 0.6, height / 2)
		self:triangle(Vector2.new(x1, y1), Vector2.new(x2, y2), Vector2.new(x3, y3), depth + 0.05, dark)
		self:triangle(Vector2.new(x1, y1), Vector2.new(x3, y3), Vector2.new(x4, y4), depth + 0.05, Paint.shade(dark, 0.12))
	end
end

return Paint
