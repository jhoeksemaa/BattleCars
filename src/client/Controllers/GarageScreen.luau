-- The garage: pick parts, upgrade them, start a fight.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Build = require(Shared.Build)
local CarModel = require(script.Parent.CarModel)
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local Progress = require(Shared.Progress)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local TABS = { { "body", "Body" }, { "wheels", "Wheels" }, { "weapon", "Weapon" }, { "gadget", "Gadget" } }
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local GarageScreen = {}

-- actions = { equip(slot, id), upgrade(id), fight(), crates() }
function GarageScreen.new(gui: ScreenGui, actions)
	local state
	local tab = "weapon"
	local selected: string? = nil -- part shown on the paper
	local slot: string | number = 1 -- slot the player tapped
	local render

	local root = Ui.frame(gui, 0, 0, 1, 1)
	root.Name = "Garage"
	Ui.vignette(root)

	-- top left: money and stage, straight on the scenery
	Ui.icon(root, "coin", 0.008, 0.01, 0.05, 0.085)
	local coins = Ui.shadowed(Ui.label(root, "", 0.058, 0.005, 0.12, 0.095, 40, nil, LEFT))
	local stage = Ui.shadowed(Ui.label(root, "", 0.17, 0.015, 0.14, 0.075, 30, Ui.YELLOW, LEFT))

	local soundLabel = Ui.shadowed(Ui.label(root, "SOUND ON", 0.33, 0.02, 0.1, 0.06, 20, Ui.CREAM, LEFT))
	Ui.hotspot(root, 0.32, 0, 0.12, 0.1, function()
		soundLabel.Text = if Sounds.toggle() then "SOUND ON" else "SOUND OFF"
	end)

	-- top right: crates
	Ui.crate(root, "Wooden", 0.885, 0.005, 0.1, 0.17)
	local badge = Ui.tape(root, 0.955, 0.0, 0.035, 0.06, 5, Ui.RED)
	local badgeText = Ui.label(badge, "", 0.05, 0.02, 0.9, 0.96, 24, Ui.CREAM)
	Ui.shadowed(Ui.label(root, "CRATES", 0.79, 0.055, 0.095, 0.07, 28, nil, RIGHT))
	Ui.hotspot(root, 0.79, 0, 0.21, 0.18, actions.crates)

	-- left: the parts, floating on a dark strip
	local strip = Ui.frame(root, 0, 0.115, 0.255, 0.885, Ui.INK, 0.45)
	local tabLabels = {}
	for i, info in TABS do
		local x = 0.02 + (i - 1) * 0.245
		local label = Ui.label(strip, info[2]:upper(), x, 0.012, 0.225, 0.075, 24)
		local line = Ui.frame(strip, x + 0.01, 0.085, 0.205, 0.009, Ui.RED)
		line.Rotation = -1
		tabLabels[info[1]] = { label = label, line = line }
		Ui.hotspot(strip, x, 0, 0.235, 0.1, function()
			tab = info[1]
			render()
		end)
	end
	local grid = Ui.new("ScrollingFrame", {
		Parent = strip,
		Position = UDim2.fromScale(0.02, 0.105),
		Size = UDim2.fromScale(0.97, 0.89),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 5,
	}, {
		Ui.new("UIGridLayout", {
			CellSize = UDim2.new(1 / 2, -10, 0, 2000),
			CellPadding = UDim2.fromOffset(7, 7),
			SortOrder = Enum.SortOrder.LayoutOrder,
			-- the height is only a maximum, the shape comes from the ratio
		}, { Ui.new("UIAspectRatioConstraint", { AspectRatio = 1.12 }) }),
		Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 6) }),
	})

	local cards = {}
	for i, part in Catalog.list do
		local card = Ui.hotspot(grid, 0, 0, 1, 1, function()
			selected = part.id
			render()
		end)
		card.BackgroundColor3 = Ui.PAPER
		cards[part.id] = {
			button = card,
			picture = Ui.picture(card, 0.08, 0.03, 0.84, 0.7, function(c)
				CarModel.icon(part.id, c)
			end),
			info = Ui.label(card, "", 0.09, 0.76, 0.86, 0.22, 19, nil, LEFT),
			up = Ui.icon(card, "up", 0.76, 0.5, 0.22, 0.28),
			used = Ui.tape(card, 0.04, 0.05, 0.26, 0.17, -6, Ui.RED),
		}
		Ui.frame(card, 0.02, 0.78, 0.03, 0.18, Ui.RARITY[part.rarity])
		Ui.label(cards[part.id].used, "ON", 0.05, 0, 0.9, 1, 15, Ui.CREAM)
		card.LayoutOrder = i
	end

	-- the paper with the details of one part
	local paper = Ui.paper(root, 0.275, 0.17, 0.2, 0.66, -1.5)
	local rarityTape = Ui.tape(paper, 0.3, -0.035, 0.4, 0.075, 2, Ui.RED)
	local rarityText = Ui.label(rarityTape, "", 0.05, 0.05, 0.9, 0.9, 17, Ui.WHITE)
	local title = Ui.label(paper, "", 0.07, 0.05, 0.86, 0.1, 32, Ui.RED, LEFT)
	local level = Ui.label(paper, "", 0.07, 0.15, 0.86, 0.065, 20, Ui.BROWN, LEFT)
	local bigPicture = Ui.frame(paper, 0.14, 0.225, 0.72, 0.24)
	local text = Ui.label(paper, "", 0.07, 0.475, 0.86, 0.12, 18, Ui.SOFT, LEFT)
	text.TextYAlignment = Enum.TextYAlignment.Top
	local stats = Ui.frame(paper, 0.07, 0.605, 0.86, 0.09)
	local equip, equipLabel = Ui.button(paper, "", 0.06, 0.715, 0.88, 0.12, Ui.GREEN, function()
		if selected then
			local at = table.find(state.slots, selected)
			if at then
				actions.equip(at, "")
			else
				actions.equip(if Catalog.byId[selected].kind == "body" then "body" else slot, selected)
			end
		end
	end, 26)
	local upgrade, upgradeLabel = Ui.button(paper, "", 0.06, 0.855, 0.88, 0.12, Ui.RED, function()
		if selected then
			actions.upgrade(selected)
		end
	end, 26)

	local message = Ui.paper(root, 0.52, 0.02, 0.24, 0.08, 1)
	local messageText = Ui.label(message, "", 0.05, 0.1, 0.9, 0.8, 26, Ui.RED)
	message.Visible = false

	-- under the car: its numbers and slots
	Ui.icon(root, "heart", 0.5, 0.735, 0.032, 0.055)
	local health = Ui.shadowed(Ui.label(root, "", 0.534, 0.73, 0.07, 0.065, 28, nil, LEFT))
	Ui.icon(root, "energy", 0.606, 0.735, 0.032, 0.055)
	local energy = Ui.shadowed(Ui.label(root, "", 0.638, 0.73, 0.09, 0.065, 28, nil, LEFT))
	local slotBar = Ui.new("Frame", {
		Parent = root,
		Position = UDim2.fromScale(0.375, 0.845),
		Size = UDim2.fromScale(0.385, 0.14),
		BackgroundTransparency = 1,
	}, {
		Ui.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Padding = UDim.new(0.014, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	-- bottom right: the next opponent and the fight button
	local versus = Ui.paper(root, 0.79, 0.665, 0.19, 0.125, 1.5)
	local opponentName = Ui.label(versus, "", 0.06, 0.05, 0.88, 0.5, 25, Ui.BROWN, LEFT)
	local opponentPower = Ui.label(versus, "", 0.06, 0.53, 0.88, 0.4, 19, Ui.SOFT, LEFT)
	local fightButton = Ui.button(root, "FIGHT", 0.775, 0.8, 0.215, 0.175, Ui.RED, actions.fight, 72)

	local function slotKind(which: string | number): string
		if typeof(which) == "number" then
			return Catalog.byId[state.body].slots[which].kind
		end
		return if which == "body" then "body" else "wheels"
	end

	-- When a weapon or gadget is picked, make sure a slot of that kind is chosen.
	local function fixSlot(kind: string)
		if kind == "body" then
			return
		end
		if kind == "wheels" then
			slot = if slot == "front" then "front" else "back"
			return
		end
		if typeof(slot) == "number" and Catalog.byId[state.body].slots[slot] and slotKind(slot) == kind then
			return
		end
		slot = 0
		for i, info in Catalog.byId[state.body].slots do
			if info.kind == kind and (slot == 0 or (state.slots[slot] ~= "" and state.slots[i] == "")) then
				slot = i
			end
		end
	end

	-- icon and number pairs for a part
	local function numbers(part, partLevel: number)
		local m = Build.levelMult(partLevel)
		local function whole(n)
			return tostring(math.floor(n + 0.5))
		end
		local list = {}
		if part.hp then
			table.insert(list, { "heart", whole(part.hp * m) })
		elseif part.effect == "armor" then
			table.insert(list, { "heart", "+" .. whole(part.amount * m) })
		elseif part.effect == "heal" then
			table.insert(list, { "heart", `+{math.floor(part.amount * m * 10 + 0.5) / 10}/s` })
		end
		if part.damage then
			local each = if part.mode == "contact" or part.mode == "fork" then "1s" else part.every .. "s"
			table.insert(list, { "damage", `{whole(part.damage * m)}/{each}` })
		elseif part.effect == "power" then
			table.insert(list, { "damage", `+{whole(part.amount * m * 100)}%` })
		elseif part.every then
			table.insert(list, { "damage", `{whole(part.amount * m)}/{part.every}s` })
		end
		if part.speed then
			table.insert(list, { "speed", tostring(part.speed) })
			table.insert(list, { "size", tostring(math.floor(part.radius * 10 + 0.5)) })
		end
		if part.energy then
			table.insert(list, { "energy", (if part.kind == "body" then "+" else "") .. part.energy })
		end
		return list
	end

	local function setButton(button, label, color: Color3, words: string, enabled: boolean)
		button.BackgroundColor3 = if enabled then color else Ui.GREY
		button.Active = enabled
		button.AutoButtonColor = enabled
		label.Text = words:upper()
	end

	local shownPicture = ""
	local function renderDetails()
		local part = selected and Catalog.byId[selected]
		paper.Visible = part ~= nil
		if not part then
			return
		end
		local owned = state.parts[part.id]
		title.Text = part.name:upper()
		rarityText.Text = part.rarity:upper()
		rarityTape.BackgroundColor3 = Ui.RARITY[part.rarity]
		level.Text = if not owned
			then "NOT FOUND YET"
			elseif owned.level >= Config.MAX_LEVEL then `LEVEL {owned.level}`
			else `LEVEL {owned.level}    COPIES {owned.copies}/{Config.UPGRADE_COPIES[owned.level]}`
		text.Text = part.desc
		if shownPicture ~= part.id then
			shownPicture = part.id
			bigPicture:ClearAllChildren()
			Ui.picture(bigPicture, 0, 0, 1, 1, function(c)
				CarModel.icon(part.id, c)
			end)
		end
		stats:ClearAllChildren()
		for i, pair in numbers(part, if owned then owned.level else 1) do
			local x = (i - 1) * 0.345
			Ui.icon(stats, pair[1], x, 0.05, 0.12, 0.9)
			Ui.label(stats, pair[2], x + 0.125, 0, 0.215, 1, 21, Ui.PURPLE, LEFT)
		end
		upgrade.Visible = owned ~= nil
		if not owned then
			setButton(equip, equipLabel, Ui.GREEN, "Look in crates", false)
			return
		end
		if part.kind == "wheels" then
			local on = state.wheels[if slot == "front" then 2 else 1] == part.id
			setButton(equip, equipLabel, Ui.GREEN, if on then `Is the {slot} wheel` else `Put on {slot}`, not on)
		elseif state.body == part.id then
			setButton(equip, equipLabel, Ui.GREEN, "On your car", false)
		elseif table.find(state.slots, part.id) then
			setButton(equip, equipLabel, Ui.PURPLE, "Take off", true)
		else
			setButton(equip, equipLabel, Ui.GREEN, "Put on", true)
		end
		if owned.level >= Config.MAX_LEVEL then
			setButton(upgrade, upgradeLabel, Ui.RED, "Max level", false)
		elseif owned.copies < Config.UPGRADE_COPIES[owned.level] then
			setButton(upgrade, upgradeLabel, Ui.RED, "Find more copies", false)
		else
			setButton(upgrade, upgradeLabel, Ui.RED, `Upgrade {Ui.number(Config.UPGRADE_COINS[owned.level])} coins`, Progress.canUpgrade(state, part.id))
		end
	end

	local function renderSlots(build)
		for _, child in slotBar:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local list = { "body", "back", "front" }
		for i in build.slots do
			table.insert(list, i)
		end
		for order, which in list do
			local id = if typeof(which) == "number"
				then state.slots[which]
				elseif which == "body" then state.body
				else state.wheels[if which == "back" then 1 else 2]
			local kind = slotKind(which)
			local button = Ui.hotspot(slotBar, 0, 0, 0.13, 1, function()
				slot, tab = which, kind
				selected = if id ~= "" then id else nil
				render()
			end)
			button.LayoutOrder = order
			button.BackgroundTransparency = 0.45
			Ui.frame(button, 0, 0.95, 1, 0.05, if which == slot then Ui.YELLOW elseif id == "" then Ui.GREY else Ui.RARITY[Catalog.byId[id].rarity])
			if id == "" then
				Ui.label(button, "+", 0.1, 0.02, 0.8, 0.6, 44)
				Ui.label(button, kind:upper(), 0.04, 0.64, 0.92, 0.26, 15)
			else
				Ui.picture(button, 0.05, 0.06, 0.9, if kind == "wheels" then 0.62 else 0.84, function(c)
					CarModel.icon(id, c)
				end)
				if kind == "wheels" then
					Ui.label(button, (which :: string):upper(), 0.04, 0.68, 0.92, 0.25, 15)
				end
			end
		end
	end

	function render()
		local build = Progress.build(state)
		fixSlot(tab)
		coins.Text = Ui.number(state.coins)
		stage.Text = "STAGE " .. state.stage
		local crates = 0
		for _, n in state.crates do
			crates += n
		end
		badge.Visible = crates > 0
		badgeText.Text = tostring(crates)

		for kind, info in tabLabels do
			info.label.TextColor3 = if kind == tab then Ui.YELLOW else Ui.WHITE
			info.line.Visible = kind == tab
		end
		for i, part in Catalog.list do
			local card, owned = cards[part.id], state.parts[part.id]
			card.button.Visible = part.kind == tab
			card.button.LayoutOrder = i + (if owned then 0 else 100)
			card.button.BackgroundTransparency = if selected == part.id then 0.7 else 1
			card.picture.ImageColor3 = if owned then Color3.new(1, 1, 1) else Color3.new(0.12, 0.08, 0.16)
			card.info.Text = if not owned
				then "?"
				elseif owned.level >= Config.MAX_LEVEL then "MAX"
				else `LVL {owned.level}`
			card.up.Visible = Progress.canUpgrade(state, part.id)
			card.used.Visible = part.id == state.body or table.find(state.wheels, part.id) ~= nil or table.find(state.slots, part.id) ~= nil
		end
		renderSlots(build)
		renderDetails()
		health.Text = tostring(math.floor(Build.maxHp(build) + 0.5))
		energy.Text = `{Build.energyUsed(build)}/{Catalog.byId[build.body].energy}`
		opponentName.Text = state.opponent.name:upper()
		opponentName.TextColor3 = if state.opponent.boss then Ui.RED else Ui.BROWN
		opponentPower.Text = `POWER {state.opponent.power}    YOU {Build.power(build)}`
	end

	local screen = {}
	local messageId = 0

	function screen.setState(newState, problem: string?)
		state = newState
		render()
		messageId += 1
		message.Visible = problem ~= nil
		if problem then
			local id = messageId
			messageText.Text = problem:upper()
			Ui.appear(message)
			task.delay(2.5, function()
				if messageId == id then
					message.Visible = false
				end
			end)
		end
	end

	function screen.setVisible(visible: boolean)
		root.Visible = visible
		if visible then
			Ui.pop(fightButton)
		end
	end

	return screen
end

return GarageScreen
