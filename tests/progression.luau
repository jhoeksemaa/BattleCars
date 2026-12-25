-- Plays the game like a simple player: opens every crate, upgrades, uses its strongest build.
-- Run from the project folder: lune run tests/progression
local load = require("./loader")
local shared, req = load("src/shared", {})
local Catalog, Build, Bots, Sim, Progress = req(shared.Catalog), req(shared.Build), req(shared.Bots), req(shared.BattleSim), req(shared.Progress)

local function bestBuild(profile)
	local best, bestPower
	for id in profile.parts do
		if Catalog.byId[id].kind == "body" then
			local b = Progress.build(profile)
			b.body, b.slots = id, {}
			for i in Catalog.byId[id].slots do b.slots[i] = "" end
			local owned = {}
			for part in profile.parts do table.insert(owned, part) end
			table.sort(owned, function(x, y) return Build.partPower(x, profile.parts[x].level) > Build.partPower(y, profile.parts[y].level) end)
			for _, part in owned do
				if Catalog.byId[part].kind == "wheels" and not b.w then b.wheels = { part, part }; b.w = true end
			end
			for i, slot in Catalog.byId[id].slots do
				for _, part in owned do
					if Catalog.byId[part].kind == slot.kind and not table.find(b.slots, part) and Build.equip(b, i, part) == nil then break end
				end
			end
			if Build.hasWeapon(b) and (not best or Build.power(b) > bestPower) then best, bestPower = b, Build.power(b) end
		end
	end
	return best
end

for run = 1, 4 do
	math.randomseed(run)
	local p = Progress.newProfile()
	local line, fights, seconds, tries, worst = "", 0, 0, 0, 0
	while fights < 260 do
		while p.coins > 900 do Progress.buyCrate(p) end
		for name, n in p.crates do
			for _ = 1, n do
				for _, id in Progress.roll(name, math.random) do Progress.addPart(p, id) end
			end
			p.crates[name] = 0
		end
		local mine = bestBuild(p)
		for _, id in { mine.body, mine.wheels[1], table.unpack(mine.slots) } do
			while id ~= "" and Progress.upgrade(p, id) do end
		end
		mine = bestBuild(p)
		local r = Sim.run(mine, Bots.make(p.stage, p.losses, math.random).build, math.random)
		fights += 1; seconds += r.duration + 12; tries += 1
		Progress.reward(p, r.winner == 1, math.random)
		if r.winner == 1 then worst = math.max(worst, tries); tries = 0 end
		if fights % 20 == 0 then line ..= string.format(" %d(%d)", p.stage, Build.power(mine)) end
	end
	print(`run {run}: stage(power) after every 20 fights:{line} | {math.floor(seconds / 60)} min, longest streak on one stage {worst} fights, coins left {p.coins}`)
end
