--!strict
-- BaseFoodHabitat (Client): Smoothly animates all free-roaming Brainrot Foods inside every
-- player's enclosed Patisserie Glasshouse Boutique!
-- Foods waddle happily around the Magical Food Sanctuary with bouncing cartoon hops,
-- alternating leg swings, and playful look-around pauses (zero server physics cost!).

local RunService = game:GetService("RunService")

local BaseFoodHabitat = {}

type RoamState = {
	localPos: Vector2,
	targetPos: Vector2,
	yaw: number,
	speed: number,
	pauseUntil: number,
	hopPhase: number,
}

local states: { [Model]: RoamState } = {}
local initialized = false

local function pickSectorSanctuaryPoint(idx: number): Vector2
	-- Keep each roaming food in its own angular wedge so compact name pills NEVER collide!
	local baseAngle = ((idx - 1) % 3) * ((math.pi * 2) / 3) + 0.35
	local angle = baseAngle + (math.random() * 2 - 1) * 0.55
	local radius = 4.8 + math.random() * 3.5
	return Vector2.new(math.cos(angle) * radius, math.sin(angle) * radius)
end

local function getOrCreateState(foodModel: Model): RoamState
	local existing = states[foodModel]
	if existing then return existing end
	local idx = (foodModel:GetAttribute("HabitatIndex") :: number?) or 1
	local a = ((idx - 1) % 3) * ((math.pi * 2) / 3) + 0.35
	local startPt = Vector2.new(math.cos(a) * 6.4, math.sin(a) * 6.4)
	local st: RoamState = {
		localPos = startPt,
		targetPos = pickSectorSanctuaryPoint(idx),
		yaw = a,
		speed = 2.8 + (idx % 3) * 0.6,
		pauseUntil = 0,
		hopPhase = idx * 1.3,
	}
	states[foodModel] = st
	return st
end

function BaseFoodHabitat.Initialize()
	if initialized then return end
	initialized = true

	RunService.RenderStepped:Connect(function(dt: number)
		local hub = workspace:FindFirstChild("DDTF_Hub")
		local plots = hub and hub:FindFirstChild("BasePlots")
		if not plots then return end

		local now = os.clock()

		-- Clean up states for destroyed food models
		for model in pairs(states) do
			if not model.Parent then
				states[model] = nil
			end
		end

		for _, plot in ipairs(plots:GetChildren()) do
			local roaming = plot:FindFirstChild("RoamingFoods")
			local sanctuary = plot:FindFirstChild("MagicalFoodSanctuary")
			local baseFloor = plot:FindFirstChild("BaseFloor")
			if roaming and sanctuary and sanctuary:IsA("BasePart") and baseFloor and baseFloor:IsA("BasePart") then
				local originCF = CFrame.new(sanctuary.Position.X, sanctuary.Position.Y + 0.08, sanctuary.Position.Z) * baseFloor.CFrame.Rotation

				for _, food in ipairs(roaming:GetChildren()) do
					if food:IsA("Model") and food.PrimaryPart then
						local st = getOrCreateState(food)
						local s = (food:GetAttribute("SanctuaryScale") :: number?) or 1.0
						local moving = false

						if now >= st.pauseUntil then
							local delta = st.targetPos - st.localPos
							local dist = delta.Magnitude
							if dist < 0.65 then
								local idx = (food:GetAttribute("HabitatIndex") :: number?) or 1
								st.targetPos = pickSectorSanctuaryPoint(idx)
								st.pauseUntil = now + 0.8 + math.random() * 1.4
							else
								moving = true
								local step = math.min(dist, st.speed * dt)
								local dir = delta / dist
								st.localPos += dir * step
								-- Smooth yaw toward walk direction
								local targetYaw = math.atan2(-dir.X, -dir.Y)
								local diff = ((targetYaw - st.yaw + math.pi) % (math.pi * 2)) - math.pi
								st.yaw += diff * math.min(1, dt * 7.5)
								st.hopPhase += dt * (8.5 + st.speed * 0.7)
							end
						else
							-- Cute gentle idle breathing sway!
							st.hopPhase += dt * 3.0
						end

						local hopY = if moving then math.abs(math.sin(st.hopPhase)) * 0.65 * s else math.sin(st.hopPhase) * 0.08 * s
						local waddleRoll = if moving then math.sin(st.hopPhase) * math.rad(10) else 0

						local halfH = (food:GetAttribute("HalfHeight") :: number?) or (1.05 * s)
						local worldCenterCF = originCF
							* CFrame.new(st.localPos.X, halfH + 0.65 * s + hopY, st.localPos.Y)
							* CFrame.Angles(0, st.yaw, waddleRoll)

						local body = food.PrimaryPart
						if body:IsA("Part") and body.Shape == Enum.PartType.Cylinder then
							body.CFrame = worldCenterCF * CFrame.Angles(0, 0, math.rad(90))
						else
							body.CFrame = worldCenterCF
						end

						for _, child in ipairs(food:GetChildren()) do
							if child:IsA("BasePart") and child ~= body then
								local off = child:GetAttribute("LocalOffset")
								if typeof(off) == "Vector3" then
									if child.Name == "LegL" or child.Name == "LegR" then
										local swing = if moving
											then math.sin(st.hopPhase + (if child.Name == "LegR" then math.pi else 0)) * math.rad(34)
											else 0
										child.CFrame = worldCenterCF * CFrame.new(off) * CFrame.Angles(swing, 0, 0)
									else
										child.CFrame = worldCenterCF * CFrame.new(off)
									end
								end
							end
						end
					end
				end
			end
		end
	end)

	print("[BaseFoodHabitat] Free-Roaming Magical Brainrot Food Sanctuary animator initialized")
end

return BaseFoodHabitat
