-- Run from the project folder: lune run tests/logic
local load = require("./loader")
local shared, req = load("src/shared", {})
local Catalog, Config, Build, Bots, Sim = req(shared.Catalog), req(shared.Config), req(shared.Build), req(shared.Bots), req(shared.BattleSim)

local function build(body, wheels, slots, level, front)
	local levels = {}
	for _, id in { body, wheels, front or wheels, table.unpack(slots) } do
		levels[id] = level or 1
	end
	local b = { body = "crate_cart", wheels = { wheels, front or wheels }, slots = { "", "" }, levels = levels }
	assert(Build.equip(b, "body", body) == nil)
	for i, id in slots do
		assert(Build.equip(b, i, id) == nil, id)
	end
	return b
end

-- rules
local b = build("crate_cart", "scooter", { "buzzsaw" })
assert(Build.equip(b, 1, "megasaw") == "Not enough energy" and b.slots[1] == "buzzsaw")
assert(Build.equip(b, 1, "plating") ~= nil, "gadget in weapon slot")
assert(Build.equip(b, 9, "buzzsaw") ~= nil and Build.equip(b, "body", "scooter") ~= nil and Build.equip(b, "front", "bathtub") ~= nil)
assert(Build.equip(b, "front", "monster") == nil and b.wheels[1] == "scooter" and b.wheels[2] == "monster" and Build.stance(b) > 0)
assert(Build.equip(b, "body", "bathtub") == nil and b.slots[1] == "buzzsaw" and #b.slots == 3)
assert(Build.equip(b, 2, "buzzsaw") == nil and b.slots[1] == "" and b.slots[2] == "buzzsaw")
for name, crate in Config.CRATES do
	local sum = 0
	for _, p in crate.odds do sum += p end
	assert(math.abs(sum - 100) < 1e-6, name)
end
print("rules ok")

-- every weapon on a fitting body against the same dummy
math.randomseed(1)
local function series(x, y, n)
	local wins, time, longest = 0, 0, 0
	for i = 1, n do
		local swap = i % 2 == 0
		local r = if swap then Sim.run(y, x, math.random) else Sim.run(x, y, math.random)
		if (r.winner == 1) ~= swap then wins += 1 end
		time += r.duration
		longest = math.max(longest, r.duration)
		for k = 0, buffer.len(r.frames) / 8 - 1 do
			assert(math.abs(buffer.readi16(r.frames, k * 8)) < 4500, "car left the arena")
			assert(math.abs(buffer.readi16(r.frames, k * 8 + 2)) < 4000, "car flew away")
		end
	end
	return wins / n, time / n, longest
end
print("\nweapon vs weapon, same car (win %)")
local ids = {}
for _, p in Catalog.list do if p.kind == "weapon" then table.insert(ids, p.id) end end
for _, x in ids do
	local total, tt, lg = 0, 0, 0
	for _, y in ids do
		if x ~= y then
			local w, t, l = series(build("toaster", "tractor", { x }), build("toaster", "tractor", { y }), 8)
			total += w; tt += t; lg = math.max(lg, l)
		end
	end
	print(string.format("%-9s %3d%%  avg %4.1fs  max %4.1fs", x, total / (#ids - 1) * 100, tt / (#ids - 1), lg))
end
for _, kind in { "body", "wheels", "gadget" } do
	print("\n" .. kind .. " (win %)")
	local list = {}
	for _, p in Catalog.list do if p.kind == kind then table.insert(list, p.id) end end
	local function make(id)
		if kind == "body" then return build(id, "tractor", { "buzzsaw" }) end
		if kind == "wheels" then return build("bathtub", id, { "buzzsaw" }) end
		return build("bathtub", "tractor", { "buzzsaw", "", id })
	end
	for _, x in list do
		local total = 0
		for _, y in list do
			if x ~= y then total += series(make(x), make(y), 8) end
		end
		print(string.format("%-12s %3d%%", x, total / (#list - 1) * 100))
	end
end

print("\nback / front wheel mix (win % against scooter / scooter)")
for _, mix in { { "caster", "monster" }, { "monster", "caster" }, { "monster", "monster" }, { "caster", "caster" }, { "penny", "scooter" }, { "scooter", "penny" } } do
	local w, t, l = series(build("bathtub", mix[1], { "buzzsaw" }, 1, mix[2]), build("bathtub", "scooter", { "buzzsaw" }), 40)
	print(string.format("%-8s %-8s %3d%%  avg %4.1fs", mix[1], mix[2], w * 100, t))
end
local walls, total = 0, 0
for i = 1, 150 do
	local r = Sim.run(Bots.make(10 + i % 30, 0, math.random).build, Bots.make(10 + i % 30, 0, math.random).build, math.random)
	total += r.duration
	for _, e in r.events do if e[2] == "hit" and e[7] == "wall" then walls += 1 break end end
end
print(string.format("\nbot fights: avg %.1fs, wall did damage in %d%%", total / 150, walls / 1.5))
