-- Pure rules about builds: what fits, how strong it is, what it costs.
-- A build is { body = id, wheels = { back id, front id }, slots = { id or "" }, levels = { [id] = level }, scale = number? }
local Catalog = require(script.Parent.Catalog)
local Config = require(script.Parent.Config)

export type BuildData = {
	body: string,
	wheels: { string },
	slots: { string },
	levels: { [string]: number },
	scale: number?, -- only bots use this, to make early opponents weaker
}

local Build = {}

function Build.levelMult(level: number): number
	return 1 + Config.LEVEL_BONUS * (level - 1)
end

function Build.mult(build: BuildData, id: string): number
	return Build.levelMult(build.levels[id] or 1) * (build.scale or 1)
end

function Build.energyUsed(build: BuildData): number
	local used = 0
	for _, id in build.slots do
		if id ~= "" then
			used += Catalog.byId[id].energy
		end
	end
	return used
end

function Build.maxHp(build: BuildData): number
	local hp = Catalog.byId[build.body].hp * Build.mult(build, build.body)
	for _, id in build.wheels do
		hp += Catalog.byId[id].hp * Build.mult(build, id)
	end
	for _, id in build.slots do
		if id ~= "" and Catalog.byId[id].effect == "armor" then
			hp += Catalog.byId[id].amount * Build.mult(build, id)
		end
	end
	return hp
end

function Build.partPower(id: string, level: number): number
	return Config.RARITY_POWER[Catalog.byId[id].rarity] * Build.levelMult(level)
end

function Build.power(build: BuildData): number
	local total = Build.partPower(build.body, build.levels[build.body] or 1)
	for _, id in build.wheels do
		total += Build.partPower(id, build.levels[id] or 1) / 2
	end
	for _, id in build.slots do
		if id ~= "" then
			total += Build.partPower(id, build.levels[id] or 1)
		end
	end
	return math.floor(total * (build.scale or 1) + 0.5)
end

function Build.hasWeapon(build: BuildData): boolean
	for _, id in build.slots do
		if id ~= "" and Catalog.byId[id].kind == "weapon" then
			return true
		end
	end
	return false
end

-- How a car stands: a bigger front wheel lifts the nose. Returns the angle and the height of its centre.
function Build.stance(build: BuildData): (number, number)
	local back, front = table.unpack(Catalog.byId[build.body].axles)
	local rBack, rFront = Catalog.byId[build.wheels[1]].radius, Catalog.byId[build.wheels[2]].radius
	local angle = math.asin(math.clamp((rFront - rBack) / (front[1] - back[1]), -0.6, 0.6))
	return angle, rBack - back[1] * math.sin(angle) - back[2] * math.cos(angle)
end

-- Puts a part in a slot. slot is "body", "back" or "front" (wheels) or a slot number; id "" empties a slot.
-- Returns an error message when it does not fit, and leaves the build unchanged.
function Build.equip(build: BuildData, slot: string | number, id: string): string?
	if slot == "back" or slot == "front" then
		local part = Catalog.byId[id]
		if not part or part.kind ~= "wheels" then
			return "That does not fit there"
		end
		build.wheels[if slot == "back" then 1 else 2] = id
		return nil
	end
	if slot == "body" then
		local part = Catalog.byId[id]
		if not part or part.kind ~= "body" then
			return "That does not fit there"
		end
		-- A new body has other slots, so move over everything that still fits.
		local old = build.slots
		build.body = id
		build.slots = {}
		for i in part.slots do
			build.slots[i] = ""
		end
		for _, oldId in old do
			if oldId ~= "" then
				for i, s in part.slots do
					if build.slots[i] == "" and s.kind == Catalog.byId[oldId].kind then
						if Build.energyUsed(build) + Catalog.byId[oldId].energy <= part.energy then
							build.slots[i] = oldId
						end
						break
					end
				end
			end
		end
		return nil
	end

	local body = Catalog.byId[build.body]
	local slotInfo = body.slots[slot]
	if not slotInfo then
		return "That slot does not exist"
	end
	if id == "" then
		build.slots[slot] = ""
		return nil
	end
	local part = Catalog.byId[id]
	if not part or part.kind ~= slotInfo.kind then
		return "That does not fit there"
	end
	local before = table.clone(build.slots)
	local from = table.find(build.slots, id)
	if from then
		build.slots[from] = build.slots[slot] -- already on the car: swap places
	end
	build.slots[slot] = id
	if Build.energyUsed(build) > body.energy then
		build.slots = before
		return "Not enough energy"
	end
	return nil
end

return Build
