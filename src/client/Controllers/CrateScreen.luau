-- Your crates, and the reveal when you open one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarModel = require(script.Parent.CarModel)
local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Config = require(ReplicatedStorage.Shared.Config)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local TILT = { -2, 1, -1, 2 }

local CrateScreen = {}

-- actions = { open(name), buy() }
function CrateScreen.new(gui: ScreenGui, actions)
	-- the shade reaches above the screen area to cover Roblox's top bar space too
	local shade = Ui.new("TextButton", {
		Name = "Crates",
		Parent = gui,
		Position = UDim2.fromOffset(0, -80),
		Size = UDim2.new(1, 0, 1, 80),
		BackgroundColor3 = Color3.fromHex("1c1028"),
		BackgroundTransparency = 0.18,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 5,
	})
	local area = Ui.new("Frame", { Parent = shade, Position = UDim2.fromOffset(0, 80), Size = UDim2.new(1, 0, 1, -80), BackgroundTransparency = 1 })
	local title = Ui.label(area, "YOUR CRATES", 0.25, 0.01, 0.5, 0.13, 56)
	local list = Ui.frame(area, 0, 0, 1, 1)
	local reveal = Ui.frame(area, 0, 0, 1, 1)
	reveal.Visible = false

	local coins, openingUntil = 0, 0 -- the wait stops a double tap from opening two crates
	local boxes = {}
	for i, name in Config.CRATE_ORDER do
		local crate = Config.CRATES[name]
		local paper = Ui.paper(list, 0.12 + (i - 1) * 0.265, 0.17, 0.23, 0.6, TILT[i])
		Ui.crate(paper, name, 0.14, 0.03, 0.72, 0.4)
		Ui.label(paper, `{name:upper()} CRATE`, 0.06, 0.43, 0.88, 0.11, 30, Ui.RED)
		Ui.label(paper, `{crate.parts} PARTS`, 0.06, 0.53, 0.88, 0.07, 20, Ui.BROWN)
		for k, rarity in Config.RARITIES do
			local x, y = 0.07 + (k - 1) % 2 * 0.45, 0.61 + (k - 1) // 2 * 0.075
			Ui.frame(paper, x, y + 0.012, 0.03, 0.05, Ui.RARITY[rarity])
			Ui.label(paper, `{rarity} {crate.odds[rarity]}%`, x + 0.05, y, 0.4, 0.072, 17, Ui.BROWN, Enum.TextXAlignment.Left)
		end
		local button, label = Ui.button(paper, "", 0.1, 0.8, 0.8, 0.15, Ui.RED, function()
			if os.clock() > openingUntil and boxes[name].count > 0 then
				openingUntil = os.clock() + 3
				actions.open(name)
			end
		end)
		boxes[name] = { button = button, label = label, count = 0 }
	end
	local buyButton = Ui.button(list, `Buy {Config.SHOP_CRATE} crate   {Config.SHOP_PRICE} coins`, 0.2, 0.84, 0.36, 0.11, Ui.GREEN, function()
		if coins >= Config.SHOP_PRICE then
			actions.buy()
		end
	end)
	Ui.button(list, "Close", 0.6, 0.84, 0.18, 0.11, Ui.PURPLE, function()
		shade.Visible = false
	end)

	local results = Ui.new("Frame", {
		Parent = reveal,
		Position = UDim2.fromScale(0.05, 0.2),
		Size = UDim2.fromScale(0.9, 0.55),
		BackgroundTransparency = 1,
	}, {
		Ui.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0.03, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local done = Ui.button(reveal, "Take them", 0.38, 0.82, 0.24, 0.13, Ui.RED, function()
		reveal.Visible, list.Visible = false, true
		title.Text = "YOUR CRATES"
	end)

	local screen = {}

	function screen.setState(state)
		coins = state.coins
		for name, box in boxes do
			box.count = state.crates[name]
			box.label.Text = if box.count > 0 then `OPEN   {box.count}` else "NONE"
			box.button.BackgroundColor3 = if box.count > 0 then Ui.RED else Ui.GREY
		end
		buyButton.BackgroundColor3 = if coins >= Config.SHOP_PRICE then Ui.GREEN else Ui.GREY
	end

	function screen.open()
		shade.Visible = true
		Ui.appear(area)
	end

	function screen.showResults(name: string, parts)
		title.Text = `{name:upper()} CRATE`
		Sounds.play("crateOpen")
		list.Visible, reveal.Visible, done.Visible = false, true, false
		for _, child in results:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for i, entry in parts do
			task.wait(if i == 1 then 0.25 else 0.45)
			local part = Catalog.byId[entry.id]
			-- the list resets the tilt of its own children, so the paper sits in a holder
			local holder = Ui.frame(results, 0, 0, 0.21, 1)
			holder.LayoutOrder = i
			local paper = Ui.paper(holder, 0, 0, 1, 1, TILT[i])
			Ui.picture(paper, 0.08, 0.08, 0.84, 0.48, function(c)
				CarModel.icon(part.id, c)
			end)
			Ui.label(paper, part.name:upper(), 0.05, 0.6, 0.9, 0.14, 30, Ui.RED)
			local extra = if entry.result == "new" then "NEW PART!" elseif entry.result == "copy" then "+1 COPY" else `+{entry.result} COINS`
			Ui.label(paper, extra, 0.05, 0.76, 0.9, 0.11, 24, if entry.result == "new" then Ui.PURPLE else Ui.BROWN)
			local tape = Ui.tape(paper, 0.2, 0.93, 0.6, 0.11, -2, Ui.RARITY[part.rarity])
			Ui.label(tape, part.rarity:upper(), 0.05, 0.05, 0.9, 0.9, 20)
			Ui.appear(paper)
			Sounds.play("reveal", 0.7 + table.find(Config.RARITIES, part.rarity) * 0.2)
		end
		done.Visible = true
	end

	return screen
end

return CrateScreen
