--!strict
-- UI Init: Exports all UI components and screens

local UIComponents = require(script.UIComponents)
local UIController = require(script.UIController)

-- Screens
local MainMenu = require(script.screens.MainMenu)
local HUD = require(script.screens.HUD)
local Inventory = require(script.screens.Inventory)
local PetUI = require(script.screens.PetUI)
local RestaurantUI = require(script.screens.RestaurantUI)
local TradingUI = require(script.screens.TradingUI)
local Leaderboards = require(script.screens.Leaderboards)
local Shop = require(script.screens.Shop)
local Settings = require(script.screens.Settings)
local Notifications = require(script.screens.Notifications)
local Tutorial = require(script.screens.Tutorial)

return {
    -- Core
    UIComponents = UIComponents,
    UIController = UIController,

    -- Screens
    MainMenu = MainMenu,
    HUD = HUD,
    Inventory = Inventory,
    PetUI = PetUI,
    RestaurantUI = RestaurantUI,
    TradingUI = TradingUI,
    Leaderboards = Leaderboards,
    Shop = Shop,
    Settings = Settings,
    Notifications = Notifications,
    Tutorial = Tutorial,
}