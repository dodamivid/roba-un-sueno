-- Punto de entrada del cliente.
local Controllers = script.Parent:WaitForChild("Controllers")

local LocalizationController = require(Controllers.LocalizationController)
local WorldController = require(Controllers.WorldController)
local HudController = require(Controllers.HudController)
local ShopController = require(Controllers.ShopController)

LocalizationController.init()
WorldController.init()
HudController.init()
ShopController.init()
