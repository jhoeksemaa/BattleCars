-- All sounds and music. Every id is from Roblox's licensed libraries (Pro Sound Effects, APM Music)
-- or is a file that comes with Roblox itself, so nothing here can be taken down.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local LIST = {
	-- { id, volume, playback speed }
	button = { "rbxasset://sounds/button.wav", 0.5, 1.1 },
	tick = { "rbxasset://sounds/switch.wav", 0.8, 0.8 },
	equip = { "rbxassetid://9117612318", 0.8, 1.2 },
	upgrade = { "rbxassetid://9118269934", 0.7, 1.3 },
	coins = { "rbxassetid://9113760225", 0.7, 1.6 },
	crateOpen = { "rbxassetid://9113265546", 1, 0.9 },
	reveal = { "rbxasset://sounds/electronicpingshort.wav", 0.6, 1 },
	win = { "rbxasset://sounds/victory.wav", 0.8, 1 },
	crowd = { "rbxassetid://9120974708", 0.6, 1.05 },
	alarm = { "rbxassetid://9113085764", 0.5, 1 },
	metal1 = { "rbxassetid://9125672726", 0.5, 1 },
	metal2 = { "rbxassetid://9116673678", 0.6, 1 },
	metal3 = { "rbxassetid://9116673944", 0.6, 1 },
	smack = { "rbxassetid://9120270688", 0.8, 1.15 },
	explosion = { "rbxasset://sounds/impact_explosion_03.mp3", 0.9, 1 },
	rocket = { "rbxasset://sounds/Rocket shot.wav", 0.5, 1.3 },
	nail = { "rbxassetid://9117053789", 0.5, 1.2 },
	zap = { "rbxassetid://9117879477", 0.7, 1.1 },
	boing = { "rbxassetid://1839865512", 0.6, 1.5 },
	whoosh = { "rbxasset://sounds/Rocket whoosh 01.wav", 0.5, 1.5 },
	swing = { "rbxasset://sounds/swordslash.wav", 0.5, 0.7 },
	-- these keep playing
	engine = { "rbxassetid://9112787519", 0.16, 1 },
	saw = { "rbxassetid://9116524165", 0, 1.2 },
	drill = { "rbxassetid://9114242640", 0, 1 },
	flame = { "rbxasset://sounds/Rocket whoosh 01.wav", 0, 0.8 },
	walls = { "rbxassetid://9114792550", 0.7, 0.5 },
	garageMusic = { "rbxassetid://1842186007", 0.22, 1 },
	fightMusic = { "rbxassetid://1842172845", 0.28, 1.05 },
}

local group = Instance.new("SoundGroup")
group.Name = "BattleCars"
group.Parent = SoundService

local Sounds = {}

local function make(name: string): Sound
	local info = LIST[name]
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = info[1]
	sound.Volume = info[2]
	sound.PlaybackSpeed = info[3]
	sound.SoundGroup = group
	sound.Parent = SoundService
	return sound
end

-- Plays once. pitch multiplies the speed, a little randomness keeps repeats from sounding the same.
function Sounds.play(name: string, pitch: number?, volume: number?)
	local sound = make(name)
	sound.PlaybackSpeed *= (pitch or 1) * (0.94 + math.random() * 0.12)
	sound.Volume *= volume or 1
	sound:Play()
	Debris:AddItem(sound, 6)
end

-- Keeps playing until you call stop on the returned sound
function Sounds.loop(name: string): Sound
	local sound = make(name)
	sound.Looped = true
	sound:Play()
	return sound
end

local music: Sound? = nil
function Sounds.music(name: string)
	if music and music.Name == name then
		return
	end
	if music then
		music:Destroy()
	end
	local sound = Sounds.loop(name)
	local volume = sound.Volume
	sound.Volume = 0
	TweenService:Create(sound, TweenInfo.new(1), { Volume = volume }):Play()
	music = sound
end

-- Returns whether the sound is on now
function Sounds.toggle(): boolean
	group.Volume = if group.Volume > 0 then 0 else 0.5
	return group.Volume > 0
end

return Sounds
