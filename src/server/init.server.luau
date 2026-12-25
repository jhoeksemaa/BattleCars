-- The only server Script. Starts every module in Systems.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = Instance.new("Folder")
folder.Name = "Remotes"
for _, name in require(ReplicatedStorage.Shared.Remotes) do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
end
folder.Parent = ReplicatedStorage

require(script.Systems.Game).start()
require(script.Systems.PlayerData).start()
