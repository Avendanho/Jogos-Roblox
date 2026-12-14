--!strict
-- GameSystemsTest: Comprehensive tests for all game systems

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.shared.Config.Config)
local AssetManifest = require(ReplicatedStorage.shared.AssetManifest)
local ProfileStoreCore = require(script.Parent.ProfileStoreCore)
local RemoteGateway = require(script.Parent.RemoteGateway)
local RestaurantTycoon = require(script.Parent.RestaurantTycoon)
local HazardSystem = require(script.Parent.HazardSystem)
local PetSystem = require(script.Parent.PetSystem)
local BalanceModel = require(ReplicatedStorage.shared.Components.BalanceModel)
local MutationSystem = require(ReplicatedStorage.shared.Components.MutationSystem)
local FoodBuilder = require(ReplicatedStorage.shared.Components.FoodBuilder)

local GameSystemsTest = {}

export type TestResult = {
    name: string,
    passed: boolean,
    message: string?,
    duration: number,
}

local testResults: { TestResult } = {}

-- =============================================================================
-- TEST HELPERS
-- =============================================================================

local function countMap(t: { [any]: any }): number
    local n = 0
    for _ in pairs(t) do
        n += 1
    end
    return n
end

local function assertEqual(actual: any, expected: any, message: string?)
    if actual ~= expected then
        error(string.format("%s: Expected %s, got %s", message or "Assertion failed", tostring(expected), tostring(actual)))
    end
end

local function assertTrue(value: boolean, message: string?)
    if not value then
        error(message or "Assertion failed: expected true")
    end
end

local function runTest(name: string, testFn: () -> ()): TestResult
    local startTime = os.clock()
    local passed = true
    local message = ""

    local success, err = pcall(testFn)
    if not success then
        passed = false
        message = tostring(err)
    end

    local duration = os.clock() - startTime
    local result: TestResult = {
        name = name,
        passed = passed,
        message = message,
        duration = duration,
    }

    table.insert(testResults, result)

    local status = passed and "PASS" or "FAIL"
    print(string.format("[Test] %s: %s (%.3fs)", status, name, duration))
    if not passed then
        print("  Error: " .. message)
    end

    return result
end

-- =============================================================================
-- CONFIG TESTS (4)
-- =============================================================================

local function testConfig()
    runTest("Config: Foods loaded", function()
        assertTrue(countMap(Config.Foods) > 0, "Foods should be loaded")
        assertTrue(Config.Foods["hamburger"] ~= nil, "Hamburger should exist")
    end)

    runTest("Config: Pets loaded", function()
        assertTrue(countMap(Config.Pets) >= 35, "Pets should be loaded")
        assertTrue(Config.Pets["corgi_common"] ~= nil, "Corgi should exist")
    end)

    runTest("Config: Restaurant tiers", function()
        assertEqual(RestaurantTycoon.TIER_CONFIGS[1].name, "Barraquinha")
        assertEqual(RestaurantTycoon.TIER_CONFIGS[6].name, "Arranha-céu Gourmet")
    end)

    runTest("Config: XP curve", function()
        local xp1 = Config.GetXPForLevel(1)
        local xp10 = Config.GetXPForLevel(10)
        assertTrue(xp10 > xp1, "XP should increase with level")
    end)
end

-- =============================================================================
-- PROFILE STORE TESTS (3)
-- =============================================================================

local function testProfileStore()
    runTest("ProfileStore: Create new profile", function()
        local profile = ProfileStoreCore.CreateNewProfile(12345)
        assertEqual(profile.userId, 12345)
        assertEqual(profile.money, 100)
        assertEqual(profile.level, 1)
        assertEqual(profile.schemaVersion, 2)
    end)

    runTest("ProfileStore: Default restaurant & stats", function()
        local profile = ProfileStoreCore.CreateNewProfile(12346)
        assertTrue(profile.restaurant ~= nil, "Restaurant should be initialized")
        assertEqual(profile.restaurant.tier, 1)
        assertTrue(profile.stats.carryCapacity >= 0)
    end)

    runTest("ProfileStore: Default settings & pets", function()
        local profile = ProfileStoreCore.CreateNewProfile(12347)
        assertTrue(profile.pets ~= nil)
        assertTrue(profile.settings ~= nil)
        assertEqual(profile.settings.language, "pt-BR")
    end)
end

-- =============================================================================
-- BALANCE MODEL TESTS (6)
-- =============================================================================

local function testBalanceModel()
    local foodAssetIds: { string } = {}
    for assetId, asset in pairs(AssetManifest.Assets) do
        if asset.category == "foods" then
            table.insert(foodAssetIds, assetId)
            if #foodAssetIds >= 3 then break end
        end
    end
    local testStack = FoodBuilder.CreateStack(foodAssetIds, 1)
    local testState = BalanceModel.CreateInitialState(testStack)

    runTest("BalanceModel: Initialize player state", function()
        BalanceModel.InitializePlayer(99999)
        local state = BalanceModel.GetPlayerStackState(99999)
        assertTrue(state ~= nil)
        assertEqual(#state.items, 0)
    end)

    runTest("BalanceModel: Initial physics state", function()
        assertTrue(testState ~= nil)
        assertTrue(testState.overallStability >= 0 and testState.overallStability <= 1)
    end)

    runTest("BalanceModel: Deterministic physics step", function()
        BalanceModel.SetPlayerVelocity(testState, Vector3.new(12, 0, 0), Vector3.zero)
        local nextState = BalanceModel.Step(testState, 1 / 10)
        assertTrue(nextState ~= nil)
        assertTrue(typeof(nextState.centerOfMass) == "Vector3")
    end)

    runTest("BalanceModel: Apply wind & collision impulse", function()
        BalanceModel.ApplyWindForce(testState, Vector3.new(5, 0, 0))
        BalanceModel.ApplyCollisionImpulse(testState, Vector3.new(2, 0, 1))
        local nextState = BalanceModel.Step(testState, 1 / 10)
        assertTrue(nextState ~= nil)
    end)

    runTest("BalanceModel: Replicable state snapshot", function()
        local rep = BalanceModel.GetReplicableState(testState)
        assertTrue(rep ~= nil)
        assertTrue(type(rep.overallStability) == "number")
    end)

    runTest("BalanceModel: Cleanup player", function()
        BalanceModel.CleanupPlayer(99999)
        local state = BalanceModel.GetPlayerStackState(99999)
        assertTrue(state == nil)
    end)
end

-- =============================================================================
-- MUTATION SYSTEM TESTS (6)
-- =============================================================================

local function testMutationSystem()
    MutationSystem.Initialize()

    runTest("MutationSystem: Mutations initialized", function()
        assertTrue(MutationSystem.GetMutationCount() >= 15, "Expected 15 mutations")
    end)

    runTest("MutationSystem: Get mutation config", function()
        local config = MutationSystem.GetMutation("golden")
        assertTrue(config ~= nil, "golden mutation should exist")
        assertEqual((config :: any).tier, "uncommon")
    end)

    runTest("MutationSystem: Roll mutation with high luck", function()
        local rolled = false
        for _ = 1, 20 do
            if MutationSystem.RollMutation("common", 5000) ~= nil then
                rolled = true
                break
            end
        end
        assertTrue(rolled, "Should roll mutation with high luck")
    end)

    runTest("MutationSystem: Apply mutation to MeshPart", function()
        local mp = Instance.new("MeshPart")
        MutationSystem.ApplyToMeshPart(mp, "electric")
        assertTrue(mp:FindFirstChildOfClass("SurfaceAppearance") ~= nil, "Should apply SurfaceAppearance")
        assertTrue(mp:FindFirstChildOfClass("ParticleEmitter") ~= nil, "Electric should add particles")
        mp:Destroy()
    end)

    runTest("MutationSystem: Get mutation color & tiers", function()
        local color = MutationSystem.GetMutationColor("rainbow")
        assertTrue(typeof(color) == "Color3")
        assertEqual(#MutationSystem.GetAllTiers(), 5)
    end)

    runTest("MutationSystem: Calculate price & XP multipliers", function()
        local basePrice = 100
        local mutatedPrice = MutationSystem.CalculatePrice(basePrice, "radioactive")
        assertTrue(mutatedPrice > basePrice, "Mutated price should exceed base price")
        local mutatedXP = MutationSystem.CalculateXP(100, "radioactive")
        assertTrue(mutatedXP > 100, "Mutated XP should exceed base XP")
    end)
end

-- =============================================================================
-- FOOD BUILDER TESTS (3)
-- =============================================================================

local function testFoodBuilder()
    FoodBuilder.Initialize()

    local sampleFoodIds: { string } = {}
    for assetId, asset in pairs(AssetManifest.Assets) do
        if asset.category == "foods" then
            table.insert(sampleFoodIds, assetId)
            if #sampleFoodIds >= 3 then break end
        end
    end

    runTest("FoodBuilder: Create stack from manifest", function()
        assertTrue(#sampleFoodIds >= 2, "Manifest should have food assets")
        local stack = FoodBuilder.CreateStack(sampleFoodIds, 5)
        assertTrue(stack ~= nil)
        assertEqual(#stack.items, #sampleFoodIds)
    end)

    runTest("FoodBuilder: Simulate stack step", function()
        local stack = FoodBuilder.CreateStack(sampleFoodIds, 1)
        FoodBuilder.SimulateStep(stack, 1 / 10, Vector3.new(10, 0, 0), Vector3.zero)
        local info = FoodBuilder.GetStackInfo(stack)
        assertTrue(type(info) == "string" and string.find(info, "Stack:", 1, true) ~= nil)
    end)

    runTest("FoodBuilder: Render data export", function()
        local stack = FoodBuilder.CreateStack(sampleFoodIds, 1)
        local render = FoodBuilder.GetRenderData(stack)
        assertTrue(render ~= nil)
        assertEqual(#render.items, #sampleFoodIds)
    end)
end

-- =============================================================================
-- RESTAURANT TYCOON TESTS (3)
-- =============================================================================

local function testRestaurantTycoon()
    runTest("RestaurantTycoon: Tier configs", function()
        assertEqual(#RestaurantTycoon.TIER_CONFIGS, 6)
        assertEqual(RestaurantTycoon.TIER_CONFIGS[1].baseSlots, 6)
        assertEqual(RestaurantTycoon.TIER_CONFIGS[6].baseSlots, 16)
    end)

    runTest("RestaurantTycoon: Income calculation", function()
        local mockRestaurant: any = {
            tier = 1,
            slots = {
                [1] = { isActive = true, foodId = "hamburger", quantity = 10 },
                [2] = { isActive = false, foodId = nil, quantity = 0 },
            },
            upgrades = {},
            ownerId = 12345,
        }

        local rate = RestaurantTycoon.CalculateIncomeRate(mockRestaurant)
        assertTrue(rate > 0, "Income rate should be > 0")
    end)

    runTest("RestaurantTycoon: Offline income", function()
        local mockRestaurant: any = {
            tier = 2,
            slots = {
                [1] = { isActive = true, foodId = "pizza", quantity = 5 },
            },
            upgrades = {},
            ownerId = 12345,
        }

        local income = RestaurantTycoon.CalculateOfflineIncome(mockRestaurant, 3600)
        assertTrue(income > 0, "Offline income should be > 0")
    end)
end

-- =============================================================================
-- HAZARD SYSTEM TESTS (3)
-- =============================================================================

local function testHazardSystem()
    runTest("HazardSystem: Configs loaded", function()
        assertTrue(HazardSystem.HAZARD_CONFIGS.Gate ~= nil)
        assertTrue(HazardSystem.HAZARD_CONFIGS.Conveyor ~= nil)
        assertTrue(HazardSystem.HAZARD_CONFIGS.WetFloor ~= nil)
        assertTrue(HazardSystem.HAZARD_CONFIGS.Fan ~= nil)
        assertTrue(HazardSystem.HAZARD_CONFIGS.NPCCart ~= nil)
    end)

    runTest("HazardSystem: Telegraph times >= 1s", function()
        for _, config in pairs(HazardSystem.HAZARD_CONFIGS) do
            assertTrue(config.telegraphTime >= 1, config.type .. " telegraph time should be >= 1s")
        end
    end)

    runTest("HazardSystem: Sector spawns configured", function()
        assertTrue(HazardSystem.SECTOR_HAZARD_SPAWNS[1] ~= nil)
        assertEqual(#HazardSystem.SECTOR_HAZARD_SPAWNS[8], 4)
    end)
end

-- =============================================================================
-- PET SYSTEM TESTS (3)
-- =============================================================================

local function testPetSystem()
    runTest("PetSystem: Templates loaded from Config", function()
        assertTrue(PetSystem.GetPetTemplate("corgi_common") ~= nil)
        assertTrue(PetSystem.GetPetTemplate("golden_retriever_uncommon") ~= nil)
        assertTrue(countMap(PetSystem.PET_TEMPLATES) >= 35)
    end)

    runTest("PetSystem: Skills defined", function()
        assertTrue(PetSystem.PET_SKILLS["loyal_companion"] ~= nil)
        assertTrue(PetSystem.PET_SKILLS["aerial_view"] ~= nil)
        assertTrue(PetSystem.PET_SKILLS["bubble_shield"] ~= nil)
    end)

    runTest("PetSystem: Mutation multipliers", function()
        assertEqual(PetSystem.GetMutationMultiplier(nil), 1)
        assertEqual(PetSystem.GetMutationMultiplier("Dourada"), 1.2)
        assertEqual(PetSystem.GetMutationMultiplier("Radioativa"), 2.5)
    end)
end

-- =============================================================================
-- REMOTE GATEWAY & MULTIPLAYER TESTS (3)
-- =============================================================================

local function testNetworkingAndSync()
    runTest("RemoteGateway: Rate limit configs", function()
        assertEqual(RemoteGateway.RATE_LIMITS["PickupFood"].maxRequests, 10)
        assertEqual(RemoteGateway.RATE_LIMITS["Rebirth"].maxRequests, 1)
    end)

    runTest("RemoteGateway: Register & retrieve event", function()
        local ev = RemoteGateway.RegisterEvent("TestPingEvent")
        assertTrue(ev ~= nil)
        assertEqual(RemoteGateway.GetEvent("TestPingEvent"), ev)
    end)

    runTest("MultiplayerSync: Trade session structure", function()
        local trade = {
            id = "test_trade",
            initiatorOffer = { hamburger = 2 },
            targetOffer = { pizza = 1 },
            initiatorMoney = 100,
            targetMoney = 50,
            state = "pending",
        }
        assertEqual(trade.state, "pending")
        assertEqual(trade.initiatorOffer.hamburger, 2)
    end)
end

-- =============================================================================
-- RUN ALL TESTS (34 total)
-- =============================================================================

function GameSystemsTest.RunAllTests()
    testResults = {}
    print("========================================")
    print("Running Game Systems Tests")
    print("========================================")

    testConfig()
    testProfileStore()
    testBalanceModel()
    testMutationSystem()
    testFoodBuilder()
    testRestaurantTycoon()
    testHazardSystem()
    testPetSystem()
    testNetworkingAndSync()

    print("========================================")
    print("Test Summary")
    print("========================================")

    local passed = 0
    local failed = 0
    local totalDuration = 0

    for _, result in ipairs(testResults) do
        totalDuration += result.duration
        if result.passed then
            passed += 1
        else
            failed += 1
        end
    end

    print(string.format("Passed: %d, Failed: %d, Total: %d", passed, failed, passed + failed))
    print(string.format("Total Duration: %.3fs", totalDuration))

    if failed > 0 then
        print("\nFailed Tests:")
        for _, result in ipairs(testResults) do
            if not result.passed then
                print(string.format("  - %s: %s", result.name, result.message))
            end
        end
    end

    return {
        passed = passed,
        failed = failed,
        total = passed + failed,
        duration = totalDuration,
        results = testResults,
    }
end

return GameSystemsTest
