-- Loads and saves profiles. One server at a time may hold a player's data (the lock),
-- so switching servers quickly cannot lose or copy parts.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Progress = require(ReplicatedStorage.Shared.Progress)

local AUTOSAVE = 60
local LOCK_EXPIRES = AUTOSAVE * 3
local LOAD_TRIES = 6

local PlayerData = {}

local profiles = {}
local waiting = {} -- threads waiting for a profile
local saving = {} -- [userId] = true while a save is running
local store = nil
local SERVER_ID = game.JobId

local function connectStore()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("BattleCars_v1")
	end)
	if ok then
		store = result
	elseif RunService:IsStudio() then
		warn("Saving is off: publish the game and turn on Studio Access to API Services to test saving.")
	else
		error(result)
	end
end

local function key(userId: number): string
	return "player_" .. userId
end

-- Returns the profile, or nil when it could not be loaded safely.
local function load(player: Player)
	for try = 1, LOAD_TRIES do
		local locked = false
		local ok, saved = pcall(function()
			return store:UpdateAsync(key(player.UserId), function(old)
				local lock = old and old.lock
				locked = lock ~= nil and lock.server ~= SERVER_ID and os.time() - lock.time < LOCK_EXPIRES
				if locked then
					return nil
				end
				return {
					profile = if old then old.profile else Progress.newProfile(),
					lock = { server = SERVER_ID, time = os.time() },
				}
			end)
		end)
		if ok and saved and not locked then
			return saved.profile
		end
		if not ok then
			warn(`Loading {player.Name} failed ({try}/{LOAD_TRIES}): {saved}`)
			if RunService:IsStudio() then
				warn("Playing without saving because this is Studio.")
				store = nil
				return Progress.newProfile()
			end
		end
		task.wait(try * 2)
	end
	return nil
end

local function save(userId: number, profile, release: boolean)
	if not store then
		return
	end
	while saving[userId] do
		task.wait()
	end
	saving[userId] = true
	for try = 1, 4 do
		local ok, err = pcall(function()
			store:UpdateAsync(key(userId), function(old)
				if old and old.lock and old.lock.server ~= SERVER_ID then
					return nil -- another server took over, its data is newer
				end
				return {
					profile = profile,
					lock = if release then nil else { server = SERVER_ID, time = os.time() },
				}
			end)
		end)
		if ok then
			break
		end
		warn(`Saving {userId} failed ({try}/4): {err}`)
		task.wait(2 ^ try)
	end
	saving[userId] = nil
end

local function onPlayer(player: Player)
	if profiles[player] then
		return
	end
	while saving[player.UserId] do
		task.wait() -- they rejoined this server before their last save was done
	end
	local profile = if store then load(player) else Progress.newProfile()
	if not profile then
		player:Kick("Your garage is still being saved. Please rejoin in a moment.")
		return
	end
	if not player:IsDescendantOf(Players) then
		save(player.UserId, profile, true)
		return
	end
	profiles[player] = profile
	for _, thread in waiting[player] or {} do
		task.spawn(thread, profile)
	end
	waiting[player] = nil
	while profiles[player] do
		task.wait(AUTOSAVE)
		if profiles[player] then
			save(player.UserId, profile, false)
		end
	end
end

local function onLeave(player: Player)
	for _, thread in waiting[player] or {} do
		task.spawn(thread, nil)
	end
	waiting[player] = nil
	local profile = profiles[player]
	profiles[player] = nil
	if profile then
		save(player.UserId, profile, true)
	end
end

function PlayerData.get(player: Player)
	return profiles[player]
end

-- Waits until the profile is there. Returns nil if the player left.
function PlayerData.waitFor(player: Player)
	if profiles[player] or not player:IsDescendantOf(Players) then
		return profiles[player]
	end
	waiting[player] = waiting[player] or {}
	table.insert(waiting[player], coroutine.running())
	return coroutine.yield()
end

function PlayerData.start()
	connectStore()
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(onLeave)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			task.spawn(onLeave, player)
		end
		local deadline = os.clock() + 25
		while next(saving) and os.clock() < deadline do
			task.wait()
		end
	end)
end

return PlayerData
