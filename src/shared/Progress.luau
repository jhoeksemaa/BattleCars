-- Pure rules for collecting and upgrading. They work on a player's profile table.
-- profile = { coins, stage, losses, body, wheels, slots, parts = { [id] = { level, copies } }, crates = { [name] = count } }
local Catalog = require(script.Parent.Catalog)
local Config = require(script.Parent.Config)

local Progress = {}

function Progress.newProfile()
	return {
		version = 1,
		coins = 0,
		stage = 1,
		losses = 0, -- in a row
		body = "crate_cart",
		wheels = { "scooter", "scooter" }, -- back, front
		slots = { "buzzsaw", "" },
		parts = {
			crate_cart = { level = 1, copies = 0 },
			scooter = { level = 1, copies = 0 },
			buzzsaw = { level = 1, copies = 0 },
		},
		crates = { Wooden = 1, Metal = 0, Golden = 0 },
	}
end

-- The build in the shape Build and BattleSim want.
function Progress.build(profile)
	local levels = {}
	for id, owned in profile.parts do
		levels[id] = owned.level
	end
	return { body = profile.body, wheels = table.clone(profile.wheels), slots = table.clone(profile.slots), levels = levels }
end

-- Rolls the parts in a crate. rng() returns a number from 0 to 1.
function Progress.roll(crateName: string, rng: () -> number): { string }
	local crate = Config.CRATES[crateName]
	local result = {}
	for _ = 1, crate.parts do
		local roll, rarity = rng() * 100, "Common"
		for _, name in Config.RARITIES do
			roll -= crate.odds[name]
			if roll < 0 then
				rarity = name
				break
			end
		end
		local options = {}
		for _, part in Catalog.list do
			if part.rarity == rarity then
				table.insert(options, part.id)
			end
		end
		table.insert(result, options[math.min(#options, 1 + math.floor(rng() * #options))])
	end
	return result
end

-- Adds a part. Returns "new", "copy" or the number of coins you got because it is maxed.
function Progress.addPart(profile, id: string): string | number
	local owned = profile.parts[id]
	if not owned then
		profile.parts[id] = { level = 1, copies = 0 }
		return "new"
	end
	if owned.level >= Config.MAX_LEVEL then
		local coins = Config.MAXED_COPY_COINS[Catalog.byId[id].rarity]
		profile.coins += coins
		return coins
	end
	owned.copies += 1
	return "copy"
end

function Progress.canUpgrade(profile, id: string): boolean
	local owned = profile.parts[id]
	return owned ~= nil
		and owned.level < Config.MAX_LEVEL
		and owned.copies >= Config.UPGRADE_COPIES[owned.level]
		and profile.coins >= Config.UPGRADE_COINS[owned.level]
end

function Progress.upgrade(profile, id: string): boolean
	if not Progress.canUpgrade(profile, id) then
		return false
	end
	local owned = profile.parts[id]
	profile.coins -= Config.UPGRADE_COINS[owned.level]
	owned.copies -= Config.UPGRADE_COPIES[owned.level]
	owned.level += 1
	return true
end

function Progress.buyCrate(profile): boolean
	if profile.coins < Config.SHOP_PRICE then
		return false
	end
	profile.coins -= Config.SHOP_PRICE
	profile.crates[Config.SHOP_CRATE] += 1
	return true
end

-- Pays out a fight. Returns what the player got.
function Progress.reward(profile, won: boolean, rng: () -> number)
	if not won then
		profile.coins += Config.LOSE_COINS
		profile.losses += 1
		return { coins = Config.LOSE_COINS }
	end
	local coins = Config.WIN_COINS + Config.WIN_COINS_PER_STAGE * profile.stage
	local crate = if profile.stage % Config.BOSS_EVERY == 0
		then "Golden"
		elseif rng() < Config.METAL_CHANCE then "Metal"
		else "Wooden"
	profile.coins += coins
	profile.crates[crate] += 1
	profile.stage += 1
	profile.losses = 0
	return { coins = coins, crate = crate }
end

return Progress
