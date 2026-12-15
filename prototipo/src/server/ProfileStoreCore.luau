--!strict
-- ProfileStoreCore: Custom DataStore wrapper with session locking, schema migration, retries
-- Server-authoritative player data management

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ProfileStoreCore = {}

export type PlayerProfile = {
    -- Schema version
    schemaVersion: number,

    -- Core identity
    userId: number,
    username: string,
    createdAt: number,
    lastSavedAt: number,

    -- Currency
    money: number,
    gems: number,

    -- Progression
    level: number,
    xp: number,
    rebirths: number,

    -- Stats (allocatable points)
    statPoints: number,
    stats: {
        carryCapacity: number,
        speed: number,
        stability: number,
        luck: number,
    },

    -- Food inventory
    foodInventory: { [string]: number },  -- foodId -> count
    currentStack: { string },             -- Array of foodIds being carried

    -- Pet system
    pets: { [string]: PetData },          -- petInstanceId -> PetData
    equippedPet: string?,                 -- petInstanceId
    petSlots: number,
    maxPetSlots: number,

    -- Restaurant tycoon
    restaurant: RestaurantData,

    -- Unlocks/Collection
    unlockedRecipes: { string },
    unlockedCosmetics: { string },
    collectionLog: { [string]: number },  -- foodId -> times obtained

    -- Settings
    settings: PlayerSettings,

    -- Session
    sessionId: string,
    lastPlayed: number,
    playTime: number,
}

export type PetData = {
    instanceId: string,
    templateId: string,        -- e.g., "corgi_common"
    name: string,
    archetype: string,
    rarity: string,
    level: number,
    xp: number,
    stats: {
        carryBonus: number,
        speedBonus: number,
        stabilityBonus: number,
    },
    skills: { string },        -- Unlocked skill IDs
    equippedSkill: string?,
    evolutionStage: number,
     mutation: string?,        -- Pet mutation (separate from food)
    skin: string?,
    obtainedAt: number,
}

export type RestaurantData = {
    tier: number,              -- 1-6
    slots: { [number]: RestaurantSlot },  -- slotIndex -> slot data
    decorations: { string },   -- Decoration IDs
    incomeRate: number,        -- Money per minute
    offlineIncome: number,     -- Accumulated offline income
    lastIncomeCollection: number,
    totalEarned: number,
    upgrades: { string },      -- Purchased upgrade IDs
}

export type RestaurantSlot = {
    foodId: string?,           -- Food being served
    quantity: number,          -- Available servings
    price: number,             -- Current price
    prepTimeRemaining: number, -- Seconds until ready
    isActive: boolean,
}

export type PlayerSettings = {
    musicVolume: number,
    sfxVolume: number,
    graphicsQuality: "low" | "medium" | "high",
    reducedMotion: boolean,
    showDamageNumbers: boolean,
    language: "pt-BR" | "en",
}

-- Schema versions
local CURRENT_SCHEMA_VERSION = 2

-- Safe DataStore wrapper (falls back to in-memory mock in unpublished local Studio places)
local function createMockStore(): any
    local data: { [string]: any } = {}
    return {
        GetAsync = function(_self: any, key: string)
            return data[key]
        end,
        SetAsync = function(_self: any, key: string, value: any)
            data[key] = value
        end,
        UpdateAsync = function(_self: any, key: string, transform: (any) -> any)
            local updated = transform(data[key])
            if updated ~= nil then
                data[key] = updated
            end
            return data[key]
        end,
        RemoveAsync = function(_self: any, key: string)
            local old = data[key]
            data[key] = nil
            return old
        end,
    }
end

local function getStoreSafe(name: string): any
    local mock = createMockStore()
    if RunService:IsStudio() and game.PlaceId == 0 then
        warn("[ProfileStoreCore] Local unpublished place (PlaceId == 0): using in-memory store for " .. name)
        return mock
    end
    local ok, ds = pcall(function()
        return DataStoreService:GetDataStore(name)
    end)
    if not ok or not ds then
        warn("[ProfileStoreCore] DataStore unavailable for " .. name .. ": using in-memory fallback")
        return mock
    end
    if not RunService:IsStudio() then
        return ds
    end
    -- In Studio, transparently fall back to memory if API Services are disabled
    local useMock = false
    local function callMethod(method: string, ...: any)
        if useMock then
            return mock[method](mock, ...)
        end
        local args = table.pack(...)
        local callOk, result = pcall(function()
            return (ds :: any)[method](ds, table.unpack(args, 1, args.n))
        end)
        if callOk then
            return result
        end
        local msg = tostring(result)
        useMock = true
        warn("[ProfileStoreCore] Studio DataStore fallback (" .. name .. "): " .. msg)
        return mock[method](mock, table.unpack(args, 1, args.n))
    end
    return {
        GetAsync = function(_self: any, key: string)
            return callMethod("GetAsync", key)
        end,
        SetAsync = function(_self: any, key: string, value: any)
            return callMethod("SetAsync", key, value)
        end,
        UpdateAsync = function(_self: any, key: string, transform: (any) -> any)
            return callMethod("UpdateAsync", key, transform)
        end,
        RemoveAsync = function(_self: any, key: string)
            return callMethod("RemoveAsync", key)
        end,
    }
end

-- DataStores
local PROFILES_STORE = getStoreSafe("PlayerProfiles_v2")
local SESSION_LOCK_STORE = getStoreSafe("SessionLocks_v2")
local BACKUP_STORE = getStoreSafe("ProfileBackups_v2")

-- Session lock constants
local LOCK_TIMEOUT = 30 -- seconds
local LOCK_RENEW_INTERVAL = 10 -- seconds
local MAX_RETRIES = 3
local RETRY_DELAY = 1 -- seconds

-- In-memory profile cache
local profileCache: { [number]: PlayerProfile } = {}
local sessionLocks: { [number]: string } = {} -- userId -> sessionId
local lockRenewThreads: { [number]: thread } = {}

-- =============================================================================
-- SCHEMA MIGRATION
-- =============================================================================

local function migrateProfile(profile: any, fromVersion: number): PlayerProfile
    local migrated = profile

    if fromVersion < 2 then
        -- v1 -> v2: Add pet system, restaurant, stats
        migrated.schemaVersion = 2
        migrated.stats = migrated.stats or {
            carryCapacity = 0,
            speed = 0,
            stability = 0,
            luck = 0,
        }
        migrated.statPoints = migrated.statPoints or 0
        migrated.pets = migrated.pets or {}
        migrated.equippedPet = migrated.equippedPet or nil
        migrated.petSlots = migrated.petSlots or 2
        migrated.maxPetSlots = migrated.maxPetSlots or 5
        migrated.restaurant = migrated.restaurant or {
            tier = 1,
            slots = {},
            decorations = {},
            incomeRate = 10,
            offlineIncome = 0,
            lastIncomeCollection = os.time(),
            totalEarned = 0,
            upgrades = {},
        }
        migrated.unlockedRecipes = migrated.unlockedRecipes or {}
        migrated.unlockedCosmetics = migrated.unlockedCosmetics or {}
        migrated.collectionLog = migrated.collectionLog or {}
        migrated.settings = migrated.settings or {
            musicVolume = 0.5,
            sfxVolume = 0.5,
            graphicsQuality = "medium",
            reducedMotion = false,
            showDamageNumbers = true,
            language = "pt-BR",
        }
        migrated.sessionId = migrated.sessionId or ""
        migrated.lastPlayed = migrated.lastPlayed or os.time()
        migrated.playTime = migrated.playTime or 0
    end

    return migrated
end

-- =============================================================================
-- SESSION LOCKING
-- =============================================================================

local function acquireSessionLock(userId: number, sessionId: string): boolean
    local lockKey = "lock_" .. userId
    local success, result = pcall(function()
        return SESSION_LOCK_STORE:UpdateAsync(lockKey, function(current)
            if current == nil then
                return { sessionId = sessionId, expiresAt = os.time() + LOCK_TIMEOUT }
            elseif current.sessionId == sessionId then
                -- Extend our lock
                return { sessionId = sessionId, expiresAt = os.time() + LOCK_TIMEOUT }
            elseif os.time() >= (current.expiresAt or 0) then
                -- Lock expired, take it
                return { sessionId = sessionId, expiresAt = os.time() + LOCK_TIMEOUT }
            else
                -- Locked by another session
                return nil -- Don't update
            end
        end)
    end)

    return success and result ~= nil
end

local function releaseSessionLock(userId: number, sessionId: string)
    local lockKey = "lock_" .. userId
    pcall(function()
        SESSION_LOCK_STORE:UpdateAsync(lockKey, function(current)
            if current and current.sessionId == sessionId then
                return nil -- Release lock
            end
            return current -- Keep other session's lock
        end)
    end)
end

local function startLockRenewal(userId: number, sessionId: string)
    if lockRenewThreads[userId] then
        task.cancel(lockRenewThreads[userId])
    end

    lockRenewThreads[userId] = task.spawn(function()
        while sessionLocks[userId] == sessionId do
            task.wait(LOCK_RENEW_INTERVAL)
            if sessionLocks[userId] ~= sessionId then break end

            local lockKey = "lock_" .. userId
            pcall(function()
                SESSION_LOCK_STORE:UpdateAsync(lockKey, function(current)
                    if current and current.sessionId == sessionId then
                        return { sessionId = sessionId, expiresAt = os.time() + LOCK_TIMEOUT }
                    end
                    return current
                end)
            end)
        end
    end)
end

local function stopLockRenewal(userId: number)
    if lockRenewThreads[userId] then
        task.cancel(lockRenewThreads[userId])
        lockRenewThreads[userId] = nil
    end
end

-- =============================================================================
-- PROFILE OPERATIONS
-- =============================================================================

function ProfileStoreCore.LoadProfile(userId: number): (PlayerProfile?, string?)
    local sessionId = game:GetService("HttpService"):GenerateGUID(false)
    local retries = 0

    while retries < MAX_RETRIES do
        -- Try to acquire lock
        if acquireSessionLock(userId, sessionId) then
            sessionLocks[userId] = sessionId
            startLockRenewal(userId, sessionId)

            -- Load profile
            local success, data = pcall(function()
                return PROFILES_STORE:GetAsync("profile_" .. userId)
            end)

            if success then
                local profile: PlayerProfile

                if data then
                    -- Migrate if needed
                    profile = migrateProfile(data, data.schemaVersion or 1)
                else
                    -- New player
                    profile = ProfileStoreCore.CreateNewProfile(userId)
                end

                -- Update session info
                profile.sessionId = sessionId
                profile.lastPlayed = os.time()

                -- Cache
                profileCache[userId] = profile

                return profile, sessionId
            else
                warn("[ProfileStoreCore] Load failed for", userId, ":", data)
                retries += 1
                task.wait(RETRY_DELAY * retries)
            end
        else
            -- Couldn't acquire lock
            retries += 1
            task.wait(RETRY_DELAY * retries)
        end
    end

    return nil, "Failed to acquire session lock after " .. MAX_RETRIES .. " retries"
end

function ProfileStoreCore.CreateNewProfile(userId: number): PlayerProfile
    local player = Players:GetPlayerByUserId(userId)
    return {
        schemaVersion = CURRENT_SCHEMA_VERSION,
        userId = userId,
        username = player and player.Name or "Unknown",
        createdAt = os.time(),
        lastSavedAt = os.time(),
        money = 100,
        gems = 0,
        level = 1,
        xp = 0,
        rebirths = 0,
        statPoints = 0,
        stats = {
            carryCapacity = 0,
            speed = 0,
            stability = 0,
            luck = 0,
        },
        foodInventory = {},
        currentStack = {},
        pets = {},
        equippedPet = nil,
        petSlots = 2,
        maxPetSlots = 5,
        restaurant = {
            tier = 1,
            slots = {},
            decorations = {},
            incomeRate = 10,
            offlineIncome = 0,
            lastIncomeCollection = os.time(),
            totalEarned = 0,
            upgrades = {},
        },
        unlockedRecipes = {},
        unlockedCosmetics = {},
        collectionLog = {},
        settings = {
            musicVolume = 0.5,
            sfxVolume = 0.5,
            graphicsQuality = "medium",
            reducedMotion = false,
            showDamageNumbers = true,
            language = "pt-BR",
        },
        sessionId = "",
        lastPlayed = os.time(),
        playTime = 0,
    }
end

function ProfileStoreCore.SaveProfile(userId: number, force: boolean?): boolean
    local profile = profileCache[userId]
    if not profile then return false end

    -- Verify session lock
    if sessionLocks[userId] ~= profile.sessionId then
        warn("[ProfileStoreCore] Session lock mismatch for", userId)
        return false
    end

    profile.lastSavedAt = os.time()

    local retries = 0
    while retries < MAX_RETRIES do
        local success, err = pcall(function()
            PROFILES_STORE:SetAsync("profile_" .. userId, profile)
        end)

        if success then
            -- Also save backup
            pcall(function()
                BACKUP_STORE:SetAsync("backup_" .. userId .. "_" .. os.time(), profile)
            end)
            return true
        else
            warn("[ProfileStoreCore] Save failed for", userId, ":", err)
            retries += 1
            task.wait(RETRY_DELAY * retries)
        end
    end

    return false
end

function ProfileStoreCore.UnloadProfile(userId: number, forceSave: boolean?): boolean
    local profile = profileCache[userId]
    if not profile then return true end

    local saved = true
    if forceSave then
        saved = ProfileStoreCore.SaveProfile(userId, true)
    end

    -- Release lock
    releaseSessionLock(userId, profile.sessionId)
    sessionLocks[userId] = nil
    stopLockRenewal(userId)

    -- Clear cache
    profileCache[userId] = nil

    return saved
end

function ProfileStoreCore.GetProfile(userId: number): PlayerProfile?
    return profileCache[userId]
end

function ProfileStoreCore.UpdateProfile(userId: number, updater: (PlayerProfile) -> PlayerProfile): PlayerProfile?
    local profile = profileCache[userId]
    if not profile then return nil end

    local newProfile = updater(profile)
    profileCache[userId] = newProfile
    return newProfile
end

-- =============================================================================
-- AUTO-SAVE
-- =============================================================================

local AUTO_SAVE_INTERVAL = 60 -- seconds

task.spawn(function()
    while true do
        task.wait(AUTO_SAVE_INTERVAL)
        for userId, profile in pairs(profileCache) do
            if sessionLocks[userId] == profile.sessionId then
                pcall(ProfileStoreCore.SaveProfile, userId)
            end
        end
    end
end)

-- Handle player leaving
Players.PlayerRemoving:Connect(function(player)
    ProfileStoreCore.UnloadProfile(player.UserId, true)
end)

-- Handle game shutdown (only in running server, not Studio Edit Command Bar)
if RunService:IsServer() and RunService:IsRunning() then
    game:BindToClose(function()
        for userId, profile in pairs(profileCache) do
            if sessionLocks[userId] == profile.sessionId then
                pcall(ProfileStoreCore.SaveProfile, userId, true)
                releaseSessionLock(userId, profile.sessionId)
            end
        end
    end)
end

return ProfileStoreCore