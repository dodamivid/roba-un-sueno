-- Game passes y Developer Products. Los IDs viven en Config/Products.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Products = require(Shared.Config.Products)

local DataService = require(script.Parent.DataService)
local PlotService = require(script.Parent.PlotService)
local EconomyService = require(script.Parent.EconomyService)
local CosmeticService = require(script.Parent.CosmeticService)
local DebugService = require(script.Parent.DebugService)

local MonetizationService = {}

local notify: (Player, string, any?) -> () = function() end

local function passKeyById(id: number): string?
	for key, pass in Products.GamePasses do
		if pass.Id ~= 0 and pass.Id == id then
			return key
		end
	end
	return nil
end

local function productKeyById(id: number): string?
	for key, product in Products.DevProducts do
		if product.Id ~= 0 and product.Id == id then
			return key
		end
	end
	return nil
end

local function grantPass(player: Player, key: string)
	local session = DataService.getSession(player)
	if not session then
		return
	end
	session.Passes[key] = true
	DataService.sync(player)
	PlotService.refresh(player) -- por si fueron frascos extra
end

local function checkPasses(player: Player)
	for key, pass in Products.GamePasses do
		if pass.Id ~= 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.Id)
			if ok and owns then
				grantPass(player, key)
			end
		end
	end
end

local function applyProduct(player: Player, product): boolean
	if product.Kind == "ZzzSeconds" then
		local amount = math.max(product.MinAmount, DataService.income(player) * product.Seconds)
		EconomyService.addZzz(player, amount)
	elseif product.Kind == "SpeedBoost" then
		local session = DataService.getSession(player)
		local now = workspace:GetServerTimeNow()
		session.BoostBonus = product.Bonus
		session.BoostEnds = math.max(session.BoostEnds, now) + product.Duration
		DataService.sync(player)
		task.delay(session.BoostEnds - now + 0.5, function()
			if player.Parent then
				DataService.sync(player)
			end
		end)
	elseif product.Kind == "SafeSteal" then
		DataService.update(player, function(d)
			d.Shields += product.Charges
		end)
	else
		return false
	end
	return true
end

local function processReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player or not DataService.get(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local key = productKeyById(receipt.ProductId)
	if not key then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not DataService.recordReceipt(player, receipt.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- ya se había entregado
	end
	local ok = applyProduct(player, Products.DevProducts[key])
	if not ok then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	DataService.save(player)
	notify(player, "notify.thanks")
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- Llamado desde el cliente con la llave del producto (ej. "VIP")
function MonetizationService.prompt(player: Player, key: any)
	if type(key) ~= "string" then
		return false
	end
	local pass = Products.GamePasses[key]
	-- Modo prueba (Studio / dueño): lo que aún no existe en Roblox (Id = 0) se entrega gratis
	-- para poder calarlo. Los pases de prueba duran sólo esta sesión.
	local isTest = DebugService.isDev(player)
	if pass and pass.Id == 0 and isTest then
		if DataService.hasPass(player, key) then
			return false
		end
		grantPass(player, key)
		CosmeticService.onPassGranted(player, key)
		notify(player, "notify.devTest")
		return true
	end
	local testProduct = Products.DevProducts[key]
	if testProduct and testProduct.Id == 0 and isTest then
		applyProduct(player, testProduct)
		notify(player, "notify.devTest")
		return true
	end
	if pass and pass.Id ~= 0 then
		if DataService.hasPass(player, key) then
			return false
		end
		MarketplaceService:PromptGamePassPurchase(player, pass.Id)
		return true
	end
	local product = Products.DevProducts[key]
	if product and product.Id ~= 0 then
		MarketplaceService:PromptProductPurchase(player, product.Id)
		return true
	end
	return false
end

function MonetizationService.init(notifyFn)
	notify = notifyFn
	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased then
			local key = passKeyById(passId)
			if key then
				grantPass(player, key)
				CosmeticService.onPassGranted(player, key) -- almohada/estela: se equipa sola
				notify(player, "notify.thanks")
			end
		end
	end)

	DataService.Loaded:Connect(function(player)
		task.spawn(checkPasses, player)
	end)
end

return MonetizationService
