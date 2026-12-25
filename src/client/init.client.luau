-- The only LocalScript. Switches between the garage and the fights.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local player = game:GetService("Players").LocalPlayer
local Controllers = script:WaitForChild("Controllers")
local BattleScreen = require(Controllers.BattleScreen)
local CarModel = require(Controllers.CarModel)
local CrateScreen = require(Controllers.CrateScreen)
local GarageScreen = require(Controllers.GarageScreen)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Scenery = require(Controllers.Scenery)
local Sounds = require(Controllers.Sounds)
local Ui = require(Controllers.Ui)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local FOV = 30

for _, core in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Chat } do
	StarterGui:SetCoreGuiEnabled(core, false)
end

local gui = Ui.new("ScreenGui", { Name = "BattleCars", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui") })
Scenery.setLight()
local arena = Scenery.buildArena(workspace)
Scenery.buildGarage(workspace)

local fighting = false
local car, shownBuild = nil, ""
local clock = 0

local crates
local garage = GarageScreen.new(gui, {
	equip = function(slot, id)
		Sounds.play("equip")
		remotes.Equip:FireServer(slot, id)
	end,
	upgrade = function(id)
		Sounds.play("upgrade")
		remotes.Upgrade:FireServer(id)
	end,
	fight = function()
		remotes.Fight:FireServer()
	end,
	crates = function()
		crates.open()
	end,
})
crates = CrateScreen.new(gui, {
	open = function(name)
		remotes.OpenCrate:FireServer(name)
	end,
	buy = function()
		remotes.BuyCrate:FireServer()
	end,
})
garage.setVisible(false)

local function setState(state, problem: string?)
	garage.setState(state, problem)
	crates.setState(state)
	-- only rebuild the car when a part changed
	local build = Progress.build(state)
	local key = table.concat({ build.body, build.wheels[1], build.wheels[2], table.unpack(build.slots) }, ",")
	if key ~= shownBuild then
		shownBuild = key
		if car then
			car:destroy()
		end
		car = CarModel.new(build, workspace, BattleScreen.MY_SCARF)
	end
end

remotes.State.OnClientEvent:Connect(function(state, problem)
	setState(state, problem)
	if not fighting then
		garage.setVisible(true)
		Sounds.music("garageMusic")
	end
end)

remotes.CrateResult.OnClientEvent:Connect(crates.showResults)

remotes.Battle.OnClientEvent:Connect(function(data)
	if fighting then
		return
	end
	fighting = true
	garage.setVisible(false)
	Sounds.music("fightMusic")
	BattleScreen.play(gui, arena, data)
	setState(data.state)
	garage.setVisible(true)
	Sounds.music("garageMusic")
	fighting = false
end)

RunService.RenderStepped:Connect(function(dt)
	if fighting then
		return
	end
	clock += dt
	if car then
		car:update(dt, Scenery.GARAGE, 0, car.height, car.angle, 0, 0)
	end
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FOV
	-- the car stands right of the middle, next to the paper with the part details
	local view = camera.ViewportSize
	local distance = 34
	local x = -0.2 * 2 * distance * math.tan(math.rad(FOV / 2)) * view.X / view.Y + math.sin(clock * 0.4) * 0.5
	camera.CFrame = Scenery.GARAGE * CFrame.lookAt(Vector3.new(x, 5, distance), Vector3.new(x, 2.6, 0))
	Scenery.focus(distance)
end)

remotes.Ready:FireServer()
