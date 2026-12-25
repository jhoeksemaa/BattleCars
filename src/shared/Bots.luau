-- Makes an opponent for a stage. Every loss in a row makes it 5% weaker. rng() returns a number from 0 to 1.
local Build = require(script.Parent.Build)
local Catalog = require(script.Parent.Catalog)
local Config = require(script.Parent.Config)

local FIRST = { "Rusty", "Greasy", "Dizzy", "Captain", "Mad", "Tiny", "Sparky", "Grumpy", "Lucky", "Sir" }
local LAST = { "Bandit", "Bolts", "Whiskers", "Muffler", "Gasket", "Crunch", "Wrench", "Pickles", "Diesel", "Socks" }

local Bots = {}

local function pick(list, rng)
	return list[math.min(#list, 1 + math.floor(rng() * #list))]
end

local function pickPart(kind: string, maxRarity: number, maxEnergy: number, taken, rng): string?
	local options = {}
	for _, part in Catalog.list do
		if part.kind == kind and not table.find(taken, part.id) then
			local rarity = table.find(Config.RARITIES, part.rarity)
			local cost = if kind == "weapon" or kind == "gadget" then part.energy else 0
			if rarity <= maxRarity and cost <= maxEnergy then
				-- better parts are picked more often
				for _ = 1, rarity do
					table.insert(options, part.id)
				end
			end
		end
	end
	return if #options > 0 then pick(options, rng) else nil
end

function Bots.make(stage: number, losses: number, rng: () -> number)
	local boss = stage % Config.BOSS_EVERY == 0
	local maxRarity = math.clamp(1 + math.floor((stage + (if boss then 5 else 0)) / 8), 1, 4)
	local level = math.clamp(1 + math.floor(stage / 7), 1, Config.MAX_LEVEL)

	local body = pickPart("body", maxRarity, 0, {}, rng) :: string
	local build: Build.BuildData = {
		body = body,
		wheels = { pickPart("wheels", maxRarity, 0, {}, rng) :: string, pickPart("wheels", maxRarity, 0, {}, rng) :: string },
		slots = {},
		levels = {},
		-- the first opponents are weaker, and after stage 60 they keep growing slowly
		scale = math.min(1, 0.55 + stage * 0.03) + math.max(0, stage - 60) * 0.01 + (if boss then 0.1 else 0)
			- math.min(losses, 5) * 0.05,
	}
	local info = Catalog.byId[body]
	for i in info.slots do
		build.slots[i] = ""
	end
	for i, slot in info.slots do
		-- early opponents have no gadgets
		if slot.kind == "weapon" or stage > 3 then
			build.slots[i] = pickPart(slot.kind, maxRarity, info.energy - Build.energyUsed(build), build.slots, rng) or ""
		end
	end
	for _, id in { build.body, build.wheels[1], build.wheels[2], table.unpack(build.slots) } do
		if id ~= "" then
			build.levels[id] = level
		end
	end
	local name = pick(FIRST, rng) .. " " .. pick(LAST, rng)
	return { name = if boss then "BOSS " .. name else name, boss = boss, build = build }
end

return Bots
