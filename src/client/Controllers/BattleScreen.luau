-- Plays the recording of a fight that the server made.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BattleSim = require(ReplicatedStorage.Shared.BattleSim)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local CarModel = require(script.Parent.CarModel)
local Paint = require(script.Parent.Paint)
local Scenery = require(script.Parent.Scenery)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local rgb = Color3.fromHex
local ORIGIN = Scenery.ARENA
local FOV = 30
local COUNTDOWN = 3
local RISE = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local AFTERMATH = 2 -- seconds between the end of the fight and the result

local BattleScreen = { MY_SCARF = rgb("2f7fd8"), ENEMY_SCARF = rgb("e2483d") }

local function readCar(frames: buffer, frame: number, car: number)
	local at = (frame * 2 + car - 1) * BattleSim.FRAME_BYTES / 2
	local packed = buffer.readu16(frames, at + 6)
	return {
		x = buffer.readi16(frames, at) / 100,
		y = buffer.readi16(frames, at + 2) / 100,
		angle = buffer.readi16(frames, at + 4) / 10000,
		health = packed // 2 / 10000,
		yaw = if packed % 2 == 1 then 0 else math.pi,
	}
end

-- Shows the fight and waits until the player closes the result.
function BattleScreen.play(gui: ScreenGui, arena, data)
	local camera = workspace.CurrentCamera
	local fight = data.fight
	local frames, frameCount = fight.frames, buffer.len(fight.frames) / BattleSim.FRAME_BYTES
	local effects = Instance.new("Folder")
	effects.Name = "Effects"
	effects.Parent = workspace

	local cars = {
		CarModel.new(data.mine, workspace, BattleScreen.MY_SCARF),
		CarModel.new(data.opponent.build, workspace, BattleScreen.ENEMY_SCARF),
	}
	local yaws = { 0, math.pi }
	local lastX = {}

	-- names and thin health bars, straight on the scenery
	local root = Ui.frame(gui, 0, 0, 1, 1)
	root.Name = "Battle"
	Ui.vignette(root)
	local bars, barTexts = {}, {}
	for i, name in { "You", data.opponent.name } do
		local left = i == 1
		local side = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
		local x = if left then 0.025 else 0.595
		local back = Ui.frame(root, x, 0.03, 0.38, 0.026, Ui.WHITE, 0.65)
		bars[i] = Ui.frame(back, if left then 0 else 1, 0, 1, 1, Ui.WHITE)
		bars[i].AnchorPoint = Vector2.new(if left then 0 else 1, 0)
		Ui.shadowed(Ui.label(root, name:upper(), x, 0.065, 0.3, 0.075, 32, Ui.CREAM, side)).Position = UDim2.fromScale(if left then x else x + 0.08, 0.065)
		Ui.icon(root, "heart", if left then 0.375 else 0.595, 0.07, 0.03, 0.055)
		barTexts[i] = Ui.shadowed(Ui.label(root, "", if left then 0.27 else 0.63, 0.065, 0.1, 0.065, 30, nil, if left then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left))
	end
	local timer = Ui.shadowed(Ui.label(root, "", 0.44, 0.0, 0.12, 0.12, 54, Ui.YELLOW))
	local banner = Ui.paper(root, 0.37, 0.29, 0.26, 0.11, -2, Ui.RED)
	local big = Ui.label(banner, "", 0.04, 0.04, 0.92, 0.92, 100, Ui.CREAM)

	local shake, excitement = 0, 0

	-- running sounds: engines, and one for every kind of blade or flame in this fight
	local loops = { engine = Sounds.loop("engine") }
	local LOOP_FOR = { buzzsaw = "saw", megasaw = "saw", drill = "drill", flamer = "flame" }
	for _, build in { data.mine, data.opponent.build } do
		for _, id in build.slots do
			local name = LOOP_FOR[id]
			if name and not loops[name] then
				loops[name] = Sounds.loop(name)
			end
		end
	end
	local HIT_SOUND = { hammer = "smack", fork = "smack", booster = "smack", zapper = "zap", magnet = "metal2", spring = "boing", wall = "metal1" }
	local lastClang = 0

	local function piece(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, class: string?): any
		local part = Instance.new(class or "Part")
		part.Anchored = true
		part.CanCollide = false
		part.Size = size
		part.CFrame = cf
		part.Color = color
		part.Material = material or Enum.Material.SmoothPlastic
		part.Parent = effects
		return part
	end

	-- small blocks that fly away and fall
	local function sparks(x: number, y: number, count: number, color: Color3, speed: number)
		for _ = 1, count do
			local size = 0.2 + math.random() * 0.35
			local part = piece(Vector3.new(0.1, size, size * 2), ORIGIN * CFrame.new(x, y, 2) * CFrame.Angles(0, math.pi / 2, math.random() * 6), color, Enum.Material.Neon, "WedgePart")
			part.Anchored = false
			part.AssemblyLinearVelocity = Vector3.new((math.random() - 0.5) * 2, math.random(), (math.random() - 0.3)) * speed
			Debris:AddItem(part, 0.6)
		end
	end

	-- jagged star that flashes where something hits
	local function flash(x: number, y: number, size: number)
		local model = Instance.new("Model")
		model.Parent = effects
		local paint = Paint.new(model)
		for layer, color in { rgb("ff8a1a"), rgb("ffe45a") } do
			local r = size * (if layer == 1 then 1 else 0.6)
			local turn = math.random() * 6
			for i = 0, 6 do
				local a = turn + i / 7 * math.pi * 2
				local tip = r * (0.75 + math.random() * 0.5)
				paint:triangle(
					Vector2.new(math.cos(a - 0.5) * r * 0.45, math.sin(a - 0.5) * r * 0.45),
					Vector2.new(math.cos(a + 0.5) * r * 0.45, math.sin(a + 0.5) * r * 0.45),
					Vector2.new(math.cos(a) * tip, math.sin(a) * tip),
					0.1, color
				)
				paint:triangle(
					Vector2.zero,
					Vector2.new(math.cos(a - 0.5) * r * 0.5, math.sin(a - 0.5) * r * 0.5),
					Vector2.new(math.cos(a + 0.5) * r * 0.5, math.sin(a + 0.5) * r * 0.5),
					0.1, color
				)
			end
			for _, item in paint.items do
				item.part.CFrame = ORIGIN * CFrame.new(x, y, 2 + layer * 0.15) * item.offset
			end
			paint.items = {}
		end
		Debris:AddItem(model, 0.09)
	end

	local function damageNumber(x: number, y: number, amount: number, mine: boolean)
		local at = camera:WorldToScreenPoint((ORIGIN * CFrame.new(x + (math.random() - 0.5) * 3, y + 1.5, 0)).Position)
		local label = Ui.shadowed(Ui.label(root, tostring(amount), 0, 0, 0.12, 0.1, 40 + math.min(amount, 40), if mine then rgb("ff6a4a") else Ui.YELLOW))
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromOffset(at.X, at.Y)
		TweenService:Create(label, RISE, { Position = UDim2.new(0, at.X, -0.14, at.Y) }):Play()
		Debris:AddItem(label, 0.7)
	end

	local function explosion(x: number, y: number, size: number)
		local boom = Instance.new("Explosion")
		Sounds.play("explosion", if size > 8 then 0.85 else 1.3, if size > 8 then 1 else 0.6)
		boom.BlastPressure = 0
		boom.DestroyJointRadiusPercent = 0
		boom.BlastRadius = size
		boom.Position = (ORIGIN * CFrame.new(x, y, 1)).Position
		boom.Parent = effects
		shake = math.max(shake, size / 10)
	end

	-- soft dark spots that keep the cars grounded
	local blobs = {}
	for i = 1, 2 do
		blobs[i] = piece(Vector3.new(0.1, 9.5, 4.4), ORIGIN, Ui.INK)
		blobs[i].Shape = Enum.PartType.Cylinder
		blobs[i].Transparency = 0.55
		blobs[i].CastShadow = false
	end

	local shots = {}
	local handlers = {}
	function handlers.hit(target: number, amount: number, x: number, y: number, source: string)
		local running = loops[LOOP_FOR[source] or ""]
		if running then
			running.Volume = 0.55 -- dies down by itself in show()
		elseif HIT_SOUND[source] then
			Sounds.play(HIT_SOUND[source])
		end
		if (running or source == "nailer") and os.clock() - lastClang > 0.22 then
			lastClang = os.clock()
			Sounds.play("metal" .. math.random(1, 3), 1.2, 0.5)
		end
		damageNumber(x, y, amount, target == 1)
		sparks(x, y, if amount > 20 then 8 else 4, Ui.YELLOW, 24)
		flash(x, y, math.clamp(0.9 + amount / 25, 1, 2.6))
		excitement = math.min(1, excitement + amount / 60)
		if amount > 25 then
			shake = math.max(shake, 0.5)
		end
	end
	function handlers.swing(car: number, slot: number)
		Sounds.play("swing")
		cars[car]:act(slot)
	end
	function handlers.gadget(car: number, slot: number)
		local id = (if car == 1 then data.mine else data.opponent.build).slots[slot]
		Sounds.play(if Catalog.byId[id].effect == "jump" then "boing" else "whoosh")
		cars[car]:act(slot)
	end
	function handlers.hop() end
	function handlers.shot(_, id: string, shotId: number, x: number, y: number, vx: number, vy: number)
		local rocket = id == "rocket"
		Sounds.play(if rocket then "rocket" else "nail")
		shots[shotId] = {
			part = piece(
				if rocket then Vector3.new(1.9, 0.7, 0.7) else Vector3.new(1.2, 0.2, 0.2),
				ORIGIN * CFrame.new(x, y, 0),
				if rocket then Ui.RED else rgb("dfe6f0")
			),
			x = x, y = y, vx = vx, vy = vy, rocket = rocket,
		}
	end
	function handlers.boom(shotId: number, x: number, y: number)
		local shot = shots[shotId]
		if shot then
			shots[shotId] = nil
			shot.part:Destroy()
			if shot.rocket then
				explosion(x, y, 5)
			end
		end
	end
	function handlers.zap(_, x1: number, y1: number, x2: number, y2: number)
		local from = Vector3.new(x1, y1, 1)
		local goal = Vector3.new(x2, y2, 1)
		local last = from
		for i = 1, 5 do
			local point = from:Lerp(goal, i / 5)
			if i < 5 then
				point += Vector3.new(0, (math.random() - 0.5) * 2.4, 0)
			end
			local bolt = piece(
				Vector3.new(0.25, 0.25, (point - last).Magnitude + 0.1),
				ORIGIN * CFrame.lookAt((point + last) / 2, point),
				rgb("9ff4ff"),
				Enum.Material.Neon
			)
			Debris:AddItem(bolt, 0.13)
			last = point
		end
	end

	local focus = Vector3.new(0, 5, 0)
	local distance = 110

	local function show(dt: number, now: number)
		local exact = math.clamp(now / BattleSim.FRAME_TIME, 0, frameCount - 1)
		local first = math.floor(exact)
		local second = math.min(first + 1, frameCount - 1)
		local mix = exact - first
		local xs, ys = {}, {}
		for i, car in cars do
			local a, b = readCar(frames, first, i), readCar(frames, second, i)
			local turn = (b.angle - a.angle + math.pi) % (2 * math.pi) - math.pi
			-- the recording mirrors the angle when a car turns around, so do not blend over that
			local angle = if a.yaw == b.yaw then a.angle + turn * mix else b.angle
			local x, y = a.x + (b.x - a.x) * mix, a.y + (b.y - a.y) * mix
			local goal = b.yaw
			yaws[i] += math.clamp(goal - yaws[i], -dt * 14, dt * 14)
			local moved = (x - (lastX[i] or x)) * (if goal == 0 then 1 else -1)
			lastX[i] = x
			if car.model.Parent then
				car:update(dt, ORIGIN, x, y, angle, yaws[i], moved)
			end
			bars[i].Size = UDim2.fromScale(a.health, 1)
			barTexts[i].Text = tostring(math.ceil(a.health * fight.maxHp[i]))
			blobs[i].CFrame = ORIGIN * CFrame.new(x, 0.08, 0) * CFrame.Angles(0, 0, math.pi / 2)
			xs[i], ys[i] = x, y
		end

		for _, shot in shots do
			shot.x += shot.vx * dt
			shot.y += shot.vy * dt
			shot.part.CFrame = ORIGIN * CFrame.new(shot.x, shot.y, 0) * CFrame.Angles(0, 0, math.atan2(shot.vy, shot.vx))
		end

		-- camera keeps both cars on screen
		local view = camera.ViewportSize
		local halfWidth = math.abs(xs[1] - xs[2]) / 2 + 8
		local wanted = math.max(33, halfWidth / (math.tan(math.rad(FOV / 2)) * view.X / view.Y))
		local follow = 1 - math.exp(-dt * 5)
		focus = focus:Lerp(Vector3.new((xs[1] + xs[2]) / 2, math.max(5, (ys[1] + ys[2]) / 2 + 2), 0), follow)
		distance += (wanted - distance) * follow
		banner.Visible = big.Text ~= ""
		shake = math.max(0, shake - dt * 2)
		for name, sound in loops do
			if name ~= "engine" then
				local quiet = if now > 0 and now < fight.duration then 0.07 else 0
				sound.Volume += (quiet - sound.Volume) * math.min(1, dt * 6)
			end
		end
		excitement = math.max(0, excitement - dt * 0.4)
		local wobble = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * shake * 1.6
		local eye = focus + Vector3.new(0, distance * 0.11, distance) + wobble
		camera.CFrame = ORIGIN * CFrame.lookAt(eye, focus + wobble)
		Scenery.focus(distance)
	end

	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FOV

	-- countdown
	local clock = 0
	while clock < COUNTDOWN do
		local count = tostring(math.ceil(COUNTDOWN - clock))
		if big.Text ~= count then
			big.Text = count
			Sounds.play("tick")
		end
		local dt = RunService.RenderStepped:Wait()
		clock += dt
		show(dt, 0)
		arena.update(BattleSim.ARENA_HALF, clock, 0.4)
	end

	-- the fight
	local now, nextEvent = 0, 1
	local closing: Sound? = nil
	Sounds.play("crowd")
	while now < fight.duration do
		local dt = RunService.RenderStepped:Wait()
		now = math.min(now + dt, fight.duration)
		big.Text = if now < 0.7
			then "FIGHT!"
			elseif now > BattleSim.CLOSE_AT and now < BattleSim.CLOSE_AT + 1.6 then "WALLS CLOSING!"
			else ""
		big.TextColor3 = if now > 1 and now * 5 % 2 < 1 then Ui.YELLOW else Ui.CREAM
		if now > BattleSim.CLOSE_AT and not closing then
			closing = Sounds.loop("walls")
			Sounds.play("alarm")
		end
		timer.Text = tostring(math.floor(now))
		while fight.events[nextEvent] and fight.events[nextEvent][1] <= now do
			local event = fight.events[nextEvent]
			handlers[event[2]](table.unpack(event, 3))
			nextEvent += 1
		end
		show(dt, now)
		arena.update(BattleSim.wallAt(now), clock + now, excitement)
	end

	loops.engine:Destroy()
	if closing then
		closing:Destroy()
	end

	-- the loser falls apart
	local loser = cars[3 - fight.winner]
	local last = readCar(frames, frameCount - 1, 3 - fight.winner)
	bars[3 - fight.winner].Size = UDim2.fromScale(0, 1)
	barTexts[3 - fight.winner].Text = "0"
	explosion(last.x, last.y, 12)
	Sounds.play("smack", 0.7)
	Sounds.play("crowd", 1.1, 1.3)
	for _, part in loser.parts do
		part.Parent = effects
		part.CanCollide = true
		part.Anchored = false
		part.AssemblyLinearVelocity = Vector3.new((math.random() - 0.5) * 60, 20 + math.random() * 45, (math.random() - 0.3) * 30)
		part.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 30
	end
	loser.model.Parent = nil
	local after = 0
	while after < AFTERMATH do
		local dt = RunService.RenderStepped:Wait()
		after += dt
		show(dt, fight.duration)
		arena.update(BattleSim.wallAt(fight.duration), clock + now + after, 1)
	end

	-- result
	local closed = false
	Sounds.play("coins")
	if data.won then
		Sounds.play("win")
	end
	local panel = Ui.paper(root, 0.31, 0.2, 0.38, 0.62, -2)
	Ui.label(panel, if data.won then "YOU WIN" else "WRECKED", 0.06, 0.05, 0.88, 0.36, 110, if data.won then Ui.RED else Ui.PURPLE)
	Ui.icon(panel, "coin", 0.3, 0.44, 0.11, 0.13)
	Ui.label(panel, "+" .. data.reward.coins, 0.43, 0.42, 0.4, 0.17, 44, Ui.BROWN, Enum.TextXAlignment.Left)
	if data.reward.crate then
		Ui.crate(panel, data.reward.crate, 0.16, 0.58, 0.17, 0.17)
		Ui.label(panel, `{data.reward.crate:upper()} CRATE`, 0.37, 0.6, 0.55, 0.12, 30, Ui.BROWN, Enum.TextXAlignment.Left)
	else
		Ui.label(panel, "Upgrade a part or try another weapon", 0.08, 0.61, 0.84, 0.1, 22, Ui.SOFT)
	end
	Ui.button(panel, "To the garage", 0.17, 0.78, 0.66, 0.17, Ui.RED, function()
		closed = true
	end)
	Ui.appear(panel)
	while not closed do
		local dt = RunService.RenderStepped:Wait()
		clock += dt
		arena.update(BattleSim.ARENA_HALF, clock, if data.won then 1 else 0.2)
	end

	for _, sound in loops do
		sound:Destroy()
	end
	for _, car in cars do
		car:destroy()
	end
	effects:Destroy()
	root:Destroy()
end

return BattleScreen
