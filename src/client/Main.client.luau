-- Punto de entrada del cliente.
local Controllers = script.Parent:WaitForChild("Controllers")

local LocalizationController = require(Controllers.LocalizationController)
local WorldController = require(Controllers.WorldController)
local MusicController = require(Controllers.MusicController)
local HudController = require(Controllers.HudController)
local ShopController = require(Controllers.ShopController)
local EffectsController = require(Controllers.EffectsController)
local DevController = require(Controllers.DevController)

LocalizationController.init()
WorldController.init()
MusicController.init()
HudController.init()
ShopController.init()
EffectsController.init()
DevController.init()
