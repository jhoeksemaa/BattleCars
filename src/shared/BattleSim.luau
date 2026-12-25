-- Plays a whole fight in one go and returns a recording. Only the server runs this.
-- It is a small 2D physics simulation: each car is one rigid shape with two wheels.
local Build = require(script.Parent.Build)
local Catalog = require(script.Parent.Catalog)

local DT = 1 / 60
local FRAME_EVERY = 3 -- record 20 frames per second
local GRAVITY = 55
local ITERATIONS = 5
local ARENA_HALF = 30
local CLOSE_AT = 7 -- the walls start closing in after this many seconds
local CLOSE_SPEED = 2
local CLOSE_MIN = 5
local WALL_DAMAGE = 0.28 -- part of max health per second while touching a closing wall
local HEAT_AT = 26 -- after this both cars overheat, so every fight ends
local HEAT_DAMAGE = 0.09
local NOSE_WEIGHT = 40
local MAX_TIME = 40
local DRIVE_TILT = 0.2 -- how much driving tips a car backwards (1 = real physics, which is all wheelies)
local BALANCE = 30 -- pulls a tilted car back onto its wheels

local BattleSim = { CLOSE_AT = CLOSE_AT, ARENA_HALF = ARENA_HALF, FRAME_TIME = DT * FRAME_EVERY, FRAME_BYTES = 16 }

function BattleSim.wallAt(t: number): number
	return math.max(CLOSE_MIN, ARENA_HALF - math.max(0, t - CLOSE_AT) * CLOSE_SPEED)
end

-- World position of a point on the car.
local function toWorld(car, lx: number, ly: number): (number, number)
	lx *= car.f
	return car.x + lx * car.cos - ly * car.sin, car.y + lx * car.sin + ly * car.cos
end

-- Weapons are bolted on level, even when a big front wheel lifts the nose.
-- dx is how far along the weapon the point is.
local function alongWeapon(car, weapon, dx: number): (number, number)
	local x, y = toWorld(car, weapon.x, weapon.y)
	local angle = car.angle - car.rest * car.f
	return x + dx * car.f * math.cos(angle), y + dx * car.f * math.sin(angle)
end

local function refresh(car)
	car.cos, car.sin = math.cos(car.angle), math.sin(car.angle)
	local hull = car.body.hull
	local n = #hull
	for i = 1, n do
		-- a mirrored car needs its points in reverse order to stay counter-clockwise
		local p = hull[if car.f > 0 then i else n + 1 - i]
		car.px[i], car.py[i] = toWorld(car, p[1], p[2])
	end
	for i, axle in car.body.axles do
		car.wx[i], car.wy[i] = toWorld(car, axle[1], axle[2])
	end
end

local function newCar(build: Build.BuildData, facing: number)
	local body = Catalog.byId[build.body]
	local wheels = { Catalog.byId[build.wheels[1]], Catalog.byId[build.wheels[2]] } -- back, front
	local mass = body.mass + wheels[1].radius + wheels[2].radius
	local rest, height = Build.stance(build)
	local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
	for _, p in body.hull do
		minX, maxX = math.min(minX, p[1]), math.max(maxX, p[1])
		minY, maxY = math.min(minY, p[2]), math.max(maxY, p[2])
	end
	local hp = Build.maxHp(build)
	local car = {
		body = body, wheels = wheels, f = facing,
		x = -facing * 18, y = height, angle = rest * facing, rest = rest, vx = 0, vy = 0, w = 0,
		cos = 1, sin = 0,
		invMass = 1 / mass,
		invInertia = 12 / (mass * ((maxX - minX) ^ 2 + (maxY - minY) ^ 2)) * 0.8,
		hp = hp, maxHp = hp, power = 1, heal = 0,
		px = {}, py = {}, wx = {}, wy = {},
		grounded = false, upset = 0, behind = 0, drive = 0, clinch = 0, retreat = 0, ram = 0, ramTime = 0, squeeze = 0, squeezeTime = 0,
		weapons = {}, gadgets = {},
	}
	for i, id in build.slots do
		if id ~= "" then
			local part, mult = Catalog.byId[id], Build.mult(build, id)
			if part.kind == "weapon" then
				table.insert(car.weapons, {
					part = part, slot = i, x = body.slots[i].x, y = body.slots[i].y,
					damage = part.damage * mult, timer = 0.5, pending = 0, flush = 0,
				})
			elseif part.effect == "power" then
				car.power += part.amount * mult
			elseif part.effect == "heal" then
				car.heal += part.amount * mult
			elseif part.every then
				table.insert(car.gadgets, { part = part, slot = i, amount = part.amount * mult, timer = 0.8 })
			end
		end
	end
	refresh(car)
	return car
end

-- Pushes car a along (nx, ny) at point (px, py), and b the other way. b is nil for walls and floor.
local function collide(a, b, px, py, nx, ny, depth, friction, surfaceSpeed, tilt)
	local rax, ray = px - a.x, py - a.y
	local rbx, rby = 0, 0
	local vx, vy = a.vx - a.w * ray, a.vy + a.w * rax
	if b then
		rbx, rby = px - b.x, py - b.y
		vx -= b.vx - b.w * rby
		vy -= b.vy + b.w * rbx
	end
	local function massAlong(dx, dy)
		local ca = rax * dy - ray * dx
		local k = a.invMass + ca * ca * a.invInertia
		if b then
			local cb = rbx * dy - rby * dx
			k += b.invMass + cb * cb * b.invInertia
		end
		return k
	end
	local bias = math.min(6, math.max(0, depth - 0.04) * 10)
	local j = (bias - (vx * nx + vy * ny)) / massAlong(nx, ny)
	if j <= 0 then
		return
	end
	local tx, ty = ny, -nx
	local limit = friction * j
	local jt = math.clamp((surfaceSpeed - (vx * tx + vy * ty)) / massAlong(tx, ty), -limit, limit)
	local ix, iy = nx * j + tx * jt, ny * j + ty * jt
	a.vx += ix * a.invMass
	a.vy += iy * a.invMass
	a.w += (rax * iy - ray * ix * (tilt or 1)) * a.invInertia
	if b then
		b.vx -= ix * b.invMass
		b.vy -= iy * b.invMass
		b.w -= (rbx * iy - rby * ix) * b.invInertia
	end
end

-- Closest point of a car's outline to (x, y). Distance is negative when the point is inside.
local function hullDistance(car, x: number, y: number): (number, number, number)
	local px, py, n = car.px, car.py, #car.px
	local best, bnx, bny = math.huge, 0, 0
	local inside, inDist, inx, iny = true, -math.huge, 0, 0
	for i = 1, n do
		local k = i % n + 1
		local ex, ey = px[k] - px[i], py[k] - py[i]
		local len = math.sqrt(ex * ex + ey * ey)
		local nx, ny = ey / len, -ex / len
		local d = (x - px[i]) * nx + (y - py[i]) * ny
		if d > 0 then
			inside = false
		end
		if d > inDist then
			inDist, inx, iny = d, nx, ny
		end
		local t = math.clamp(((x - px[i]) * ex + (y - py[i]) * ey) / (len * len), 0, 1)
		local dx, dy = x - (px[i] + ex * t), y - (py[i] + ey * t)
		local dist = math.sqrt(dx * dx + dy * dy)
		if dist < best then
			best = dist
			if dist > 1e-6 then
				bnx, bny = dx / dist, dy / dist
			end
		end
	end
	if inside then
		return inDist, inx, iny
	end
	return best, bnx, bny
end

-- Does a circle touch the car (hull or wheels)?
local function touches(car, x: number, y: number, r: number): boolean
	if hullDistance(car, x, y) < r then
		return true
	end
	for i = 1, #car.wx do
		local dx, dy = x - car.wx[i], y - car.wy[i]
		local reach = r + car.wheels[i].radius
		if dx * dx + dy * dy < reach * reach then
			return true
		end
	end
	return false
end

-- Largest gap between two hulls measured along a's sides. Negative means overlap.
local function separation(a, b): (number, number, number)
	local best, bnx, bny = -math.huge, 0, 0
	local n = #a.px
	for i = 1, n do
		local k = i % n + 1
		local ex, ey = a.px[k] - a.px[i], a.py[k] - a.py[i]
		local len = math.sqrt(ex * ex + ey * ey)
		local nx, ny = ey / len, -ex / len
		local gap = math.huge
		for q = 1, #b.px do
			gap = math.min(gap, (b.px[q] - a.px[i]) * nx + (b.py[q] - a.py[i]) * ny)
		end
		if gap > best then
			best, bnx, bny = gap, nx, ny
		end
	end
	return best, bnx, bny
end

local function carContacts(a, b, out)
	local gapA, ax, ay = separation(a, b)
	local gapB, bx, by = separation(b, a)
	if gapA < 0 and gapB < 0 then
		-- normal that pushes a away from b
		local nx, ny, depth = -ax, -ay, -gapA
		if gapB > gapA then
			nx, ny, depth = bx, by, -gapB
		end
		local found = false
		for i = 1, #a.px do
			if hullDistance(b, a.px[i], a.py[i]) <= 0 then
				table.insert(out, { a, b, a.px[i], a.py[i], nx, ny, depth, 0.3, 0 })
				found = true
			end
		end
		for i = 1, #b.px do
			if hullDistance(a, b.px[i], b.py[i]) <= 0 then
				table.insert(out, { a, b, b.px[i], b.py[i], nx, ny, depth, 0.3, 0 })
				found = true
			end
		end
		if not found then
			table.insert(out, { a, b, (a.x + b.x) / 2, (a.y + b.y) / 2, nx, ny, depth, 0.3, 0 })
		end
	end
	-- wheels against the other hull
	for _, pair in { { a, b }, { b, a } } do
		local car, other = pair[1], pair[2]
		for i = 1, #car.wx do
			local r = car.wheels[i].radius
			local d, nx, ny = hullDistance(other, car.wx[i], car.wy[i])
			if d < r then
				table.insert(out, { car, other, car.wx[i] - nx * r, car.wy[i] - ny * r, nx, ny, r - d, 0.7, car.drive * car.wheels[i].speed * 0.6 })
			end
		end
	end
	-- wheels against wheels
	for i = 1, #a.wx do
		for k = 1, #b.wx do
			local dx, dy = a.wx[i] - b.wx[k], a.wy[i] - b.wy[k]
			local d = math.sqrt(dx * dx + dy * dy)
			local r = a.wheels[i].radius + b.wheels[k].radius
			if d < r and d > 1e-6 then
				local nx, ny = dx / d, dy / d
				table.insert(out, { a, b, b.wx[k] + nx * b.wheels[k].radius, b.wy[k] + ny * b.wheels[k].radius, nx, ny, r - d, 0.3, 0 })
			end
		end
	end
end

local function arenaContacts(car, wall: number, out): boolean
	local hitWall = false
	car.grounded = false
	local function side(x, y, radius)
		if x - radius < -wall then
			table.insert(out, { car, nil, -wall, y, 1, 0, -wall - x + radius, 0.1, 0 })
			hitWall = true
		elseif x + radius > wall then
			table.insert(out, { car, nil, wall, y, -1, 0, x + radius - wall, 0.1, 0 })
			hitWall = true
		end
	end
	for i = 1, #car.wx do
		local r, drive = car.wheels[i].radius, car.drive * car.wheels[i].speed
		if car.wy[i] < r + 0.02 then
			table.insert(out, { car, nil, car.wx[i], 0, 0, 1, r - car.wy[i], car.wheels[i].grip, drive, DRIVE_TILT })
			car.grounded = true
		end
		side(car.wx[i], car.wy[i], r)
	end
	for i = 1, #car.px do
		if car.py[i] < 0 then
			table.insert(out, { car, nil, car.px[i], 0, 0, 1, -car.py[i], 0.35, 0 })
		end
		side(car.px[i], car.py[i], 0)
	end
	return hitWall
end

-- Returns { winner = 1 or 2, duration, frames = buffer, events, hp = { left, right } }
function BattleSim.run(buildA: Build.BuildData, buildB: Build.BuildData, rng: () -> number)
	local cars = { newCar(buildA, 1), newCar(buildB, -1) }
	local events = {}
	local shots = {}
	local shotId = 0
	local frames = {}
	local t = 0

	for _, car in cars do
		car.vx = car.f * rng() * 4
		car.w = (rng() - 0.5) * 0.6
		for _, weapon in car.weapons do
			weapon.timer = 0.3 + rng() * 0.5
		end
	end

	local function round(n)
		return math.floor(n * 100 + 0.5) / 100
	end
	local function event(kind, ...)
		table.insert(events, { round(t), kind, ... })
	end
	-- source is the id of the part that did it, or "wall"
	local function hurt(target: number, amount: number, x: number, y: number, source: string)
		cars[target].hp -= amount
		event("hit", target, math.max(1, math.floor(amount + 0.5)), round(x), round(y), source)
	end
	local function push(car, dx, dy, x, y)
		car.vx += dx
		car.vy += dy
		car.w = math.clamp(car.w + ((x - car.x) * dy - (y - car.y) * dx) * 0.05, -7, 7)
	end
	local function record()
		for _, car in cars do
			local angle = (car.angle + math.pi) % (2 * math.pi) - math.pi
			local health = math.floor(math.clamp(car.hp / car.maxHp, 0, 1) * 10000 + 0.5)
			table.insert(frames, math.clamp(math.floor(car.x * 100), -32768, 32767))
			table.insert(frames, math.clamp(math.floor(car.y * 100), -32768, 32767))
			table.insert(frames, math.floor(angle * 10000))
			table.insert(frames, health * 2 + (if car.f > 0 then 1 else 0))
		end
	end

	local function useWeapon(index: number, weapon)
		local car, enemyIndex = cars[index], 3 - index
		local enemy = cars[enemyIndex]
		local part = weapon.part
		weapon.timer -= DT
		local hx, hy = alongWeapon(car, weapon, part.reach)
		local damage = weapon.damage * car.power

		if part.mode == "contact" then
			local hit = touches(enemy, hx, hy, part.size)
			if not hit then
				-- the middle of the weapon hurts too
				local mx, my = alongWeapon(car, weapon, part.reach / 2)
				hit = touches(enemy, mx, my, part.size * 0.6)
			end
			if hit then
				weapon.pending += damage * DT
				weapon.flush += DT
				if weapon.flush >= 0.25 then
					hurt(enemyIndex, weapon.pending, hx, hy, part.id)
					push(enemy, car.f * 1.2, 2.6, hx, hy)
					weapon.pending, weapon.flush = 0, 0
				end
			end
		elseif part.mode == "swing" then
			if weapon.timer <= 0 and touches(enemy, hx, hy, part.size + 1) then
				weapon.timer = part.every
				weapon.strike = 0.18 -- the hammer needs a moment to come down
				event("swing", index, weapon.slot)
			end
			if weapon.strike then
				weapon.strike -= DT
				if weapon.strike <= 0 then
					weapon.strike = nil
					if touches(enemy, hx, hy, part.size) then
						hurt(enemyIndex, damage, hx, hy, part.id)
						push(enemy, car.f * part.knock, part.knock * 0.4, hx, hy)
					end
				end
			end
		elseif part.mode == "fork" then
			if weapon.timer <= 0 and touches(enemy, hx, hy, part.size) then
				weapon.timer = part.every
				event("swing", index, weapon.slot)
				hurt(enemyIndex, damage * part.every, hx, hy, part.id)
				push(enemy, car.f * 2, part.knock, hx, hy)
			end
		elseif part.mode == "shot" then
			if weapon.timer <= 0 then
				weapon.timer = part.every
				shotId += 1
				local angle = car.angle - car.rest * car.f
				local dx, dy = car.f * math.cos(angle), car.f * math.sin(angle)
				table.insert(shots, {
					id = shotId, owner = index, part = part, damage = damage,
					x = hx, y = hy, vx = dx * part.shotSpeed, vy = dy * part.shotSpeed,
				})
				event("shot", index, part.id, shotId, round(hx), round(hy), round(dx * part.shotSpeed), round(dy * part.shotSpeed))
				car.vx -= dx * part.knock * 0.25
			end
		elseif part.mode == "zap" then
			local ox, oy = toWorld(car, weapon.x + 1, weapon.y + 1)
			local dx, dy = enemy.x - ox, enemy.y - oy
			if weapon.timer <= 0 and dx * dx + dy * dy < part.reach * part.reach then
				weapon.timer = part.every
				event("zap", index, round(ox), round(oy), round(enemy.x), round(enemy.y))
				hurt(enemyIndex, damage, enemy.x, enemy.y, part.id)
				push(enemy, car.f * part.knock, part.knock, enemy.x, enemy.y)
			end
		end
	end

	local function useGadget(index: number, gadget)
		local car, enemy = cars[index], cars[3 - index]
		gadget.timer -= DT
		if gadget.timer > 0 then
			return
		end
		local ahead = (enemy.x - car.x) * car.f
		local effect = gadget.part.effect
		if effect == "boost" and car.grounded and car.cos > 0.5 then
			car.vx += car.f * 14
			car.retreat = 0
			car.ram, car.ramTime = gadget.amount, 1.2
		elseif effect == "jump" and car.grounded and math.abs(ahead) < 11 then
			car.vy += 13
			hurt(3 - index, gadget.amount, enemy.x, 0.5, gadget.part.id)
			push(enemy, 0, 9, enemy.x + car.f * 2, enemy.y)
		elseif effect == "pull" and math.abs(ahead) < 24 and math.abs(ahead) > 3 then
			enemy.vx += (if car.x > enemy.x then 1 else -1) * 12
			hurt(3 - index, gadget.amount, enemy.x, enemy.y, gadget.part.id)
		else
			return
		end
		gadget.timer = gadget.part.every
		event("gadget", index, gadget.slot)
	end

	local step = 0
	record()
	while t < MAX_TIME do
		step += 1
		t = step * DT
		local wall = BattleSim.wallAt(t)

		for i, car in cars do
			local enemy = cars[3 - i]
			local ahead = (enemy.x - car.x) * car.f
			car.drive = if ahead > 0 then car.f else -car.f
			-- pushing nose to nose for a while: back up and charge again
			car.clinch = if math.abs(ahead) < 9 then car.clinch + DT else 0
			if car.clinch > 2 then
				car.clinch = -rng() * 1.5
				car.retreat = 0.45
			end
			car.retreat -= DT
			if car.retreat > 0 then
				car.drive = -car.drive
			end
			car.ramTime -= DT
			car.vy -= GRAVITY * DT

			-- enemy got behind us: turn around
			car.behind = if ahead < -2 and car.grounded and car.cos > 0.7 then car.behind + DT else 0
			if car.behind > 0.5 then
				car.behind = 0
				car.f = -car.f
				car.angle = -car.angle
			end

			-- on its roof or side for too long: hop back onto the wheels
			car.upset = if car.cos < 0.4 then car.upset + DT else 0
			if car.upset > 1.3 then
				car.upset = 0
				local angle = (car.angle + math.pi) % (2 * math.pi) - math.pi
				car.vy = 17
				car.vx = (if ahead > 0 then -car.f else car.f) * 9 -- away from the enemy, to have room
				car.w = -angle / (2 * 17 / GRAVITY)
				event("hop", i)
			end
			-- a heavy front wheel keeps the nose down
			local lean = math.sin(car.angle * car.f - car.rest)
			if lean > 0 and car.wheels[2].radius > car.wheels[1].radius then
				car.w -= car.f * lean * NOSE_WEIGHT * (car.wheels[2].radius - car.wheels[1].radius) * DT
			end
			if car.grounded and car.cos > 0.4 then
				car.w -= math.sin(car.angle - car.rest * car.f) * BALANCE * DT
			end
			if car.heal > 0 then
				car.hp = math.min(car.maxHp, car.hp + car.heal * DT)
			end
		end

		for i, car in cars do
			for _, weapon in car.weapons do
				useWeapon(i, weapon)
			end
			for _, gadget in car.gadgets do
				useGadget(i, gadget)
			end
		end

		for s = #shots, 1, -1 do
			local shot = shots[s]
			shot.x += shot.vx * DT
			shot.y += shot.vy * DT
			local target = 3 - shot.owner
			local hit = touches(cars[target], shot.x, shot.y, shot.part.size)
			if hit or shot.y < 0 or shot.y > 40 or math.abs(shot.x) > wall then
				event("boom", shot.id, round(shot.x), round(shot.y))
				if hit then
					hurt(target, shot.damage, shot.x, shot.y, shot.part.id)
					push(cars[target], math.sign(shot.vx) * shot.part.knock, shot.part.knock * 0.5, shot.x, shot.y)
				end
				table.remove(shots, s)
			end
		end

		local contacts = {}
		for i, car in cars do
			local hitWall = arenaContacts(car, wall, contacts)
			if hitWall and t > CLOSE_AT then
				car.squeeze += car.maxHp * WALL_DAMAGE * DT
				car.squeezeTime += DT
				if car.squeezeTime >= 0.25 then
					hurt(i, car.squeeze, if car.x > 0 then wall else -wall, car.y, "wall")
					car.squeeze, car.squeezeTime = 0, 0
				end
			end
		end
		local before = #contacts
		carContacts(cars[1], cars[2], contacts)
		for i, car in cars do
			if #contacts > before and car.ramTime > 0 then
				car.ramTime = 0
				hurt(3 - i, car.ram, contacts[#contacts][3], contacts[#contacts][4], "booster")
			end
			if t > HEAT_AT then
				car.hp -= car.maxHp * HEAT_DAMAGE * DT
			end
		end
		for _ = 1, ITERATIONS do
			for _, c in contacts do
				collide(c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9], c[10])
			end
		end
		for _, car in cars do
			car.w = math.clamp(car.w, -12, 12) * 0.995
			car.x += car.vx * DT
			car.y += car.vy * DT
			car.angle += car.w * DT
			refresh(car)
		end

		if step % FRAME_EVERY == 0 then
			record()
		end
		if cars[1].hp <= 0 or cars[2].hp <= 0 then
			break
		end
	end

	-- first to zero loses; when time runs out the healthiest car wins
	local shareA, shareB = cars[1].hp / cars[1].maxHp, cars[2].hp / cars[2].maxHp
	local winner = if shareA >= shareB then 1 else 2
	record()

	local buf = buffer.create(#frames * 2)
	for i, value in frames do
		if i % 4 == 0 then
			buffer.writeu16(buf, (i - 1) * 2, value)
		else
			buffer.writei16(buf, (i - 1) * 2, value)
		end
	end
	return {
		winner = winner,
		duration = (#frames / 8 - 1) * BattleSim.FRAME_TIME,
		frames = buf,
		events = events,
		maxHp = { math.floor(cars[1].maxHp + 0.5), math.floor(cars[2].maxHp + 0.5) },
	}
end

return BattleSim
