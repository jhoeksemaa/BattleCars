-- Balance numbers. Change these to tune the game.
return {
	MAX_LEVEL = 10,
	LEVEL_BONUS = 0.12, -- every level adds 12% to a part

	RARITIES = { "Common", "Rare", "Epic", "Legendary" },
	RARITY_POWER = { Common = 10, Rare = 14, Epic = 19, Legendary = 26 },

	-- cost to go from level n to n + 1
	UPGRADE_COPIES = { 1, 2, 2, 3, 3, 4, 5, 6, 8 },
	UPGRADE_COINS = { 40, 90, 160, 260, 400, 600, 850, 1200, 1700 },
	MAXED_COPY_COINS = { Common = 20, Rare = 50, Epic = 120, Legendary = 300 },

	WIN_COINS = 30,
	WIN_COINS_PER_STAGE = 3,
	LOSE_COINS = 12,
	BOSS_EVERY = 5,

	-- crates: how many parts, and the chance per rarity in percent
	CRATE_ORDER = { "Wooden", "Metal", "Golden" },
	CRATES = {
		Wooden = { parts = 2, odds = { Common = 76, Rare = 20, Epic = 3.5, Legendary = 0.5 } },
		Metal = { parts = 3, odds = { Common = 48, Rare = 38, Epic = 12, Legendary = 2 } },
		Golden = { parts = 4, odds = { Common = 20, Rare = 42, Epic = 28, Legendary = 10 } },
	},
	SHOP_CRATE = "Metal", -- the crate you can buy with coins
	SHOP_PRICE = 300,
	METAL_CHANCE = 0.2, -- chance that a normal win gives a Metal crate instead of a Wooden one
}
