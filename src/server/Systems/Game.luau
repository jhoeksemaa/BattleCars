-- Handles everything a player can ask for. The client only sends requests,
-- all results (fights, crates, coins) are decided here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BattleSim = require(Shared.BattleSim)
local Bots = require(Shared.Bots)
local Build = require(Shared.Build)
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Progress = require(Shared.Progress)

local REQUESTS_PER_SECOND = 8
local INTRO_TIME = 3 -- countdown the client shows before a fight

local Game = {}

local random = Random.new()
local function rng(): number
	return random:NextNumber()
end

local sessions = {} -- [player] = { opponent, busyUntil, tokens, last }

local function remote(name: string): RemoteEvent
	return ReplicatedStorage.Remotes[name]
end

local function snapshot(player: Player, profile)
	local opponent = sessions[player].opponent
	return {
		coins = profile.coins,
		stage = profile.stage,
		body = profile.body,
		wheels = profile.wheels,
		slots = profile.slots,
		parts = profile.parts,
		crates = profile.crates,
		opponent = { name = opponent.name, boss = opponent.boss, power = Build.power(opponent.build) },
	}
end

local function sendState(player: Player, profile, message: string?)
	remote("State"):FireClient(player, snapshot(player, profile), message)
end

local handlers = {}

function handlers.Ready(player, profile)
	sendState(player, profile)
end

function handlers.Equip(player, profile, _, slot: unknown, id: unknown)
	if typeof(id) ~= "string" or not (slot == "body" or slot == "back" or slot == "front" or typeof(slot) == "number") then
		return
	end
	if id ~= "" and not profile.parts[id] then
		return
	end
	local build = Progress.build(profile)
	local problem = Build.equip(build, slot, id)
	if not problem then
		profile.body, profile.wheels, profile.slots = build.body, build.wheels, build.slots
	end
	sendState(player, profile, problem)
end

function handlers.Upgrade(player, profile, _, id: unknown)
	if typeof(id) == "string" and Catalog.byId[id] and Progress.upgrade(profile, id) then
		sendState(player, profile)
	end
end

function handlers.BuyCrate(player, profile)
	if Progress.buyCrate(profile) then
		sendState(player, profile)
	end
end

function handlers.OpenCrate(player, profile, _, name: unknown)
	if typeof(name) ~= "string" or not Config.CRATES[name] or profile.crates[name] < 1 then
		return
	end
	profile.crates[name] -= 1
	local results = {}
	for _, id in Progress.roll(name, rng) do
		table.insert(results, { id = id, result = Progress.addPart(profile, id) })
	end
	remote("CrateResult"):FireClient(player, name, results)
	sendState(player, profile)
end

function handlers.Fight(player, profile, session)
	local mine = Progress.build(profile)
	if os.clock() < session.busyUntil then
		return
	end
	if not Build.hasWeapon(mine) then
		sendState(player, profile, "Put a weapon on your car first")
		return
	end
	local opponent = session.opponent
	local fight = BattleSim.run(mine, opponent.build, rng)
	-- A new fight can only start after this one could have been watched.
	session.busyUntil = os.clock() + INTRO_TIME + fight.duration

	local won = fight.winner == 1
	local reward = Progress.reward(profile, won, rng)
	session.opponent = Bots.make(profile.stage, profile.losses, rng)
	remote("Battle"):FireClient(player, {
		mine = mine,
		opponent = opponent,
		fight = fight,
		won = won,
		reward = reward,
		state = snapshot(player, profile),
	})
end

local function allowed(session): boolean
	local now = os.clock()
	session.tokens = math.min(REQUESTS_PER_SECOND, session.tokens + (now - session.last) * REQUESTS_PER_SECOND)
	session.last = now
	if session.tokens < 1 then
		return false
	end
	session.tokens -= 1
	return true
end

function Game.start()
	for name, handler in handlers do
		remote(name).OnServerEvent:Connect(function(player: Player, ...)
			local profile = if name == "Ready" then PlayerData.waitFor(player) else PlayerData.get(player)
			if not profile then
				return
			end
			local session = sessions[player]
			if not session then
				session = { busyUntil = 0, tokens = REQUESTS_PER_SECOND, last = os.clock() }
				session.opponent = Bots.make(profile.stage, profile.losses, rng)
				sessions[player] = session
			end
			if allowed(session) then
				handler(player, profile, session, ...)
			end
		end)
	end
	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
	end)
end

return Game
