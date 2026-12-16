-- Cria os itens definidos em Content/Items e entrega os iniciais a cada jogador.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Registry = require(ReplicatedStorage.shared.Registry)

local ItemService = {}

local function createTool(definition): Tool
	local tool = Instance.new("Tool")
	tool.Name = definition.name
	tool.CanBeDropped = false
	tool:SetAttribute("ItemId", definition.id)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = definition.size
	handle.Color = definition.color
	handle.Parent = tool

	if definition.tag then
		CollectionService:AddTag(tool, definition.tag)
	end
	return tool
end

local function giveStarterItems(player: Player)
	local backpack = player:WaitForChild("Backpack")
	for _, definition in Registry.GetAll("Items") do
		if definition.starter then
			createTool(definition).Parent = backpack
		end
	end
end

local function onPlayerAdded(player: Player)
	-- O Backpack é recriado a cada respawn, então os itens são entregues de novo.
	player.CharacterAdded:Connect(function()
		giveStarterItems(player)
	end)
	if player.Character then
		task.spawn(giveStarterItems, player)
	end
end

function ItemService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return ItemService
