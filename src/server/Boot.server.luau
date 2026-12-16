local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("shared")
local Loader = require(shared.Loader)
local Net = require(shared.Net)
local Registry = require(shared.Registry)

Registry.Load() -- conteúdo inválido derruba o servidor já na inicialização
Net.Setup()
Loader.Run(script.Parent.Services)
