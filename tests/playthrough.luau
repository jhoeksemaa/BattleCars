-- Runs the real server and client code together with stand-ins for the Roblox services,
-- clicks through the game and saves what is on screen as JSON (tests/out).
-- Run from the project folder: lune run tests/playthrough
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local ltask = require("@lune/task")
local load = require("./loader")

math.randomseed(5)
if not fs.isDir("tests/out") then fs.writeDir("tests/out") end

local simClock = 0
local function signal()
	local list = {}
	return {
		Connect = function(_, fn) table.insert(list, fn) end,
		fire = function(...) for _, fn in list do ltask.spawn(fn, ...) end end,
	}
end

-- real Instances for the client, with the missing engine behaviour filled in
local signals = setmetatable({}, { __mode = "k" })
roblox.implementProperty("GuiButton", "Activated", function(inst)
	signals[inst] = signals[inst] or signal()
	return signals[inst]
end, function() end)
local camera = { ViewportSize = roblox.Vector2.new(1280, 720), GetPropertyChangedSignal = function() return signal() end, WorldToScreenPoint = function() return roblox.Vector3.new(400, 300, 1) end, CFrame = roblox.CFrame.new(), FieldOfView = 70 }
roblox.implementMethod("ViewportFrame", "GetPropertyChangedSignal", function() return signal() end)
local pivots = setmetatable({}, { __mode = "k" })
roblox.implementMethod("PVInstance", "GetPivot", function(inst)
	return pivots[inst] or roblox.CFrame.new()
end)
roblox.implementMethod("PVInstance", "PivotTo", function(inst, cf)
	local delta = cf * (pivots[inst] or roblox.CFrame.new()):Inverse()
	pivots[inst] = cf
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then d.CFrame = delta * d.CFrame end
	end
end)
roblox.implementMethod("Model", "GetBoundingBox", function(inst)
	local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then
			for i = 0, 7 do
				local s = d.Size
				local p = (d.CFrame * roblox.CFrame.new(s.X * (i % 2 - 0.5), s.Y * (i // 2 % 2 - 0.5), s.Z * (i // 4 - 0.5))).Position
				for k, v in { p.X, p.Y, p.Z } do lo[k] = math.min(lo[k], v); hi[k] = math.max(hi[k], v) end
			end
		end
	end
	return roblox.CFrame.new((lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2, (lo[3] + hi[3]) / 2),
		roblox.Vector3.new(hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3])
end)
for _, name in { "Ambient", "OutdoorAmbient", "Brightness", "ColorShift_Top", "ShadowSoftness" } do
	roblox.implementProperty("Folder", name, function() end, function() end)
end
for _, name in { "Play" } do
	roblox.implementMethod("Sound", name, function() end)
end
local world = roblox.Instance.new("Model")
roblox.implementMethod("Model", "BulkMoveTo", function(_, parts, cframes)
	for i, part in parts do part.CFrame = cframes[i] end
end)

-- fake server-side objects
local RS = {}
local function fakeRemote(player)
	local toServer, toClient = signal(), signal()
	return {
		OnServerEvent = toServer, OnClientEvent = toClient,
		FireServer = function(_, ...) toServer.fire(player, ...) end,
		FireClient = function(_, _, ...) toClient.fire(...) end,
	}
end

local playerGui = roblox.Instance.new("Folder")
local present = true
local player = { UserId = 1, Name = "Tester" }
function player.IsDescendantOf() return present end
function player.Kick(_, why) error("kicked: " .. why) end
function player.WaitForChild() return playerGui end

local disk = {}
local store = {
	UpdateAsync = function(_, key, change)
		local old = disk[key] and serde.decode("json", disk[key])
		local new = change(old)
		if new == nil then return nil end
		disk[key] = serde.encode("json", new)
		return serde.decode("json", disk[key])
	end,
}
local Players = { LocalPlayer = player, PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return if present then { player } else {} end }
local rendered = signal()
local services = {
	ReplicatedStorage = RS,
	Players = Players,
	DataStoreService = { GetDataStore = function() return store end },
	RunService = {
		IsStudio = function() return false end,
		RenderStepped = {
			Connect = function(_, fn) rendered:Connect(fn) end,
			Wait = function() ltask.wait(); simClock += 1 / 20; return 1 / 20 end,
		},
	},
	TweenService = { Create = function(_, inst, info, goal)
		return { Play = function() if not info.Reverses then for k, v in goal do inst[k] = v end end end }
	end },
	SoundService = roblox.Instance.new("Folder"),
	Debris = { AddItem = function(_, item, seconds)
		local at = simClock + seconds
		ltask.spawn(function() while simClock < at do ltask.wait() end; pcall(function() item:Destroy() end) end)
	end },
	Lighting = roblox.Instance.new("Folder"),
	StarterGui = { SetCoreGuiEnabled = function() end },
}
local closing
local env = {
	game = { JobId = "test-server", GetService = function(_, name) return services[name] or error("no service " .. name) end,
		IsLoaded = function() return true end, BindToClose = function(_, fn) closing = fn end },
	workspace = world, testCamera = camera, testSize = roblox.Vector2.new(100, 100),
	Enum = roblox.Enum, CFrame = roblox.CFrame, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2,
	UDim2 = roblox.UDim2, UDim = roblox.UDim, Color3 = roblox.Color3, Font = roblox.Font, ColorSequence = roblox.ColorSequence, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, Instance = roblox.Instance,
	TweenInfo = { new = function(_, _, _, _, reverses) return { Reverses = reverses } end },
	Random = { new = function()
		return {
			NextNumber = function(_, a, b) return (a or 0) + math.random() * ((b or 1) - (a or 0)) end,
			NextInteger = function(_, a, b) return math.random(a, b) end,
		}
	end },
	task = { wait = function(s) if s and s > 5 then ltask.wait(1e6) end return ltask.wait() end, spawn = ltask.spawn, delay = ltask.delay },
	os = { clock = function() return simClock end, time = os.time },
	warn = function(...) print("WARN", ...) end,
}

local sharedRoot, req = load("src/shared", env)
RS.Shared = sharedRoot
-- modules load other modules through the shared cache, so config changes are seen everywhere
local serverEnv = table.clone(env)
serverEnv.Instance = { new = function(class)
	if class == "Folder" then
		return setmetatable({}, { __newindex = function(folder, key, value)
			if key == "Parent" then RS.Remotes = folder else rawset(folder, key, value) end
		end })
	end
	return setmetatable({}, { __newindex = function(remote, key, value)
		if key == "Parent" then rawset(value, remote.Name, fakeRemote(player)) else rawset(remote, key, value) end
	end })
end }
local serverRoot, _, runServer = load("src/server", serverEnv)
runServer(serverRoot, serverRoot.init)
function RS.WaitForChild(_, name) return RS[name] end

local clientRoot, _, runClient = load("src/client", env)
runClient(clientRoot, clientRoot.init)

---------------------------------------------------------------- dump
local function cf(c) return { c:GetComponents() } end
local function col(c) return { c.R, c.G, c.B } end
local function part(d)
	return { s = { d.Size.X, d.Size.Y, d.Size.Z }, c = cf(d.CFrame), k = col(d.Color), t = d.Transparency,
		n = d.Material.Name == "Neon", m = d.Material.Name == "Metal", w = d.ClassName, h = if d.ClassName == "Part" then d.Shape.Name else "" }
end
local function parts(root)
	local out = {}
	for _, d in root:GetDescendants() do
		if d:IsA("SurfaceGui") then
			local run = d:FindFirstChildOfClass("Frame"):FindFirstChildOfClass("UIGradient")
			local stops = {}
			for i, k in run.Color.Keypoints do table.insert(stops, { k.Time, k.Value.R, k.Value.G, k.Value.B, run.Transparency.Keypoints[i].Value }) end
			table.insert(out, { s = { d.Parent.Size.X, d.Parent.Size.Y, 0.05 }, c = cf(d.Parent.CFrame), k = { 1, 1, 1 }, t = 0, g = stops, r = run.Rotation, w = "Part", h = "" })
		end
	end
	for _, d in root:GetDescendants() do if d:IsA("BasePart") then table.insert(out, part(d)) end end
	return out
end
local function u2(u) return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset } end
local function guiNode(g)
	local n = { class = g.ClassName, name = g.Name, kids = {} }
	if g:IsA("GuiObject") then
		if not g.Visible or g.ZIndex < 0 then return nil end
		n.pos, n.size, n.anchor = u2(g.Position), u2(g.Size), { g.AnchorPoint.X, g.AnchorPoint.Y }
		n.rot = g.Rotation
		n.bg, n.bt, n.order, n.z = col(g.BackgroundColor3), g.BackgroundTransparency, g.LayoutOrder, g.ZIndex
	end
	if g:IsA("TextLabel") then
		n.text, n.color, n.ax, n.ay = g.Text, col(g.TextColor3), g.TextXAlignment.Name, g.TextYAlignment.Name
	elseif g:IsA("ViewportFrame") then
		n.parts, n.cam, n.fov = parts(g), cf(g:FindFirstChildOfClass("Camera").CFrame), g:FindFirstChildOfClass("Camera").FieldOfView
		n.tint = col(g.ImageColor3)
	end
	for _, c in g:GetChildren() do
		if c:IsA("UICorner") then n.radius = c.CornerRadius.Offset
		elseif c:IsA("UIStroke") then n.stroke = { c.Thickness, col(c.Color) }
		elseif c:IsA("UIGradient") and g.ZIndex >= 0 then
			n.grad = { rot = c.Rotation, keys = {} }
			for _, k in c.Color.Keypoints do table.insert(n.grad.keys, { k.Time, k.Value.R }) end
		elseif c:IsA("UITextSizeConstraint") then n.max = c.MaxTextSize
		elseif c:IsA("UIListLayout") then n.list = { c.Padding.Scale, c.HorizontalAlignment.Name, c.VerticalAlignment.Name }
		elseif c:IsA("UIGridLayout") then
			n.grid = { cell = u2(c.CellSize), pad = u2(c.CellPadding), aspect = c:FindFirstChildOfClass("UIAspectRatioConstraint").AspectRatio }
		elseif c:IsA("GuiObject") then
			local kid = guiNode(c)
			if kid then table.insert(n.kids, kid) end
		end
	end
	return n
end
local gui = playerGui:FindFirstChild("BattleCars")
local function dump(name)
	local kids = {}
	for _, c in gui:GetChildren() do local n = guiNode(c); if n then table.insert(kids, n) end end
	fs.writeFile("tests/out/" .. name .. ".json", serde.encode("json", { cam = cf(camera.CFrame), fov = camera.FieldOfView, parts = parts(world), gui = kids }))
	print("saved", name, #world:GetDescendants() .. " things in the world")
end

---------------------------------------------------------------- play
local function ticks(n) for _ = 1, n do ltask.wait(); simClock += 1 / 20; rendered.fire(1 / 20) end end
local function find(text)
	for _, d in gui:GetDescendants() do
		if d.ClassName == "TextLabel" and d.Text:find(text, 1, true) and d.Parent and d.Parent:IsA("GuiButton") then
			local up, shown = d, true
			while up and up ~= gui do
				if up:IsA("GuiObject") and not up.Visible then shown = false end
				up = up.Parent
			end
			if shown then return d.Parent end
		end
	end
	error("no button: " .. text)
end
local function click(text) signals[find(text)].fire(); ticks(3) end
local function saved() return serde.decode("json", disk.player_1).profile end

local Catalog = req(sharedRoot.Catalog)
-- taps the card of a part in the list on the left
local function card(id)
	local index = table.find(Catalog.list, Catalog.byId[id])
	for _, d in gui:GetDescendants() do
		if d:IsA("GuiButton") and d.Parent:IsA("ScrollingFrame") and d.LayoutOrder % 100 == index then
			signals[d].fire(); ticks(3)
			return
		end
	end
	error("no card " .. id)
end
local function crates()
	for _, d in gui.Garage:GetChildren() do
		if d:IsA("GuiButton") and d.Position.Y.Scale == 0 then signals[d].fire(); ticks(3) end
	end
end

ticks(5)
dump("garage")
card("buzzsaw"); click("TAKE OFF"); click("FIGHT")
assert(gui:FindFirstChild("Battle") == nil, "fight started without a weapon")
card("buzzsaw"); click("PUT ON")
crates(); ticks(2); dump("crates")
click("OPEN"); ticks(60); dump("reveal"); click("TAKE THEM"); click("CLOSE")

local PlayerData = nil
local Remotes = RS.Remotes
Remotes.State.OnClientEvent:Connect(function(state) PlayerData = state end)
local dumps = 0
for fight = 1, 6 do
	-- junk requests must not break anything or give anything
	for _, bad in { 0 / 0, math.huge, -1, "x", {}, true } do
		Remotes.Equip:FireServer(bad, "junk_throne"); Remotes.Equip:FireServer(1, bad); Remotes.Upgrade:FireServer(bad); Remotes.OpenCrate:FireServer(bad)
		ticks(10)
	end
	if fight == 4 then
		-- show off: a strong build against a boss. Goes through the server's own profile.
		Remotes.Ready:FireServer(); ticks(3)
		local p = PlayerData
		p.coins += 5000
		for _, id in { "junk_throne", "monster", "caster", "megasaw", "rocket", "zapper", "booster", "pancake", "drill" } do p.parts[id] = { level = 3, copies = 4 } end
		p.stage = 25
		ticks(30)
		Remotes.Equip:FireServer("body", "junk_throne"); Remotes.Equip:FireServer("back", "caster"); Remotes.Equip:FireServer("front", "monster"); ticks(20)
		Remotes.Equip:FireServer(1, "megasaw"); Remotes.Equip:FireServer(2, "rocket"); Remotes.Equip:FireServer(3, "buzzsaw"); Remotes.Equip:FireServer(4, "booster"); ticks(20)
		card("megasaw"); ticks(60); dump("garage_late")
	end
	local before = simClock
	click("FIGHT")
	local shots = 0
	while true do
		ltask.wait()
		local battle = gui:FindFirstChild("Battle")
		assert(battle, "battle did not start")
		local t = simClock - before
		if fight == 1 or fight == 4 then
			for i, at in { 1, 4.6, 6.5, 8.5 } do
				if shots < i and t >= at then shots = i; dump("fight" .. fight .. "_" .. i) end
			end
		end
		local ok, button = pcall(find, "TO THE GARAGE")
		if ok then
			if fight == 1 or fight == 4 then dump("result" .. fight) end
			signals[button].fire()
			break
		end
		assert(t < 60, "fight never ended")
	end
	for _ = 1, 5 do ltask.wait() end
	assert(gui:FindFirstChild("Battle") == nil and world:FindFirstChild("Effects") == nil, "fight left things behind")
	ticks(3)
	print(string.format("fight %d took %.1fs, coins %d, stage %d", fight, simClock - before, PlayerData and PlayerData.coins or -1, PlayerData and PlayerData.stage or -1))
end

-- leaving saves and frees the data
Players.PlayerRemoving.fire(player)
ticks(3)
local final = serde.decode("json", disk.player_1)
assert(final.lock == nil and final.profile.coins > 0, "not saved or still locked")
print("saved profile:", final.profile.coins, "coins, stage", final.profile.stage)
process.exit(0)
