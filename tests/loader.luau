-- Loads the game's modules outside Roblox by faking script.Parent and require.
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local function scan(path: string, parent)
	local node = { Parent = parent, __path = path }
	function node.WaitForChild(me, name)
		return me[name]
	end
	if fs.isDir(path) then
		for _, entry in fs.readDir(path) do
			local name = entry:match("^([^.]+)")
			node[name] = scan(path .. "/" .. entry, node)
		end
	else
		-- Lune has no working CurrentCamera, so tests hand in their own camera table
		node.__source = fs.readFile(path):gsub("workspace%.CurrentCamera", "testCamera"):gsub("view%.CurrentCamera = camera", ""):gsub("view%.AbsoluteSize", "testSize")
	end
	return node
end

local function load(root: string, env: any)
	local cache = {}
	local function req(target)
		if cache[target.__path] == nil then
			local e = table.clone(env)
			e.script = target
			e.require = req
			cache[target.__path] = luau.load(target.__source, { debugName = target.__path, environment = e, injectGlobals = true })()
		end
		return cache[target.__path]
	end
	-- runs an init script, where script is the folder itself
	local function run(folder, init)
		local e = table.clone(env)
		e.script, e.require = folder, req
		luau.load(init.__source, { debugName = init.__path, environment = e, injectGlobals = true })()
	end
	return scan(root, nil), req, run
end

return load
