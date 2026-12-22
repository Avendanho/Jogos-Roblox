-- Fumaça provisória de quando uma comida escapa ou some. Criada no servidor, aparece para todos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.shared.Config.Foods).smoke

local FoodSmoke = {}

local function getFolder(): Folder
	local folder = workspace:FindFirstChild(Config.folder)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = Config.folder
		folder.Parent = workspace
	end
	return folder :: Folder
end

function FoodSmoke.Puff(position: Vector3)
	local part = Instance.new("Part")
	part.Name = "Smoke"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.new(position)

	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = Config.texture
	emitter.Color = ColorSequence.new(Config.color)
	emitter.Size = NumberSequence.new(Config.size[1], Config.size[2])
	emitter.Transparency = NumberSequence.new(0.2, 1)
	emitter.Lifetime = NumberRange.new(Config.lifetime[1], Config.lifetime[2])
	emitter.Speed = NumberRange.new(Config.speed[1], Config.speed[2])
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rate = Config.rate
	emitter.LightInfluence = 0
	emitter.Parent = part
	part.Parent = getFolder()

	-- Liga por um instante (propriedade replica) e apaga depois que as partículas somem.
	task.delay(Config.emitSeconds, function()
		emitter.Enabled = false
	end)
	task.delay(Config.emitSeconds + Config.lifetime[2] + 0.5, function()
		part:Destroy()
	end)
end

return FoodSmoke
