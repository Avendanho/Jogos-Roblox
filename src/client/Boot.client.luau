local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("shared")
local Loader = require(shared:WaitForChild("Loader"))
local Registry = require(shared:WaitForChild("Registry"))

Registry.Load()
Loader.Run(script.Parent:WaitForChild("Controllers"))
