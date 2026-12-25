-- Building blocks for the screens: cut paper, slanted red buttons, tall letters, painted icons.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Paint = require(script.Parent.Paint)
local Sounds = require(script.Parent.Sounds)

local rgb = Color3.fromHex

local Ui = {
	WHITE = rgb("fffdf5"),
	PAPER = rgb("f4eadb"),
	BROWN = rgb("7a4f42"),
	SOFT = rgb("a58c7c"),
	INK = rgb("2b2138"),
	YELLOW = rgb("ffc93a"),
	CREAM = rgb("fff0bd"),
	GREEN = rgb("6f9d1e"),
	RED = rgb("d2261b"),
	GREY = rgb("9a8f93"),
	PURPLE = rgb("6a3a94"),
	RARITY = {
		Common = rgb("8d9bb0"),
		Rare = rgb("2f8fe0"),
		Epic = rgb("9a45d8"),
		Legendary = rgb("f58a12"),
	},
}

local FONT = Font.new(Font.fromEnum(Enum.Font.Oswald).Family, Enum.FontWeight.Bold)
local POP = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)
local BOUNCE = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- letters grow along on big screens
local worldCamera = workspace.CurrentCamera
local function limitText(limit: UITextSizeConstraint)
	limit.MaxTextSize = limit:GetAttribute("Size") * 1.3 * math.max(1, worldCamera.ViewportSize.Y / 720)
end
worldCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	for _, inst in Players.LocalPlayer.PlayerGui:GetDescendants() do
		if inst:IsA("UITextSizeConstraint") and inst:GetAttribute("Size") then
			limitText(inst)
		end
	end
end)

function Ui.new(class: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(class)
	for name, value in props do
		if name ~= "Parent" then
			(inst :: any)[name] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	inst.Parent = props.Parent
	return inst
end

-- Hard edged shades across a frame, so it looks folded or cut instead of flat.
-- tones = { shade, where it ends (0 to 1), next shade, ... }
local function cut(parent: Instance, angle: number, tones: { number })
	local points, from = {}, 0
	for i = 1, #tones, 2 do
		local grey = Color3.new(tones[i], tones[i], tones[i])
		local to = tones[i + 1]
		table.insert(points, ColorSequenceKeypoint.new(from, grey))
		table.insert(points, ColorSequenceKeypoint.new(if to == 1 then 1 else to - 0.002, grey))
		from = to
	end
	Ui.new("UIGradient", { Parent = parent, Rotation = angle, Color = ColorSequence.new(points) })
end

-- x, y, w and h are fractions of the parent everywhere below
function Ui.frame(parent: Instance?, x, y, w, h, color: Color3?, transparency: number?): Frame
	return Ui.new("Frame", {
		Parent = parent,
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		BackgroundColor3 = color or Ui.INK,
		BackgroundTransparency = if color then transparency or 0 else 1,
		BorderSizePixel = 0,
	})
end

-- Sheet of paper with a shadow, folds and a slight tilt. Put content on the returned frame.
function Ui.paper(parent: Instance?, x, y, w, h, tilt: number?, color: Color3?): Frame
	local holder = Ui.frame(parent, x, y, w, h)
	holder.Rotation = tilt or 0
	local shadow = Ui.frame(holder, 0, 0, 1, 1, Ui.INK, 0.72)
	shadow.Position = UDim2.new(0, 5, 0, 6)
	local sheet = Ui.frame(holder, 0, 0, 1, 1, color or Ui.PAPER)
	cut(sheet, 62, { 1, 0.36, 0.965, 0.7, 0.99, 0.93, 0.93, 1 })
	return holder
end

function Ui.tape(parent: Instance, x, y, w, h, tilt: number, color: Color3): Frame
	local tape = Ui.frame(parent, x, y, w, h, color, 0.1)
	tape.Rotation = tilt
	cut(tape, 100, { 1, 0.45, 0.88, 1 })
	return tape
end

function Ui.label(parent: Instance?, text: string, x, y, w, h, maxSize: number?, color: Color3?, align: Enum.TextXAlignment?): TextLabel
	local limit = Ui.new("UITextSizeConstraint", { MinTextSize = 8 })
	limit:SetAttribute("Size", maxSize or 28)
	limitText(limit)
	return Ui.new("TextLabel", {
		Parent = parent,
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		BackgroundTransparency = 1,
		FontFace = FONT,
		Text = text,
		TextColor3 = color or Ui.WHITE,
		TextScaled = true,
		TextXAlignment = align or Enum.TextXAlignment.Center,
	}, { limit })
end

-- For letters that float on top of the scenery
function Ui.shadowed(label: TextLabel): TextLabel
	Ui.new("UIStroke", { Parent = label, Thickness = 1.5, Color = Ui.INK, Transparency = 0.45 })
	return label
end

function Ui.pop(inst: GuiObject)
	local scale = inst:FindFirstChildOfClass("UIScale") or Ui.new("UIScale", { Parent = inst })
	scale.Scale = 1
	TweenService:Create(scale, POP, { Scale = 0.93 }):Play()
end

function Ui.appear(inst: GuiObject)
	local scale = inst:FindFirstChildOfClass("UIScale") or Ui.new("UIScale", { Parent = inst })
	scale.Scale = 0.3
	TweenService:Create(scale, BOUNCE, { Scale = 1 }):Play()
end

-- Invisible button, for tapping on pictures
function Ui.hotspot(parent: Instance?, x, y, w, h, onClick: () -> ()): TextButton
	local button = Ui.new("TextButton", {
		Parent = parent,
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		BackgroundColor3 = Ui.INK,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
	})
	button.Activated:Connect(function()
		Ui.pop(button)
		Sounds.play("button")
		onClick()
	end)
	return button
end

-- A slanted cut-out button. Returns the button and its text label.
function Ui.button(parent: Instance?, text: string, x, y, w, h, color: Color3, onClick: () -> (), maxSize: number?): (TextButton, TextLabel)
	local button = Ui.hotspot(parent, x, y, w, h, onClick)
	button.Rotation = -1
	button.BackgroundColor3 = color
	button.BackgroundTransparency = 0
	button.AutoButtonColor = true
	cut(button, 24, { 0.9, 0.07, 1, 0.3, 0.93, 0.62, 1, 0.86, 0.86, 0.95, 0.72, 1 })
	local label = Ui.label(button, text:upper(), 0.06, 0.12, 0.88, 0.76, maxSize or 34, Ui.CREAM)
	return button, label
end

-- A painted picture. draw(paint) paints around any point, the camera finds it.
function Ui.picture(parent: Instance?, x, y, w, h, draw: (any) -> ()): ViewportFrame
	local view = Ui.new("ViewportFrame", {
		Parent = parent,
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		BackgroundTransparency = 1,
		Ambient = rgb("e4dce4"),
		LightColor = rgb("8c8478"),
		LightDirection = Vector3.new(-0.3, -0.6, -1),
	})
	local model = Instance.new("Model")
	local paint = Paint.new(model)
	draw(paint)
	model.Parent = view
	-- measured by hand, because GetBoundingBox follows the turn of the first part
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, item in paint.items do
		local cf, half = item.offset, item.part.Size / 2
		local r, u, l = cf.RightVector * half.X, cf.UpVector * half.Y, cf.LookVector * half.Z
		local reach = Vector3.new(math.abs(r.X) + math.abs(u.X) + math.abs(l.X), math.abs(r.Y) + math.abs(u.Y) + math.abs(l.Y), math.abs(r.Z) + math.abs(u.Z) + math.abs(l.Z))
		low, high = low:Min(cf.Position - reach), high:Max(cf.Position + reach)
	end
	local center, size = (low + high) / 2, high - low
	local camera = Ui.new("Camera", { FieldOfView = 12, Parent = view })
	view.CurrentCamera = camera
	-- fits the whole picture, also when the frame is narrower than it is high
	local function fit()
		local shape = view.AbsoluteSize.X / math.max(1, view.AbsoluteSize.Y)
		local needed = math.max(size.Y, size.X / math.max(shape, 0.1))
		camera.CFrame = CFrame.new(center + Vector3.new(0, 0, needed * 0.56 / math.tan(math.rad(6)) + size.Z / 2))
	end
	fit()
	view:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	return view
end

local ICONS = {}
function ICONS.coin(c)
	c:gem(0, 0, 1, 6, 1, rgb("f58a12"), 0.8)
	c:gem(0, 0, 0.55, 6, 1.2, rgb("ffcf3a"), 0.6)
end
function ICONS.heart(c)
	c:poly({ 0, -1, 1, 0.1, 0.95, 0.65, 0.5, 0.95, 0, 0.6, -0.5, 0.95, -0.95, 0.65, -1, 0.1 }, 1, rgb("e0301e"), { contrast = 0.7 })
end
function ICONS.energy(c)
	c:poly({ -0.1, -1, 0.7, 0.2, 0.15, 0.2, 0.45, 1, -0.35, 1, -0.65, -0.1, -0.1, -0.1 }, 1, rgb("ff9d14"), { contrast = 0.8 })
end
function ICONS.damage(c)
	c:poly({ -0.35, -0.5, 0.75, 0.55, 0.95, 1, 0.5, 0.8, -0.55, -0.3 }, 1, rgb("7fc4e8"), { contrast = 0.7 })
	c:poly({ -0.95, -0.1, -0.1, -0.95, 0.1, -0.7, -0.7, 0.1 }, 1.1, rgb("9c5a34"), { contrast = 0.5 })
	c:poly({ -1, -0.85, -0.8, -1, -0.4, -0.6, -0.6, -0.4 }, 1.05, rgb("6b3528"))
end
function ICONS.speed(c)
	c:poly({ -0.9, -0.8, -0.2, -0.8, 0.5, 0, -0.2, 0.8, -0.9, 0.8, -0.2, 0 }, 1, rgb("3aa79c"), { contrast = 0.7 })
	c:poly({ 0, -0.8, 0.4, -0.8, 1, 0, 0.4, 0.8, 0, 0.8, 0.65, 0 }, 1, rgb("3aa79c"), { contrast = 0.7 })
end
function ICONS.size(c)
	c:disc(0, 0, 2, 1, rgb("3a3048"))
	c:disc(0, 0, 1.3, 1.1, rgb("d9c9b4"))
	c:disc(0, 0, 0.5, 1.2, rgb("e0301e"))
end
function ICONS.up(c)
	c:poly({ -0.9, -1, 0.9, -1, 0.9, 0.35, 0, 1, -0.9, 0.35 }, 1, rgb("4a2f86"), { contrast = 0.4 })
	c:poly({ -0.6, -0.55, 0, 0, 0.6, -0.55, 0.6, 0, 0, 0.55, -0.6, 0 }, 1.1, rgb("ffd23a"), { contrast = 0.4 })
end

function Ui.icon(parent: Instance?, name: string, x, y, w, h): ViewportFrame
	return Ui.picture(parent, x, y, w, h, ICONS[name])
end

local CRATE_COLORS = { Wooden = rgb("c47a34"), Metal = rgb("8f9cbc"), Golden = rgb("f7a80c") }
function Ui.crate(parent: Instance?, name: string, x, y, w, h): ViewportFrame
	local color = CRATE_COLORS[name]
	return Ui.picture(parent, x, y, w, h, function(c)
		c:poly({ -2, -1.6, 1.9, -1.7, 2.1, 1.1, -2.1, 1.2 }, 2, color, { contrast = 0.65 })
		c:poly({ -2.3, 0.75, 2.3, 0.65, 2.1, 1.7, -2, 1.8 }, 2.2, color, { contrast = 0.6, tone = 0.2 })
		c:poly({ -2.2, -1.85, 2.1, -1.95, 2.1, -1.45, -2.1, -1.35 }, 2.2, Paint.shade(color, -0.55))
		c:stripes(0, -0.4, 3.6, 0.55, 2.15, Ui.YELLOW, Ui.INK, -1.5)
		c:poly({ -0.5, 0, 0.5, 0, 0.55, 1, -0.55, 1.05 }, 2.4, rgb("5a5570"), { contrast = 0.6 })
		c:bolt(0, 0.5, 0.45, 2.5, Ui.YELLOW, 90)
	end)
end

-- Dark violet edges around the screen, so your eye goes to the middle
function Ui.vignette(parent: Instance)
	local function edge(x, y, w, h, rotation)
		local frame = Ui.frame(parent, x, y, w, h, Color3.fromHex("22103a"))
		frame.ZIndex = -5
		Ui.new("UIGradient", {
			Parent = frame,
			Rotation = rotation,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.35),
				NumberSequenceKeypoint.new(0.45, 0.8),
				NumberSequenceKeypoint.new(1, 1),
			}),
		})
	end
	edge(0, -0.1, 0.24, 1.2, 0)
	edge(0.76, -0.1, 0.24, 1.2, 180)
	edge(0, 0.72, 1, 0.3, 270)
	edge(0, -0.1, 1, 0.24, 90)
end

function Ui.number(n: number): string
	return (tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", ""))
end

return Ui
