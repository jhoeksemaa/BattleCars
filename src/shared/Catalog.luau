-- Every part in the game. To add a part: add an entry here, then give it a look in CarModel.
-- Positions are in studs, seen from the side, with the car facing right and (0, 0) at its centre.

export type Slot = { kind: "weapon" | "gadget", x: number, y: number }
export type Part = {
	id: string,
	name: string,
	kind: "body" | "wheels" | "weapon" | "gadget",
	rarity: string,
	desc: string,
	-- body
	hp: number?,
	energy: number?, -- body: energy it supplies. weapon/gadget: energy it costs
	mass: number?,
	hull: { { number } }?, -- convex outline, counter-clockwise
	axles: { { number } }?, -- back, front
	slots: { Slot }?,
	driver: { number }?,
	-- wheels
	radius: number?,
	speed: number?,
	grip: number?,
	-- weapon
	mode: string?, -- contact | swing | fork | shot | zap
	damage: number?, -- contact and fork: per second. the others: per hit
	every: number?, -- seconds between attacks
	reach: number?,
	size: number?, -- radius of the area that hurts
	shotSpeed: number?,
	knock: number?,
	-- gadget
	effect: string?,
	amount: number?,
}

local PARTS: { Part } = {
	-- Bodies
	{
		id = "crate_cart", name = "Crate Cart", kind = "body", rarity = "Common",
		desc = "A wooden crate somebody bolted wheels to.",
		hp = 210, energy = 7, mass = 10,
		hull = { { -3.5, -1.2 }, { 3.5, -1.2 }, { 3.5, 1.2 }, { -3.5, 1.2 } },
		axles = { { -2.4, -1.3 }, { 2.4, -1.3 } },
		slots = { { kind = "weapon", x = 3.5, y = 0.2 }, { kind = "gadget", x = -2.4, y = 1.2 } },
		driver = { 0.2, 1.2 },
	},
	{
		id = "doorstop", name = "Doorstop", kind = "body", rarity = "Common",
		desc = "Low nose that slides under other cars.",
		hp = 135, energy = 7, mass = 9,
		hull = { { -3.6, -1.1 }, { 4.6, -1.1 }, { 4.6, -0.8 }, { -2.2, 1.5 }, { -3.6, 1.5 } },
		axles = { { -2.6, -1.2 }, { 1.9, -1.2 } },
		slots = { { kind = "weapon", x = 1.6, y = 0.7 }, { kind = "gadget", x = -3.6, y = 0.3 } },
		driver = { -2.4, 1.4 },
	},
	{
		id = "bathtub", name = "Bathtub Bruiser", kind = "body", rarity = "Rare",
		desc = "Heavy cast iron. Room for two weapons.",
		hp = 215, energy = 10, mass = 13,
		hull = { { -3, -1.3 }, { 3, -1.3 }, { 4, 1.2 }, { -4, 1.2 } },
		axles = { { -2.2, -1.4 }, { 2.2, -1.4 } },
		slots = { { kind = "weapon", x = 3.4, y = -0.2 }, { kind = "weapon", x = 2.6, y = 1.5 }, { kind = "gadget", x = -3, y = 1.2 } },
		driver = { -0.8, 0.9 },
	},
	{
		id = "toaster", name = "Tall Toaster", kind = "body", rarity = "Rare",
		desc = "Lots of energy, but it tips over easily.",
		hp = 230, energy = 12, mass = 11,
		hull = { { -2.6, -1.8 }, { 2.6, -1.8 }, { 2.6, 2.2 }, { -2.6, 2.2 } },
		axles = { { -2.2, -1.8 }, { 2.2, -1.8 } },
		slots = { { kind = "weapon", x = 2.6, y = -0.7 }, { kind = "weapon", x = 2.6, y = 1.4 }, { kind = "gadget", x = -2.6, y = 0.2 } },
		driver = { 0, 2.2 },
	},
	{
		id = "pancake", name = "Pancake", kind = "body", rarity = "Epic",
		desc = "Flat, fast and very hard to flip.",
		hp = 245, energy = 13, mass = 11,
		hull = { { -4.4, -0.8 }, { 4.4, -0.8 }, { 3.6, 0.6 }, { -4, 0.6 } },
		axles = { { -3.2, -0.9 }, { 3.2, -0.9 } },
		slots = { { kind = "weapon", x = 4, y = -0.1 }, { kind = "weapon", x = 1.8, y = 0.9 }, { kind = "gadget", x = -3.4, y = 0.6 } },
		driver = { -1, 0.6 },
	},
	{
		id = "boiler", name = "Boiler Beast", kind = "body", rarity = "Epic",
		desc = "A steam boiler. Takes a beating.",
		hp = 235, energy = 12, mass = 17,
		hull = { { -3.4, -1.6 }, { 3.4, -1.6 }, { 4, 0 }, { 3.4, 1.6 }, { -3.4, 1.6 }, { -4, 0 } },
		axles = { { -2.5, -1.7 }, { 2.5, -1.7 } },
		slots = { { kind = "weapon", x = 3.9, y = 0 }, { kind = "gadget", x = -3.9, y = 0 }, { kind = "gadget", x = -2.6, y = 1.6 } },
		driver = { -0.6, 1.6 },
	},
	{
		id = "junk_throne", name = "Junk Throne", kind = "body", rarity = "Legendary",
		desc = "Three weapons. The king of the scrapyard.",
		hp = 300, energy = 19, mass = 15,
		hull = { { -4, -1.4 }, { 3.8, -1.4 }, { 4.2, -0.2 }, { 2.6, 1.6 }, { -4, 1.6 } },
		axles = { { -2.8, -1.5 }, { 2.8, -1.5 } },
		slots = { { kind = "weapon", x = 4, y = -0.6 }, { kind = "weapon", x = 3.3, y = 0.9 }, { kind = "weapon", x = 0.8, y = 2 }, { kind = "gadget", x = -4, y = 0 } },
		driver = { -2, 1.6 },
	},

	-- Wheels. A car has one at the back and one at the front, and they can be different.
	{ id = "caster", name = "Tiny Casters", kind = "wheels", rarity = "Common", desc = "From an office chair. Keeps you very low.", hp = 14, radius = 0.6, speed = 16, grip = 0.9 },
	{ id = "scooter", name = "Scooter Wheel", kind = "wheels", rarity = "Common", desc = "Small, but it rolls.", hp = 16, radius = 0.95, speed = 18, grip = 0.85 },
	{ id = "tractor", name = "Tractor Tyre", kind = "wheels", rarity = "Common", desc = "Big and slow, with extra health.", hp = 38, radius = 1.7, speed = 13, grip = 1 },
	{ id = "slicks", name = "Racing Slick", kind = "wheels", rarity = "Rare", desc = "Very fast.", hp = 22, radius = 1.15, speed = 27, grip = 0.95 },
	{ id = "spiked", name = "Spiked Wheel", kind = "wheels", rarity = "Rare", desc = "Best grip for pushing.", hp = 28, radius = 1.3, speed = 18, grip = 1.35 },
	{ id = "penny", name = "Penny Wheel", kind = "wheels", rarity = "Rare", desc = "From an old bicycle. Enormous, but thin.", hp = 24, radius = 2.2, speed = 21, grip = 0.9 },
	{ id = "monster", name = "Monster Wheel", kind = "wheels", rarity = "Epic", desc = "Rolls right over things.", hp = 62, radius = 2, speed = 18, grip = 1.1 },
	{ id = "turbine", name = "Turbine Wheel", kind = "wheels", rarity = "Legendary", desc = "Fast, tough and grippy.", hp = 58, radius = 1.4, speed = 30, grip = 1.25 },

	-- Weapons
	{ id = "buzzsaw", name = "Buzzsaw", kind = "weapon", rarity = "Common", desc = "Cuts whatever it touches.", mode = "contact", energy = 4, damage = 38, reach = 1.9, size = 1.2 },
	{ id = "hammer", name = "Big Hammer", kind = "weapon", rarity = "Common", desc = "Slow swing, big smack.", mode = "swing", energy = 5, damage = 40, every = 1.3, reach = 3, size = 1.3, knock = 7 },
	{ id = "nailer", name = "Nail Gun", kind = "weapon", rarity = "Common", desc = "Shoots nails from far away.", mode = "shot", energy = 4, damage = 18, every = 0.55, reach = 1.6, size = 0.3, shotSpeed = 60, knock = 0.5 },
	{ id = "drill", name = "Rock Drill", kind = "weapon", rarity = "Rare", desc = "Long reach, strong damage.", mode = "contact", energy = 5, damage = 39, reach = 2.9, size = 0.6 },
	{ id = "fork", name = "Forklift", kind = "weapon", rarity = "Rare", desc = "Flips the other car over.", mode = "fork", energy = 3, damage = 15, every = 0.9, reach = 2, size = 1, knock = 15 },
	{ id = "rocket", name = "Rocket Tube", kind = "weapon", rarity = "Rare", desc = "Explodes and knocks cars back.", mode = "shot", energy = 6, damage = 62, every = 2.2, reach = 2, size = 0.6, shotSpeed = 36, knock = 9 },
	{ id = "flamer", name = "Flame Spitter", kind = "weapon", rarity = "Epic", desc = "Burns everything in front of it.", mode = "contact", energy = 6, damage = 36, reach = 4.2, size = 1.8 },
	{ id = "zapper", name = "Zap Coil", kind = "weapon", rarity = "Epic", desc = "Lightning that never misses up close.", mode = "zap", energy = 6, damage = 38, every = 1.1, reach = 14, size = 0, knock = 2 },
	{ id = "megasaw", name = "Mega Saw", kind = "weapon", rarity = "Legendary", desc = "A saw from a sawmill. Terrifying.", mode = "contact", energy = 8, damage = 53, reach = 2.7, size = 2 },

	-- Gadgets
	{ id = "plating", name = "Scrap Plating", kind = "gadget", rarity = "Common", desc = "Extra health.", effect = "armor", energy = 2, amount = 40 },
	{ id = "booster", name = "Booster", kind = "gadget", rarity = "Common", desc = "Dashes and rams every few seconds.", effect = "boost", energy = 2, amount = 16, every = 3.5 },
	{ id = "spring", name = "Stomp Spring", kind = "gadget", rarity = "Rare", desc = "Jumps up and shakes the enemy.", effect = "jump", energy = 2, amount = 20, every = 3 },
	{ id = "repair", name = "Repair Bot", kind = "gadget", rarity = "Rare", desc = "Heals your car during the fight.", effect = "heal", energy = 3, amount = 5 },
	{ id = "magnet", name = "Junk Magnet", kind = "gadget", rarity = "Epic", desc = "Pulls the enemy in and rips bits off.", effect = "pull", energy = 3, amount = 13, every = 2.5 },
	{ id = "overdrive", name = "Overdrive Core", kind = "gadget", rarity = "Legendary", desc = "All weapons hit harder.", effect = "power", energy = 3, amount = 0.2 },
}

local Catalog = { list = PARTS, byId = {} :: { [string]: Part } }
for _, part in PARTS do
	Catalog.byId[part.id] = part
end
return Catalog
